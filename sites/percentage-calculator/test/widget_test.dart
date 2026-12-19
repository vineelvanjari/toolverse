import 'package:flutter_test/flutter_test.dart';
import 'package:percentage_calculator/main.dart';

void main() {
  testWidgets('renders Percentage Calculator workspace', (tester) async {
    await tester.pumpWidget(const PercentageCalculatorApp());
    expect(find.text('Percentage Calculator'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
  });
}
