import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/utils/theme_bridge.dart';
import 'features/json_formatter/presentation/json_formatter_page.dart';

void main() {
  runApp(const JsonFormatterApp());
}

class JsonFormatterApp extends StatefulWidget {
  const JsonFormatterApp({super.key});

  @override
  State<JsonFormatterApp> createState() => _JsonFormatterAppState();
}

class _JsonFormatterAppState extends State<JsonFormatterApp> {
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
      title: 'JSON Formatter — TOOLVERSE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: JsonFormatterPage(
        themeMode: _themeMode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}
