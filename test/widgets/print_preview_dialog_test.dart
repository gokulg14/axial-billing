import 'dart:io';
import 'dart:typed_data';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/l10n/app_localizations.dart';
import 'package:axial_billing/core/l10n/app_localizations_ml.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/print_service.dart';
import 'package:axial_billing/services/report_export_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/widgets/app_toast.dart';
import 'package:axial_billing/widgets/print_preview_dialog.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_printer_gateway.dart';

class _TestSavePrintService extends PrintService {
  _TestSavePrintService(
    super.gateway,
    super.sales,
    super.company,
    super.settings,
    super.items,
  );

  String? savedSuggestedName;
  Uint8List? savedBytes;

  @override
  Future<File?> savePdf(
    Uint8List bytes,
    String suggestedName, {
    ReportSavePathPicker? pickPath,
  }) async {
    savedSuggestedName = suggestedName;
    savedBytes = bytes;
    return File(suggestedName);
  }
}

void main() {
  const AppUser staffUser = AppUser(
    id: 2,
    username: 'cashier',
    fullName: 'Cashier',
    role: Role.user,
    mustChangePassword: false,
  );

  testWidgets('showAppToast triggers optional action callback', (
    WidgetTester tester,
  ) async {
    bool tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => ElevatedButton(
              onPressed: () => showAppToast(
                context,
                'Barcode not found.',
                isError: true,
                actionLabel: 'Add item',
                onAction: () => tapped = true,
              ),
              child: const Text('Trigger'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });

  testWidgets(
    'PrintPreviewDialog renders fake preview, offers dialog on missing printer, saves PDF, shows errors, and has zero overflow in Malayalam at 1366x768',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      final FakePrinterGateway gateway = FakePrinterGateway();
      addTearDown(() async {
        Session.current = null;
        await db.close();
      });

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          printerGatewayProvider.overrideWithValue(gateway),
          pdfPreviewBuilderProvider.overrideWithValue(
            (Future<Uint8List> Function() build) =>
                const Center(child: Text('FAKE_PREVIEW_SURFACE')),
          ),
        ],
      );
      addTearDown(container.dispose);

      final _TestSavePrintService printService = _TestSavePrintService(
        gateway,
        container.read(salesServiceProvider),
        container.read(companyServiceProvider),
        container.read(settingsServiceProvider),
        container.read(itemServiceProvider),
      );
      final ProviderContainer uiContainer = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          printerGatewayProvider.overrideWithValue(gateway),
          printServiceProvider.overrideWithValue(printService),
          pdfPreviewBuilderProvider.overrideWithValue(
            (Future<Uint8List> Function() build) =>
                const Center(child: Text('FAKE_PREVIEW_SURFACE')),
          ),
        ],
      );
      addTearDown(uiContainer.dispose);
      Session.current = staffUser;

      final Uint8List sampleBytes = Uint8List.fromList(<int>[37, 80, 68, 70]);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: uiContainer,
          child: MaterialApp(
            locale: const Locale('ml'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (BuildContext context) => ElevatedButton(
                  onPressed: () => PrintPreviewDialog.show(
                    context,
                    build: () async => sampleBytes,
                    title: 'INV/2026-27/0001',
                    suggestedFileName: 'inv_1.pdf',
                    printerName: 'Missing Printer',
                  ),
                  child: const Text('Open Preview'),
                ),
              ),
            ),
          ),
        ),
      );

      final AppLocalizationsMl ml = AppLocalizationsMl();
      await tester.tap(find.text('Open Preview'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('FAKE_PREVIEW_SURFACE'), findsOneWidget);

      // Save as PDF delegates to PrintService.savePdf and shows toast.
      await tester.tap(find.text(ml.printSaveAsPdfBtn));
      await tester.pumpAndSettle();
      expect(printService.savedSuggestedName, 'inv_1.pdf');
      expect(printService.savedBytes, sampleBytes);
      expect(find.text(ml.printPdfSaved('inv_1.pdf')), findsOneWidget);

      // Print with missing printer opens "Use print dialog" confirmation -> falls back to dialog.
      await tester.tap(find.text(ml.printPrintBtn));
      await tester.pumpAndSettle();
      expect(
        find.text(ml.printUseDialogPrompt('Missing Printer')),
        findsOneWidget,
      );
      await tester.tap(find.text(ml.printUseDialogInstead).last);
      await tester.pumpAndSettle();
      expect(gateway.calls.single.kind, 'dialog');

      // Unexpected gateway failure shows error toast.
      gateway.errorToThrow = const AppException(
        'Offline',
        key: 'errPrintFailed',
        params: <String, String>{'reason': 'Offline'},
      );
      await tester.tap(find.text(ml.printPrintBtn));
      await tester.pumpAndSettle();
      expect(find.textContaining(ml.printUseDialogInstead), findsNothing);
      expect(find.text(ml.errPrintFailed('Offline')), findsOneWidget);
    },
  );

  testWidgets('PrintPreviewDialog has zero overflow in English at 1366x768', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ProviderContainer container = ProviderContainer(
      overrides: [
        pdfPreviewBuilderProvider.overrideWithValue(
          (_) => const Center(child: Text('FAKE_PREVIEW_EN')),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () => PrintPreviewDialog.show(
                  context,
                  build: () async => Uint8List.fromList(<int>[37, 80, 68, 70]),
                  title: 'INV/2026-27/0001',
                  suggestedFileName: 'inv_1.pdf',
                ),
                child: const Text('Open EN Preview'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open EN Preview'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('FAKE_PREVIEW_EN'), findsOneWidget);
  });
}
