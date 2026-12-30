import 'dart:async';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/l10n/app_localizations.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/data/repositories/item_repository.dart';
import 'package:axial_billing/features/purchases/providers/purchase_draft_notifier.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/number_series_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/sales_providers.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/services/stock_service.dart';
import 'package:axial_billing/services/tax_models.dart';
import 'package:axial_billing/widgets/cancel_document_dialog.dart';
import 'package:axial_billing/widgets/invoice_totals_panel.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _OutOfOrderPurchaseService extends PurchaseService {
  _OutOfOrderPurchaseService(
    super.db,
    super.stock,
    super.numbers,
    super.audit,
    super.tax,
    super.settings,
    super.company, {
    super.clock,
  });

  int callCount = 0;
  final Completer<PurchasePreview> firstCompleter =
      Completer<PurchasePreview>();
  final Completer<PurchasePreview> secondCompleter =
      Completer<PurchasePreview>();

  @override
  Future<PurchasePreview> preview(PurchaseDraft draft) {
    callCount++;
    if (callCount == 1) {
      return firstCompleter.future;
    }
    if (callCount == 2) {
      return secondCompleter.future;
    }
    return super.preview(draft);
  }
}

void main() {
  late AppDatabase db;
  late DateTime currentClock;
  late ItemRow itemA;
  late ItemRow itemB;
  late PartyRow keralaSupplier;
  late PartyRow tnSupplier;

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin',
    fullName: 'Admin',
    role: Role.admin,
    mustChangePassword: false,
  );

  Future<ProviderContainer> setupEnv({
    PurchaseService? customPurchaseService,
  }) async {
    currentClock = DateTime(2026, 12, 17, 11, 0);
    db = AppDatabase(NativeDatabase.memory());
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => currentClock),
        if (customPurchaseService != null)
          purchaseServiceProvider.overrideWithValue(customPurchaseService),
      ],
    );
    addTearDown(() async {
      Session.current = null;
      container.dispose();
      await db.close();
    });

    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            id: const Value<int>(1),
            username: 'admin',
            passwordHash: 'pbkdf2\$1\$AA==\$AA==',
            fullName: 'Admin',
            role: 'admin',
            createdAt: '2026-12-17T10:00:00',
          ),
        );
    Session.current = adminUser;

    await container
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Test Shop',
            address: 'Kochi',
            phone: '',
            email: '',
            gstin: '32AAAAA0000A1Z5',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: '',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );

    final ItemService items = container.read(itemServiceProvider);
    itemA = await items.create(
      const ItemInput(
        name: 'Test Item A',
        barcode: '111111',
        hsn: '8471',
        unit: 'Nos',
        purchasePrice: 8000,
        sellingPrice: 11800,
        mrp: 13000,
        taxRateId: 3, // 18%
        openingStockMilli: 10000,
      ),
    );
    itemB = await items.create(
      const ItemInput(
        name: 'Test Item B',
        barcode: '222222',
        hsn: '8472',
        unit: 'Nos',
        purchasePrice: 15000,
        sellingPrice: 22000,
        mrp: 25000,
        taxRateId: 2, // 5%
        openingStockMilli: 5000,
      ),
    );

    final PartyService parties = container.read(partyServiceProvider);
    keralaSupplier = await parties.create(
      const PartyInput(
        type: 'supplier',
        name: 'Kerala Wholesale',
        stateCode: '32',
      ),
    );
    tnSupplier = await parties.create(
      const PartyInput(type: 'supplier', name: 'TN Supplier', stateCode: '33'),
    );
    return container;
  }

  test('newPurchase defaults, addItem purchasePrice, live CGST/IGST preview, and 201st limit', () async {
    final ProviderContainer container = await setupEnv();
    final PurchaseDraftNotifier notifier = container.read(
      purchaseDraftProvider.notifier,
    );
    container.read(purchaseDraftProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final PurchaseDraftState init = container.read(purchaseDraftProvider);
    expect(init.supplier, isNull);
    expect(init.supplierInvoiceNo, isEmpty);
    expect(init.updateItemPrices, isTrue);
    expect(init.entryNoPreview, 'PUR/2026-27/0001');

    // Adding item without supplier sets line at purchasePrice and still previews live CGST/SGST totals.
    notifier.addItem(itemA);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(container.read(purchaseDraftProvider).lines.single.rate, 8000);
    expect(
      container.read(purchaseDraftProvider).preview!.totals.grandTotal,
      9400,
    );

    // Repeating item increments quantity and triggers preview when supplier set.
    notifier.addItem(itemA);
    notifier.setSupplier(keralaSupplier);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    PurchaseDraftState s = container.read(purchaseDraftProvider);
    expect(s.lines.single.qtyMilli, 2000);
    expect(s.preview!.totals.taxableTotal, 16000);
    expect(s.preview!.totals.cgst, 1440);
    expect(s.preview!.totals.sgst, 1440);
    expect(s.preview!.totals.igst, 0);
    expect(s.preview!.totals.roundOff, 20);
    expect(s.preview!.totals.grandTotal, 18900);

    // Switching to other state flips preview to IGST.
    notifier.setSupplier(tnSupplier);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    s = container.read(purchaseDraftProvider);
    expect(s.preview!.totals.cgst, 0);
    expect(s.preview!.totals.igst, 2880);

    // Rate/qty/discount mutations & removeLine.
    notifier.setRate(0, 10000);
    notifier.setQty(0, 1000);
    notifier.setDiscount(0, 1000); // 10%
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(
      container.read(purchaseDraftProvider).preview!.totals.taxableTotal,
      9000,
    );
    notifier.addItem(itemB);
    notifier.removeLine(0);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(
      container.read(purchaseDraftProvider).lines.single.item.id,
      itemB.id,
    );

    // 201 distinct items throw errTooManyLines.
    for (int i = 0; i < 199; i++) {
      notifier.addItem(itemA.copyWith(id: 1000 + i, name: 'Dummy $i'));
    }
    expect(container.read(purchaseDraftProvider).lines, hasLength(200));
    expect(
      () => notifier.addItem(itemA.copyWith(id: 9999, name: 'Over Limit')),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errTooManyLines',
        ),
      ),
    );
    await notifier.clear();
    await Future<void>.delayed(const Duration(milliseconds: 150));
  });

  test('out-of-order preview responses drop stale older result', () async {
    final AppDatabase memDb = AppDatabase(NativeDatabase.memory());
    late _OutOfOrderPurchaseService custom;
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(memDb),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 17)),
        purchaseServiceProvider.overrideWith((Ref ref) {
          custom = _OutOfOrderPurchaseService(
            memDb,
            ref.read(stockServiceProvider),
            ref.read(numberSeriesServiceProvider),
            ref.read(auditServiceProvider),
            ref.read(taxServiceProvider),
            ref.read(settingsServiceProvider),
            ref.read(companyServiceProvider),
            clock: () => DateTime(2026, 12, 17),
          );
          return custom;
        }),
      ],
    );
    addTearDown(() async {
      Session.current = null;
      container.dispose();
      await memDb.close();
    });
    await memDb
        .into(memDb.users)
        .insert(
          UsersCompanion.insert(
            id: const Value<int>(1),
            username: 'admin',
            passwordHash: 'pbkdf2\$1\$AA==\$AA==',
            fullName: 'Admin',
            role: 'admin',
            createdAt: '2026-12-17T10:00:00',
          ),
        );
    Session.current = adminUser;
    await container
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Test Shop',
            address: 'Kochi',
            phone: '',
            email: '',
            gstin: '',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: '',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );
    final ItemRow item = await container
        .read(itemServiceProvider)
        .create(
          const ItemInput(
            name: 'Racer',
            barcode: '555',
            hsn: '8471',
            unit: 'Nos',
            purchasePrice: 5000,
            sellingPrice: 6000,
            mrp: 7000,
            taxRateId: 1,
          ),
        );
    final PartyRow sup = await container
        .read(partyServiceProvider)
        .create(
          const PartyInput(type: 'supplier', name: 'Sup', stateCode: '32'),
        );

    final PurchaseDraftNotifier notifier = container.read(
      purchaseDraftProvider.notifier,
    );
    container.read(purchaseDraftProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    notifier.setSupplier(sup);
    notifier.addItem(item);
    await Future<void>.delayed(Duration.zero);
    notifier.setQty(0, 2000);
    await Future<void>.delayed(Duration.zero);

    const PurchasePreview newer = PurchasePreview(
      lines: <LineResult>[],
      totals: InvoiceTotals(
        subtotal: 10000,
        discountTotal: 0,
        taxableTotal: 10000,
        cgst: 0,
        sgst: 0,
        igst: 0,
        roundOff: 0,
        grandTotal: 10000,
      ),
    );
    const PurchasePreview stale = PurchasePreview(
      lines: <LineResult>[],
      totals: InvoiceTotals(
        subtotal: 5000,
        discountTotal: 0,
        taxableTotal: 5000,
        cgst: 0,
        sgst: 0,
        igst: 0,
        roundOff: 0,
        grandTotal: 5000,
      ),
    );

    custom.secondCompleter.complete(newer);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    custom.firstCompleter.complete(stale);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(
      container.read(purchaseDraftProvider).preview!.totals.grandTotal,
      10000,
    );
  });

  test('save creates purchase, updates item cost, resets draft, and loadForEdit updates', () async {
    final ProviderContainer container = await setupEnv();
    final PurchaseDraftNotifier notifier = container.read(
      purchaseDraftProvider.notifier,
    );
    container.read(purchaseDraftProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    notifier.setSupplier(keralaSupplier);
    notifier.setSupplierInvoiceNo('SUP-INV-1');
    notifier.setNotes('Lot A');
    notifier.addItem(itemA);
    notifier.setRate(0, 9500);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final PurchaseInvoiceRow saved = await notifier.save();
    expect(saved.entryNo, 'PUR/2026-27/0001');
    expect(
      (await container.read(itemRepositoryProvider).findById(itemA.id))!
          .purchasePrice,
      9500,
    );

    // Draft reset cleanly.
    final PurchaseDraftState afterSave = container.read(purchaseDraftProvider);
    expect(afterSave.lines, isEmpty);
    expect(afterSave.supplier, isNull);
    expect(afterSave.entryNoPreview, 'PUR/2026-27/0002');

    // Load for edit -> updateItemPrices false; edits quantity and saves via update().
    final PurchaseDetail detail = await container
        .read(purchaseServiceProvider)
        .get(saved.id);
    await notifier.loadForEdit(detail);
    final PurchaseDraftState editState = container.read(purchaseDraftProvider);
    expect(editState.isEditing, isTrue);
    expect(editState.updateItemPrices, isFalse);
    expect(editState.supplierInvoiceNo, 'SUP-INV-1');

    notifier.setQty(0, 3000);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final PurchaseInvoiceRow edited = await notifier.save();
    expect(edited.id, saved.id);
    expect(edited.entryNo, 'PUR/2026-27/0001');
    expect(edited.roundOff, -30);
    expect(edited.grandTotal, 33600);
  });

  testWidgets(
    'shared InvoiceTotalsPanel hides payment mode when optional and CancelDocumentDialog submits reason',
    (WidgetTester tester) async {
      final TextEditingController notesCtrl = TextEditingController();
      addTearDown(notesCtrl.dispose);
      bool savedCalled = false;
      bool clearedCalled = false;
      String? confirmedReason;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => Row(
                children: <Widget>[
                  SizedBox(
                    width: 320,
                    child: InvoiceTotalsPanel(
                      totals: const InvoiceTotals(
                        subtotal: 10000,
                        discountTotal: 0,
                        taxableTotal: 10000,
                        cgst: 900,
                        sgst: 900,
                        igst: 0,
                        roundOff: 0,
                        grandTotal: 11800,
                      ),
                      dimmed: false,
                      canSave: true,
                      saving: false,
                      notesController: notesCtrl,
                      onNotesChanged: (_) {},
                      onSave: () => savedCalled = true,
                      onClear: () => clearedCalled = true,
                      showPaymentMode: false,
                      extraControls: const <Widget>[Text('Extra Option')],
                    ),
                  ),
                  TextButton(
                    onPressed: () => showCancelDocumentDialog(
                      context,
                      title: 'Cancel Test',
                      reasonLabel: 'Reason',
                      confirmLabel: 'Confirm Cancel',
                      successMessage: 'Cancelled!',
                      logArea: 'test',
                      onConfirm: (String reason) async {
                        confirmedReason = reason;
                      },
                    ),
                    child: const Text('Open Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Payment Mode'), findsNothing);
      expect(find.text('Save & Print (F8)'), findsNothing);
      expect(find.text('Extra Option'), findsOneWidget);
      expect(find.text('₹118.00'), findsOneWidget);

      await tester.tap(find.text('Save (F5)'));
      await tester.tap(find.text('Clear'));
      expect(savedCalled, isTrue);
      expect(clearedCalled, isTrue);

      await tester.tap(find.text('Open Cancel'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Wrong bill');
      await tester.tap(find.text('Confirm Cancel'));
      await tester.pumpAndSettle();
      expect(confirmedReason, 'Wrong bill');
    },
  );

  test(
    'repeat scans of the same item add 1 unit (1000 milli) per scan',
    () async {
      final ProviderContainer container = await setupEnv();
      final PurchaseDraftNotifier notifier = container.read(
        purchaseDraftProvider.notifier,
      );
      await notifier.newPurchase();
      notifier.addItem(itemA);
      notifier.addItem(itemA);
      notifier.addItem(itemA);
      await pumpEventQueue();

      final PurchaseDraftState state = container.read(purchaseDraftProvider);
      expect(state.lines, hasLength(1));
      expect(state.lines.single.qtyMilli, 3000);
    },
  );
}
