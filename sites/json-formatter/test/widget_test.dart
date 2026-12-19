import 'package:flutter_test/flutter_test.dart';
import 'package:json_formatter/main.dart';

void main() {
  testWidgets('renders JSON Formatter workspace', (tester) async {
    await tester.pumpWidget(const JsonFormatterApp());
    expect(find.text('JSON Formatter'), findsOneWidget);
    expect(find.text('Valid JSON'), findsOneWidget);
  });
}
