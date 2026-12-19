import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/utils/theme_bridge.dart';
import 'features/qr/presentation/qr_generator_page.dart';

void main() {
  runApp(const QrGeneratorApp());
}

class QrGeneratorApp extends StatefulWidget {
  const QrGeneratorApp({super.key});

  @override
  State<QrGeneratorApp> createState() => _QrGeneratorAppState();
}

class _QrGeneratorAppState extends State<QrGeneratorApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    final initial = readInitialThemeMode();
    if (initial != null) _themeMode = initial;
    listenToExternalTheme((mode) {
      if (mounted && mode != _themeMode) setState(() => _themeMode = mode);
    });
  }

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR Code Generator — TOOLVERSE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: QrGeneratorPage(themeMode: _themeMode, onToggleTheme: _toggleTheme),
    );
  }
}
