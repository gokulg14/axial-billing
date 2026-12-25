import 'package:axial_billing/core/l10n/app_localizations.dart';
import 'package:axial_billing/services/tax_models.dart';
import 'package:axial_billing/widgets/app_toast.dart';
import 'package:axial_billing/widgets/confirm_dialog.dart';
import 'package:axial_billing/widgets/date_field.dart';
import 'package:axial_billing/widgets/invoice_lines_grid.dart';
import 'package:axial_billing/widgets/percent_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapWithL10n(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets(
    'PercentField parses decimals to percentX100, selects all on focus, and formats on blur',
    (WidgetTester tester) async {
      int? latestPct;
      final FocusNode pctFocus = FocusNode();
      final FocusNode otherFocus = FocusNode();
      addTearDown(() {
        pctFocus.dispose();
        otherFocus.dispose();
      });

      await tester.pumpWidget(
        _wrapWithL10n(
          Column(
            children: <Widget>[
              PercentField(
                label: 'Discount',
                focusNode: pctFocus,
                onChanged: (int? val) => latestPct = val,
              ),
              TextField(focusNode: otherFocus),
            ],
          ),
        ),
      );

      final Finder field = find.byType(TextField).first;
      await tester.enterText(field, '12.50');
      expect(latestPct, 1250);

      otherFocus.requestFocus();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller?.text, '12.5');

      pctFocus.requestFocus();
      await tester.pumpAndSettle();
      final TextEditingController ctrl = tester
          .widget<TextField>(field)
          .controller!;
      expect(ctrl.selection.baseOffset, 0);
      expect(ctrl.selection.extentOffset, '12.5'.length);

      await tester.enterText(field, '101');
      expect(latestPct, isNull);
    },
  );

  testWidgets(
    'DateField formats DD/MM/YYYY and opens date picker when enabled',
    (WidgetTester tester) async {
      DateTime picked = DateTime(2026, 12, 17);

      await tester.pumpWidget(
        _wrapWithL10n(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return DateField(
                value: picked,
                firstDate: DateTime(2025, 4, 1),
                lastDate: DateTime(2026, 12, 31),
                label: 'Date',
                onChanged: (DateTime d) => setState(() => picked = d),
              );
            },
          ),
        ),
      );

      expect(find.text('17/12/2026'), findsOneWidget);
      await tester.tap(find.byType(DateField));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);

      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(picked, DateTime(2026, 12, 15));
    },
  );

  testWidgets(
    'ConfirmDialog returns true/false and showAppToast replaces prior snackbar',
    (WidgetTester tester) async {
      bool? dialogResult;
      await tester.pumpWidget(
        _wrapWithL10n(
          Builder(
            builder: (BuildContext context) {
              return Column(
                children: <Widget>[
                  ElevatedButton(
                    onPressed: () async {
                      dialogResult = await ConfirmDialog.show(
                        context,
                        title: 'Confirm Delete',
                        message: 'Are you sure?',
                        danger: true,
                      );
                    },
                    child: const Text('Ask'),
                  ),
                  ElevatedButton(
                    onPressed: () => showAppToast(context, 'First'),
                    child: const Text('Toast1'),
                  ),
                  ElevatedButton(
                    onPressed: () =>
                        showAppToast(context, 'Second', isError: true),
                    child: const Text('Toast2'),
                  ),
                ],
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Delete'), findsOneWidget);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(dialogResult, isTrue);

      await tester.tap(find.text('Toast1'));
      await tester.pump();
      expect(find.text('First'), findsOneWidget);

      await tester.tap(find.text('Toast2'));
      await tester.pump();
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
    },
  );

  testWidgets(
    'InvoiceLinesGrid commits on Enter/Tab/blur, traverses cells, deletes only when unfocused, and renders warnings',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final List<(int, int)> qtyCommits = <(int, int)>[];
      final List<(int, int)> rateCommits = <(int, int)>[];
      final List<(int, int)> discCommits = <(int, int)>[];
      final List<int> removed = <int>[];

      await tester.pumpWidget(
        _wrapWithL10n(
          SizedBox(
            height: 400,
            child: InvoiceLinesGrid(
              lines: const <GridLine>[
                GridLine(
                  itemId: 1,
                  name: 'T-A',
                  hsn: '1234',
                  unit: 'Nos',
                  qtyMilli: 1000,
                  rate: 10000,
                  discountValue: 0,
                  taxPercentX100: 1800,
                  lineTotal: 11800,
                  warning: 'Not enough stock for T-A.',
                ),
                GridLine(
                  itemId: 2,
                  name: 'T-B',
                  hsn: '5678',
                  unit: 'Nos',
                  qtyMilli: 2000,
                  rate: 25050,
                  discountValue: 500,
                  taxPercentX100: 500,
                  lineTotal: 50000,
                ),
              ],
              discountMode: DiscountMode.percent,
              showDiscount: true,
              rateLabel: 'Rate',
              onQtyChanged: (int i, int m) => qtyCommits.add((i, m)),
              onRateChanged: (int i, int p) => rateCommits.add((i, p)),
              onDiscountChanged: (int i, int d) => discCommits.add((i, d)),
              onRemove: removed.add,
            ),
          ),
        ),
      );

      expect(find.text('Not enough stock for T-A.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Typing into row 0 Qty does NOT commit on every keystroke.
      final Finder row0Qty = find.byType(TextField).at(0);
      await tester.tap(row0Qty);
      await tester.enterText(row0Qty, '3');
      expect(qtyCommits, isEmpty);

      // Pressing Delete while a cell is focused does NOT remove the row.
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      expect(removed, isEmpty);

      // Submitting (Enter) commits Qty and moves focus to Rate!
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(qtyCommits, <(int, int)>[(0, 3000)]);

      // Typing into row 0 Rate and pressing Tab commits Rate and moves to Discount.
      final Finder row0Rate = find.byType(TextField).at(1);
      await tester.enterText(row0Rate, '120');
      expect(rateCommits, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(rateCommits, <(int, int)>[(0, 12000)]);

      // Typing Discount and losing focus via Tab moves to next row Qty and commits Discount.
      final Finder row0Disc = find.byType(TextField).at(2);
      await tester.enterText(row0Disc, '10');
      expect(discCommits, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(discCommits, <(int, int)>[(0, 1000)]);

      // Next row's Qty now has focus.
      final FocusNode? row1QtyFocus = tester
          .widget<TextField>(find.byType(TextField).at(3))
          .focusNode;
      expect(row1QtyFocus?.hasFocus, isTrue);

      // Clicking non-editable row area unfocuses cells; Delete removes selected row.
      await tester.tap(find.text('T-A'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();
      expect(removed, <int>[0]);
    },
  );
}
