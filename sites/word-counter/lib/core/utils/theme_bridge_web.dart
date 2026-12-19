import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:material_ui/material_ui.dart';

@JS('localStorage.getItem')
external JSString? _localStorageGet(JSString key);

@JS('localStorage.setItem')
external void _localStorageSet(JSString key, JSString value);

@JS('window.addEventListener')
external void _addEventListener(JSString type, JSFunction listener);

const _storageKey = 'toolverse_theme';

ThemeMode? readInitialThemeMode() {
  final queryTheme = Uri.base.queryParameters['theme'];
  if (queryTheme == 'dark') return ThemeMode.dark;
  if (queryTheme == 'light') return ThemeMode.light;
  try {
    final stored = _localStorageGet(_storageKey.toJS)?.toDart;
    if (stored == 'dark') return ThemeMode.dark;
    if (stored == 'light') return ThemeMode.light;
  } catch (_) {}
  return null;
}

void listenToExternalTheme(void Function(ThemeMode mode) onTheme) {
  try {
    final callback = ((JSObject event) {
      final data = event['data'];
      if (data != null && data.typeofEquals('object')) {
        final obj = data as JSObject;
        final type = obj['type'];
        final theme = obj['theme'];
        if (type != null &&
            type.typeofEquals('string') &&
            (type as JSString).toDart == 'toolverse-theme' &&
            theme != null &&
            theme.typeofEquals('string')) {
          final value = (theme as JSString).toDart;
          if (value == 'dark') {
            onTheme(ThemeMode.dark);
          } else if (value == 'light') {
            onTheme(ThemeMode.light);
          }
        }
      }
    }).toJS;
    _addEventListener('message'.toJS, callback);
  } catch (_) {}
}

void persistThemeMode(ThemeMode mode) {
  try {
    if (mode == ThemeMode.dark) {
      _localStorageSet(_storageKey.toJS, 'dark'.toJS);
    } else if (mode == ThemeMode.light) {
      _localStorageSet(_storageKey.toJS, 'light'.toJS);
    }
  } catch (_) {}
}
