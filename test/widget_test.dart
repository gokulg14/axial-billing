import 'package:axial_billing/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AxialApp renders app name', (WidgetTester tester) async {
    await tester.pumpWidget(const AxialApp());
    expect(find.text('AXIAL'), findsOneWidget);
  });
}
