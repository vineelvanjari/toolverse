import 'package:flutter_test/flutter_test.dart';
import 'package:word_counter/main.dart';

void main() {
  testWidgets('renders Word Counter workspace', (tester) async {
    await tester.pumpWidget(const WordCounterApp());
    expect(find.text('Word Counter'), findsOneWidget);
    expect(find.text('Words'), findsOneWidget);
  });
}
