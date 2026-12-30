import 'package:axial_billing/widgets/money_field.dart';
import 'package:axial_billing/widgets/qty_field.dart';
import 'package:axial_billing/widgets/search_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'MoneyField formats Indian grouping on blur, selects all on focus, and emits paise',
    (WidgetTester tester) async {
      int? latestPaise;
      final FocusNode focus = FocusNode();
      final FocusNode nextFocus = FocusNode();
      addTearDown(() {
        focus.dispose();
        nextFocus.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                MoneyField(
                  label: 'Price',
                  focusNode: focus,
                  onChanged: (int? paise) => latestPaise = paise,
                ),
                TextField(focusNode: nextFocus),
              ],
            ),
          ),
        ),
      );

      final Finder field = find.byType(TextField).first;
      await tester.enterText(field, '123456.78');
      expect(latestPaise, 12345678);

      // Blur -> formats with Indian grouping.
      nextFocus.requestFocus();
      await tester.pumpAndSettle();
      final TextField blurred = tester.widget<TextField>(field);
      expect(blurred.controller?.text, '1,23,456.78');
      expect(blurred.textAlign, TextAlign.right);

      // Focus again -> selects all text.
      focus.requestFocus();
      await tester.pumpAndSettle();
      final TextEditingController ctrl = blurred.controller!;
      expect(ctrl.selection.baseOffset, 0);
      expect(ctrl.selection.extentOffset, '1,23,456.78'.length);

      // Disallows negative values by default.
      await tester.enterText(field, '-10.50');
      expect(latestPaise, isNull);
    },
  );

  testWidgets('QtyField trims trailing zeros on blur and emits milli-units', (
    WidgetTester tester,
  ) async {
    int? latestMilli;
    final FocusNode focus = FocusNode();
    final FocusNode nextFocus = FocusNode();
    addTearDown(() {
      focus.dispose();
      nextFocus.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              QtyField(
                label: 'Qty',
                focusNode: focus,
                onChanged: (int? milli) => latestMilli = milli,
              ),
              TextField(focusNode: nextFocus),
            ],
          ),
        ),
      ),
    );

    final Finder field = find.byType(TextField).first;
    await tester.enterText(field, '1.500');
    expect(latestMilli, 1500);

    nextFocus.requestFocus();
    await tester.pumpAndSettle();
    final TextField blurred = tester.widget<TextField>(field);
    expect(blurred.controller?.text, '1.5');
  });

  testWidgets(
    'SearchField prioritizes exactMatch on Enter, supports arrows, calls onNotFound, clears and keeps focus',
    (WidgetTester tester) async {
      final List<String> selected = <String>[];
      int notFoundCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SearchField<String>(
              hint: 'Search item',
              autofocus: true,
              search: (String q) async {
                if (q == 'missing') {
                  return <String>[];
                }
                return <String>['Alpha', 'Beta'];
              },
              exactMatch: (String q) async => q == 'EXACT' ? 'ExactHit' : null,
              itemBuilder: (BuildContext context, String item) => Text(item),
              onSelected: selected.add,
              onNotFound: () => notFoundCount++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // ArrowDown + Enter selects second overlay item and clears input.
      await tester.enterText(find.byType(TextField), 'a');
      await tester.pumpAndSettle();
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('Beta'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(selected, <String>['Beta']);
      final TextField tf = tester.widget<TextField>(find.byType(TextField));
      expect(tf.controller?.text, '');
      expect(tf.focusNode?.hasFocus, isTrue);

      // exactMatch takes priority over search results on Enter.
      await tester.enterText(find.byType(TextField), 'EXACT');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(selected, <String>['Beta', 'ExactHit']);

      // Empty results + Enter fires onNotFound.
      await tester.enterText(find.byType(TextField), 'missing');
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(notFoundCount, 1);
    },
  );

  testWidgets(
    'SearchField detects fast scan on Enter/Tab without overlay, keeps focus on Tab, preserves slow manual search, and ignores empty Enter/Tab',
    (WidgetTester tester) async {
      DateTime clock = DateTime(2026, 11, 23, 10, 0);
      final List<String> selected = <String>[];
      final List<String> missingQueries = <String>[];
      final FocusNode nextFieldFocus = FocusNode();
      addTearDown(nextFieldFocus.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                SearchField<String>(
                  hint: 'Search item',
                  autofocus: true,
                  clock: () => clock,
                  search: (String q) async {
                    if (q.startsWith('SLOW')) {
                      return <String>['Slow Option 1', 'Slow Option 2'];
                    }
                    return <String>[];
                  },
                  exactMatch: (String q) async =>
                      q == 'AX00000001' ? 'ItemAX1' : null,
                  itemBuilder: (BuildContext _, String item) => Text(item),
                  onSelected: selected.add,
                  onBarcodeNotFound: missingQueries.add,
                ),
                TextField(focusNode: nextFieldFocus),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder searchField = find.byType(TextField).first;

      // Stray Enter or Tab on empty input does nothing.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      expect(missingQueries, isEmpty);

      // Re-focus search box, then send fast barcode characters followed by Tab:
      // no overlay opens, exactMatch runs, Tab is consumed (focus stays in SearchField).
      await tester.tap(searchField);
      await tester.pump();
      final String code = 'AX00000001';
      for (int i = 1; i <= code.length; i++) {
        clock = clock.add(const Duration(milliseconds: 8));
        await tester.enterText(searchField, code.substring(0, i));
        await tester.pump();
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(selected, <String>['ItemAX1']);
      expect(nextFieldFocus.hasFocus, isFalse);
      final TextField sfAfterTab = tester.widget<TextField>(searchField);
      expect(sfAfterTab.focusNode?.hasFocus, isTrue);

      // Fast scan of missing barcode followed by Enter clears box and notifies missingQueries without opening overlay.
      const String unknown = '99998888';
      for (int i = 1; i <= unknown.length; i++) {
        clock = clock.add(const Duration(milliseconds: 8));
        await tester.enterText(searchField, unknown.substring(0, i));
        await tester.pump();
      }
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(missingQueries, <String>['99998888']);
      expect(tester.widget<TextField>(searchField).controller?.text, isEmpty);

      // Slow typing keeps manual overlay behavior.
      const String manual = 'SLOW';
      for (int i = 1; i <= manual.length; i++) {
        clock = clock.add(const Duration(milliseconds: 120));
        await tester.enterText(searchField, manual.substring(0, i));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Slow Option 1'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(selected.last, 'Slow Option 1');
    },
  );
}
