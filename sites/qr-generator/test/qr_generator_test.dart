import 'package:flutter_test/flutter_test.dart';
import 'package:qr/qr.dart';
import 'package:qr_generator/features/qr/domain/qr_generator_engine.dart';

void main() {
  group('QrGeneratorEngine', () {
    test('rejects empty input', () {
      final res = QrGeneratorEngine.generate(
        payload: '',
        errorCorrectLevel: QrErrorCorrectLevel.medium,
      );
      expect(res.isValid, isFalse);
    });

    test('generates valid QR image and SVG export', () {
      final res = QrGeneratorEngine.generate(
        payload: 'https://example.com',
        errorCorrectLevel: QrErrorCorrectLevel.medium,
      );
      expect(res.isValid, isTrue);
      expect(res.image!.moduleCount, greaterThanOrEqualTo(21));

      final svg = QrGeneratorEngine.toSvg(
        qrImage: res.image!,
        fgArgb: 0xFF000000,
        bgArgb: 0xFFFFFFFF,
      );
      expect(svg, startsWith('<svg'));
      expect(svg, contains('#000000'));
      expect(svg, contains('#FFFFFF'));
      expect(svg, endsWith('</svg>'));
    });

    test('handles overly long input gracefully', () {
      final huge = 'A' * 5000;
      final res = QrGeneratorEngine.generate(
        payload: huge,
        errorCorrectLevel: QrErrorCorrectLevel.high,
      );
      expect(res.isValid, isFalse);
      expect(res.error, contains('too long'));
    });

    test('validates Wi-Fi, email, phone, URL, and vCard payloads', () {
      final badWifi = QrGeneratorEngine.buildWifiPayload(
        ssid: '',
        password: 'secret',
        encryption: WifiEncryption.wpa,
      );
      expect(badWifi.error, isNotNull);

      final goodWifi = QrGeneratorEngine.buildWifiPayload(
        ssid: 'Cafe;Guest',
        password: 'pass:word',
        encryption: WifiEncryption.wpa,
      );
      expect(
        goodWifi.payload,
        r'WIFI:T:WPA;S:Cafe\;Guest;P:pass\:word;H:false;;',
      );

      expect(
        QrGeneratorEngine.buildEmailPayload(address: 'invalid').error,
        isNotNull,
      );
      expect(QrGeneratorEngine.buildPhonePayload('abc').error, isNotNull);
      expect(QrGeneratorEngine.validateUrlPayload('not a url'), isNotNull);
      final vcard = QrGeneratorEngine.buildVCardPayload(
        firstName: 'Ada',
        lastName: 'Lovelace',
        email: 'ada@example.com',
      );
      expect(vcard.payload, contains('BEGIN:VCARD'));
      expect(vcard.payload, contains('FN:Ada Lovelace'));
    });

    test('detects low contrast and inverted color warnings', () {
      final high = QrGeneratorEngine.checkContrast(0xFF000000, 0xFFFFFFFF);
      expect(high.ratio, greaterThan(20));
      expect(high.warning, isNull);

      final bad = QrGeneratorEngine.checkContrast(0xFFCBD5E1, 0xFFFFFFFF);
      expect(bad.isLowContrast, isTrue);
      expect(bad.warning, isNotNull);

      final inverted = QrGeneratorEngine.checkContrast(0xFFFFFFFF, 0xFF0F172A);
      expect(inverted.isInverted, isTrue);
      expect(inverted.warning, isNotNull);
    });
  });
}
