import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/utils/theme_bridge.dart';
import 'features/age/presentation/age_page.dart';

void main() {
  runApp(const AgeCalculatorApp());
}

class AgeCalculatorApp extends StatefulWidget {
  const AgeCalculatorApp({super.key});

  @override
  State<AgeCalculatorApp> createState() => _AgeCalculatorAppState();
}

class _AgeCalculatorAppState extends State<AgeCalculatorApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    final initial = readInitialThemeMode();
    if (initial != null) {
      _themeMode = initial;
    }
    listenToExternalTheme((mode) {
      if (mounted && mode != _themeMode) {
        setState(() => _themeMode = mode);
      }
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
      title: 'Age Calculator — TOOLVERSE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: AgePage(themeMode: _themeMode, onToggleTheme: _toggleTheme),
    );
  }
}
