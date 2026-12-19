import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/utils/theme_bridge.dart';
import 'features/word_counter/presentation/word_counter_page.dart';

void main() {
  runApp(const WordCounterApp());
}

class WordCounterApp extends StatefulWidget {
  const WordCounterApp({super.key});

  @override
  State<WordCounterApp> createState() => _WordCounterAppState();
}

class _WordCounterAppState extends State<WordCounterApp> {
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
      title: 'Word Counter — TOOLVERSE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: WordCounterPage(themeMode: _themeMode, onToggleTheme: _toggleTheme),
    );
  }
}
