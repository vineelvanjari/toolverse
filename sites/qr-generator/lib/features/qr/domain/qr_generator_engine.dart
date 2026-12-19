import 'dart:math' as math;

import 'package:qr/qr.dart';

enum QrContentType {
  text('Text'),
  url('URL'),
  email('Email'),
  phone('Phone'),
  wifi('Wi-Fi'),
  vcard('Contact (vCard)');

  const QrContentType(this.label);
  final String label;
}

enum WifiEncryption {
  wpa('WPA/WPA2/WPA3', 'WPA'),
  wep('WEP', 'WEP'),
  none('None (Open)', 'nopass');

  const WifiEncryption(this.label, this.qrValue);
  final String label;
  final String qrValue;
}

class QrBuildResult {
  const QrBuildResult({required this.payload, this.image, this.error});

  const QrBuildResult.error(this.error) : payload = '', image = null;

  final String payload;
  final QrImage? image;
  final String? error;

  bool get isValid => error == null && image != null;
}

class ContrastCheck {
  const ContrastCheck({
    required this.ratio,
    required this.isInverted,
    required this.isLowContrast,
    this.warning,
  });

  final double ratio;
  final bool isInverted;
  final bool isLowContrast;
  final String? warning;
}

class QrGeneratorEngine {
  static const List<int> foregroundPalette = [
    0xFF000000, // Black
    0xFF0F172A, // Slate
    0xFF1E3A8A, // Deep Blue
    0xFF0F766E, // Teal
    0xFF6D28D9, // Violet
    0xFF991B1B, // Crimson
    0xFF92400E, // Brown/Amber
    0xFF64748B, // Gray
  ];

  static const List<int> backgroundPalette = [
    0xFFFFFFFF, // White
    0xFFF8FAFC, // Soft Gray
    0xFFFEF9C3, // Pale Yellow
    0xFFECFDF5, // Mint
    0xFFF5F3FF, // Lavender
    0xFFEFF6FF, // Sky Tint
    0xFF0F172A, // Dark (inverted)
  ];

  static String escapeWifiField(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll(':', r'\:')
        .replaceAll('"', r'\"');
  }

  static String buildTextPayload(String text) => text.trim();

