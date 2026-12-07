import 'package:axial_billing/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AxialApp renders app name', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: AxialApp()));
    await tester.pumpAndSettle();
    expect(find.text('AXIAL'), findsOneWidget);
  });
}
