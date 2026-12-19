import 'package:flutter_test/flutter_test.dart';
import 'package:qr_generator/main.dart';

void main() {
  testWidgets('renders QR Code Generator workspace', (tester) async {
    await tester.pumpWidget(const QrGeneratorApp());
    expect(find.text('QR Code Generator'), findsOneWidget);
    expect(find.text('Live QR Preview'), findsOneWidget);
  });
}
