import 'package:age_calculator/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders Age Calculator workspace', (tester) async {
    await tester.pumpWidget(const AgeCalculatorApp());
    expect(find.text('Age Calculator'), findsOneWidget);
    expect(find.text('Exact Age'), findsOneWidget);
  });
}