  static String? validateUrlPayload(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Enter a URL to generate a QR code.';
    final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(withScheme);
    if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) {
      return 'Enter a valid URL (for example, https://example.com).';
    }
    return null;
  }

  static String buildUrlPayload(String raw) {
    final trimmed = raw.trim();
    return trimmed.contains('://') ? trimmed : 'https://$trimmed';
  }

  static ({String? payload, String? error}) buildEmailPayload({
    required String address,
    String subject = '',
    String body = '',
  }) {
    final email = address.trim();
    if (email.isEmpty) {
      return (payload: null, error: 'Enter an email address.');
    }
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      return (payload: null, error: 'Enter a valid email address.');
    }
    final params = <String, String>{};
    if (subject.trim().isNotEmpty) params['subject'] = subject.trim();
    if (body.trim().isNotEmpty) params['body'] = body.trim();
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: params.isEmpty ? null : params,
    );
    return (payload: uri.toString(), error: null);
  }

  static ({String? payload, String? error}) buildPhonePayload(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    if (cleaned.isEmpty) {
      return (payload: null, error: 'Enter a phone number.');
    }
    if (!RegExp(r'^\+?[0-9]{5,20}$').hasMatch(cleaned)) {
      return (
        payload: null,
        error: 'Enter a valid phone number (digits with optional leading +).',
      );
    }
    return (payload: 'tel:$cleaned', error: null);
  }

  static ({String? payload, String? error}) buildWifiPayload({
    required String ssid,
    required String password,
    required WifiEncryption encryption,
    bool hidden = false,
  }) {
    final cleanSsid = ssid.trim();
    if (cleanSsid.isEmpty) {
      return (payload: null, error: 'Enter the Wi-Fi network name (SSID).');
    }
    if (encryption != WifiEncryption.none && password.isEmpty) {
      return (
        payload: null,
        error: 'Enter a Wi-Fi password or select "None (Open)".',
      );
    }
    if (encryption == WifiEncryption.wep &&
        password.length != 5 &&
        password.length != 13 &&
        password.length != 10 &&
        password.length != 26) {
      return (
        payload: null,
        error: 'WEP keys must be 5/13 ASCII characters or 10/26 hex digits.',
      );
    }
    final escapedSsid = escapeWifiField(cleanSsid);
    final escapedPass = escapeWifiField(password);
    final hiddenFlag = hidden ? 'true' : 'false';
    final passPart = encryption == WifiEncryption.none ? '' : 'P:$escapedPass;';
    return (
      payload:
          'WIFI:T:${encryption.qrValue};S:$escapedSsid;${passPart}H:$hiddenFlag;;',
      error: null,
    );
  }

  static ({String? payload, String? error}) buildVCardPayload({
    required String firstName,
    String lastName = '',
    String organization = '',
    String phone = '',
    String email = '',
    String website = '',
  }) {
    final first = firstName.trim();
    final last = lastName.trim();
    if (first.isEmpty && last.isEmpty) {
      return (payload: null, error: 'Enter at least a first or last name.');
    }
    final fullName = [first, last].where((p) => p.isNotEmpty).join(' ');
    final lines = <String>[
      'BEGIN:VCARD',
      'VERSION:3.0',
      'N:$last;$first;;;',
      'FN:$fullName',
      if (organization.trim().isNotEmpty) 'ORG:${organization.trim()}',
      if (phone.trim().isNotEmpty) 'TEL:${phone.trim()}',
      if (email.trim().isNotEmpty) 'EMAIL:${email.trim()}',
      if (website.trim().isNotEmpty) 'URL:${website.trim()}',
      'END:VCARD',
    ];
    return (payload: lines.join('\r\n'), error: null);
  }

  static QrBuildResult generate({
    required String payload,
    required QrErrorCorrectLevel errorCorrectLevel,
  }) {
    if (payload.isEmpty) {
      return const QrBuildResult.error('Enter content to generate a QR code.');
    }
    try {
      final qrCode = QrCode(
        payload: QrPayload.fromString(payload),
        errorCorrectLevel: errorCorrectLevel,
      );
      final qrImage = QrImage(qrCode);
      return QrBuildResult(payload: payload, image: qrImage);
    } on InputTooLongException {
      return const QrBuildResult.error(
        'Content is too long for a QR code at this error correction level. Shorten the input or select a lower error correction level (L).',
      );
    } catch (e) {
      return QrBuildResult.error('Unable to encode QR code: $e');
    }
  }

  static double relativeLuminance(int argb) {
    double channel(int c) {
      final s = c / 255.0;
      return s <= 0.03928
          ? s / 12.92
          : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b);
  }

  static ContrastCheck checkContrast(int fgArgb, int bgArgb) {
    final lFg = relativeLuminance(fgArgb);
    final lBg = relativeLuminance(bgArgb);
    final lighter = math.max(lFg, lBg);
    final darker = math.min(lFg, lBg);
    final ratio = (lighter + 0.05) / (darker + 0.05);
    final isInverted = lFg > lBg;
    final isLowContrast = ratio < 4.0;

    String? warning;
    if (ratio < 2.5) {
      warning =
          'Very low contrast (${ratio.toStringAsFixed(1)}:1). Most scanners will fail to read this QR code.';
    } else if (isLowContrast) {
      warning =
          'Low contrast (${ratio.toStringAsFixed(1)}:1). Choose a darker foreground and lighter background for reliable scanning.';
    } else if (isInverted) {
      warning = 'Inverted colors detected (light modules on dark background). Some older scanners may struggle with inverted QR codes.';
    }

    return ContrastCheck(
      ratio: ratio,
      isInverted: isInverted,
      isLowContrast: isLowContrast,
      warning: warning,
    );
  }

  static String colorToHex(int argb) {
    final rgb = argb & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static String toSvg({
    required QrImage qrImage,
    required int fgArgb,
    required int bgArgb,
    int quietZoneModules = 4,
    int moduleSize = 10,
  }) {
    final count = qrImage.moduleCount;
    final totalModules = count + quietZoneModules * 2;
    final size = totalModules * moduleSize;
    final fgHex = colorToHex(fgArgb);
    final bgHex = colorToHex(bgArgb);

    final pathBuffer = StringBuffer();
    for (int r = 0; r < count; r++) {
      for (int c = 0; c < count; c++) {
        if (qrImage.isDark(r, c)) {
          final x = (c + quietZoneModules) * moduleSize;
          final y = (r + quietZoneModules) * moduleSize;
          pathBuffer.write(
            'M$x,${y}h${moduleSize}v${moduleSize}h-${moduleSize}z',
          );
        }
      }
    }

    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $size $size" width="$size" height="$size" shape-rendering="crispEdges">'
        '<rect width="100%" height="100%" fill="$bgHex"/>'
        '<path d="$pathBuffer" fill="$fgHex"/>'
        '</svg>';
  }
}
