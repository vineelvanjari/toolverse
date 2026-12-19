import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/utils/theme_bridge.dart';
import 'features/percentage/presentation/percentage_page.dart';

void main() {
  runApp(const PercentageCalculatorApp());
}

class PercentageCalculatorApp extends StatefulWidget {
  const PercentageCalculatorApp({super.key});

  @override
  State<PercentageCalculatorApp> createState() =>
      _PercentageCalculatorAppState();
}

class _PercentageCalculatorAppState extends State<PercentageCalculatorApp> {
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
      if (_themeMode == ThemeMode.dark) {
        _themeMode = ThemeMode.light;
      } else {
        _themeMode = ThemeMode.dark;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Percentage Calculator — TOOLVERSE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: PercentagePage(themeMode: _themeMode, onToggleTheme: _toggleTheme),
    );
  }
}
