import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../../core/utils/file_download.dart';
import '../../../core/utils/theme_bridge.dart';
import '../domain/qr_generator_engine.dart';

class QrGeneratorPage extends StatefulWidget {
  const QrGeneratorPage({
    super.key,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<QrGeneratorPage> createState() => _QrGeneratorPageState();
}

class _QrGeneratorPageState extends State<QrGeneratorPage> {
  QrContentType _type = QrContentType.url;
  QrErrorCorrectLevel _ecc = QrErrorCorrectLevel.medium;
  int _fgColor = QrGeneratorEngine.foregroundPalette.first;
  int _bgColor = QrGeneratorEngine.backgroundPalette.first;
  WifiEncryption _wifiEnc = WifiEncryption.wpa;
  bool _wifiHidden = false;

  final _textCtrl = TextEditingController(text: 'Hello from TOOLVERSE!');
  final _urlCtrl = TextEditingController(text: 'https://example.com');
  final _emailCtrl = TextEditingController();
  final _emailSubCtrl = TextEditingController();
  final _emailBodyCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _wifiSsidCtrl = TextEditingController();
  final _wifiPassCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _orgCtrl = TextEditingController();
  final _vcardPhoneCtrl = TextEditingController();
  final _vcardEmailCtrl = TextEditingController();
  final _vcardWebCtrl = TextEditingController();

  @override
  void dispose() {
    for (final c in [
      _textCtrl,
      _urlCtrl,
      _emailCtrl,
      _emailSubCtrl,
      _emailBodyCtrl,
      _phoneCtrl,
      _wifiSsidCtrl,
      _wifiPassCtrl,
      _firstNameCtrl,
      _lastNameCtrl,
      _orgCtrl,
      _vcardPhoneCtrl,
      _vcardEmailCtrl,
      _vcardWebCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  QrBuildResult _buildQr() {
    String payload;
    switch (_type) {
      case QrContentType.text:
        payload = QrGeneratorEngine.buildTextPayload(_textCtrl.text);
        if (payload.isEmpty) {
          return const QrBuildResult.error('Enter text to generate a QR code.');
        }
      case QrContentType.url:
        final err = QrGeneratorEngine.validateUrlPayload(_urlCtrl.text);
        if (err != null) return QrBuildResult.error(err);
        payload = QrGeneratorEngine.buildUrlPayload(_urlCtrl.text);
      case QrContentType.email:
        final res = QrGeneratorEngine.buildEmailPayload(
          address: _emailCtrl.text,
          subject: _emailSubCtrl.text,
          body: _emailBodyCtrl.text,
        );
        if (res.error != null) return QrBuildResult.error(res.error);
        payload = res.payload!;
      case QrContentType.phone:
        final res = QrGeneratorEngine.buildPhonePayload(_phoneCtrl.text);
        if (res.error != null) return QrBuildResult.error(res.error);
        payload = res.payload!;
      case QrContentType.wifi:
        final res = QrGeneratorEngine.buildWifiPayload(
          ssid: _wifiSsidCtrl.text,
          password: _wifiPassCtrl.text,
          encryption: _wifiEnc,
          hidden: _wifiHidden,
        );
        if (res.error != null) return QrBuildResult.error(res.error);
        payload = res.payload!;
      case QrContentType.vcard:
        final res = QrGeneratorEngine.buildVCardPayload(
          firstName: _firstNameCtrl.text,
          lastName: _lastNameCtrl.text,
          organization: _orgCtrl.text,
          phone: _vcardPhoneCtrl.text,
          email: _vcardEmailCtrl.text,
          website: _vcardWebCtrl.text,
        );
        if (res.error != null) return QrBuildResult.error(res.error);
        payload = res.payload!;
    }
    return QrGeneratorEngine.generate(
      payload: payload,
      errorCorrectLevel: _ecc,
    );
  }

  void _resetSettings() {
    setState(() {
      _fgColor = QrGeneratorEngine.foregroundPalette.first;
      _bgColor = QrGeneratorEngine.backgroundPalette.first;
      _ecc = QrErrorCorrectLevel.medium;
      _wifiEnc = WifiEncryption.wpa;
      _wifiHidden = false;
    });
    _showSnack('QR color & error correction settings reset.');
  }

  Future<void> _copyPayload(QrBuildResult result) async {
    if (!result.isValid) return;
    await Clipboard.setData(ClipboardData(text: result.payload));
    _showSnack('Encoded text copied to clipboard.');
  }

  Future<void> _downloadPng(QrImage image) async {
    const size = 1024.0;
    const quietZone = 4;
    final totalModules = image.moduleCount + quietZone * 2;
    final cell = size / totalModules;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, size, size),
      Paint()..color = Color(_bgColor),
    );
    final fgPaint = Paint()
      ..color = Color(_fgColor)
      ..isAntiAlias = false;

    for (int r = 0; r < image.moduleCount; r++) {
      for (int c = 0; c < image.moduleCount; c++) {
        if (image.isDark(r, c)) {
          final x = (c + quietZone) * cell;
          final y = (r + quietZone) * cell;
          canvas.drawRect(Rect.fromLTWH(x, y, cell + 0.5, cell + 0.5), fgPaint);
        }
      }
    }

    final picture = recorder.endRecording();
    final uiImage = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      _showSnack('Could not render PNG bytes.');
      return;
    }
    final ok = downloadBytesFile(
      filename: 'toolverse-qr.png',
      bytes: byteData.buffer.asUint8List(),
      mimeType: 'image/png',
    );
    _showSnack(
      ok
          ? 'Downloaded toolverse-qr.png.'
          : 'Direct PNG download is available on Web.',
    );
  }

  void _downloadSvg(QrImage image) {
    final svg = QrGeneratorEngine.toSvg(
      qrImage: image,
      fgArgb: _fgColor,
      bgArgb: _bgColor,
    );
    final ok = downloadTextFile(
      filename: 'toolverse-qr.svg',
      content: svg,
      mimeType: 'image/svg+xml;charset=utf-8',
    );
    _showSnack(
      ok
          ? 'Downloaded toolverse-qr.svg.'
          : 'Direct SVG download is available on Web.',
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final result = _buildQr();
    final contrast = QrGeneratorEngine.checkContrast(_fgColor, _bgColor);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 780;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(theme, colors),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in QrContentType.values)
                            ChoiceChip(
                              label: Text(t.label),
                              selected: _type == t,
                              onSelected: (_) => setState(() => _type = t),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _buildFormCard(theme, colors),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 5,
                              child: _buildPreviewCard(
                                theme,
                                colors,
                                result,
                                contrast,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _buildFormCard(theme, colors),
                        const SizedBox(height: 14),
                        _buildPreviewCard(theme, colors, result, contrast),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, ColorScheme colors) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.qr_code_2, color: colors.onPrimary, size: 22),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'QR Code Generator',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Local PNG & SVG QR codes · Zero server upload',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: widget.themeMode == ThemeMode.dark
              ? 'Switch to light mode'
              : 'Switch to dark mode',
          onPressed: () {
            widget.onToggleTheme();
            persistThemeMode(
              widget.themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            );
          },
          icon: Icon(
            widget.themeMode == ThemeMode.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard(ThemeData theme, ColorScheme colors) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${_type.label} Details',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ..._buildFieldsForType(),
            const Divider(height: 28),
            Text(
              'Appearance & Reliability',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Foreground color',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            _buildSwatchRow(
              palette: QrGeneratorEngine.foregroundPalette,
              selected: _fgColor,
              onSelect: (c) => setState(() => _fgColor = c),
            ),
            const SizedBox(height: 12),
            Text(
              'Background color',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            _buildSwatchRow(
              palette: QrGeneratorEngine.backgroundPalette,
              selected: _bgColor,
              onSelect: (c) => setState(() => _bgColor = c),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<QrErrorCorrectLevel>(
              initialValue: _ecc,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Error Correction Level',
              ),
              items: const [
                DropdownMenuItem(
                  value: QrErrorCorrectLevel.low,
                  child: Text('L — Low (~7% recovery)'),
                ),
                DropdownMenuItem(
                  value: QrErrorCorrectLevel.medium,
                  child: Text('M — Medium (~15% recovery)'),
                ),
                DropdownMenuItem(
                  value: QrErrorCorrectLevel.quartile,
                  child: Text('Q — Quartile (~25% recovery)'),
                ),
                DropdownMenuItem(
                  value: QrErrorCorrectLevel.high,
                  child: Text('H — High (~30% recovery)'),
                ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _ecc = v);
              },
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _resetSettings,
                icon: const Icon(Icons.refresh, size: 17),
                label: const Text('Reset Settings'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildFieldsForType() {
    switch (_type) {
      case QrContentType.text:
        return [
          TextField(
            controller: _textCtrl,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Plain Text',
              hintText: 'Enter any text...',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ];
      case QrContentType.url:
        return [
          TextField(
            controller: _urlCtrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Website URL',
              hintText: 'https://example.com',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ];
      case QrContentType.email:
        return [
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              hintText: 'hello@example.com',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _emailSubCtrl,
            decoration: const InputDecoration(labelText: 'Subject (optional)'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _emailBodyCtrl,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Body (optional)'),
            onChanged: (_) => setState(() {}),
          ),
        ];
      case QrContentType.phone:
        return [
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '+14155550199',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ];
      case QrContentType.wifi:
        return [
          TextField(
            controller: _wifiSsidCtrl,
            decoration: const InputDecoration(labelText: 'Network Name (SSID)'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<WifiEncryption>(
            initialValue: _wifiEnc,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Security Type'),
            items: [
              for (final enc in WifiEncryption.values)
                DropdownMenuItem(value: enc, child: Text(enc.label)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _wifiEnc = v);
            },
          ),
          if (_wifiEnc != WifiEncryption.none) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _wifiPassCtrl,
              decoration: const InputDecoration(labelText: 'Password'),
              onChanged: (_) => setState(() {}),
            ),
          ],
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hidden network'),
            value: _wifiHidden,
            onChanged: (v) => setState(() => _wifiHidden = v ?? false),
          ),
        ];
      case QrContentType.vcard:
        return [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _firstNameCtrl,
                  decoration: const InputDecoration(labelText: 'First Name'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _lastNameCtrl,
                  decoration: const InputDecoration(labelText: 'Last Name'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _orgCtrl,
            decoration: const InputDecoration(
              labelText: 'Organization (optional)',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _vcardPhoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone (optional)'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _vcardEmailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email (optional)'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _vcardWebCtrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: 'Website (optional)'),
            onChanged: (_) => setState(() {}),
          ),
        ];
    }
  }

  Widget _buildSwatchRow({
    required List<int> palette,
    required int selected,
    required ValueChanged<int> onSelect,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final argb in palette)
          InkWell(
            onTap: () => onSelect(argb),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Color(argb),
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected == argb
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey.shade400,
                  width: selected == argb ? 3 : 1,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPreviewCard(
    ThemeData theme,
    ColorScheme colors,
    QrBuildResult result,
    ContrastCheck contrast,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Live QR Preview',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (!result.isValid)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.errorContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  result.error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onErrorContainer,
                  ),
                ),
              )
            else ...[
              Center(
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    color: Color(_bgColor),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: CustomPaint(
                    painter: _QrPainter(
                      qrImage: result.image!,
                      fgColor: Color(_fgColor),
                      bgColor: Color(_bgColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Contrast ratio: ${contrast.ratio.toStringAsFixed(1)}:1 · Version ${result.image!.typeNumber} (${result.image!.moduleCount}×${result.image!.moduleCount})',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (contrast.warning != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.errorContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: colors.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          contrast.warning!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => _downloadPng(result.image!),
                    icon: const Icon(Icons.image_outlined, size: 17),
                    label: const Text('Download PNG'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _downloadSvg(result.image!),
                    icon: const Icon(Icons.code, size: 17),
                    label: const Text('Download SVG'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _copyPayload(result),
                    icon: const Icon(Icons.copy, size: 17),
                    label: const Text('Copy Text'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  result.payload,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter({
    required this.qrImage,
    required this.fgColor,
    required this.bgColor,
  });

  final QrImage qrImage;
  final Color fgColor;
  final Color bgColor;

  @override
  void paint(Canvas canvas, Size size) {
    const quietZone = 4;
    final count = qrImage.moduleCount;
    final total = count + quietZone * 2;
    final cell = size.width / total;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = bgColor,
    );

    final paint = Paint()
      ..color = fgColor
      ..isAntiAlias = false;

    for (int r = 0; r < count; r++) {
      for (int c = 0; c < count; c++) {
        if (qrImage.isDark(r, c)) {
          canvas.drawRect(
            Rect.fromLTWH(
              (c + quietZone) * cell,
              (r + quietZone) * cell,
              cell + 0.35,
              cell + 0.35,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) {
    return oldDelegate.qrImage != qrImage ||
        oldDelegate.fgColor != fgColor ||
        oldDelegate.bgColor != bgColor;
  }
}
