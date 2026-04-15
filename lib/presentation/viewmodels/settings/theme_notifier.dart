// lib/presentation/viewmodels/settings/theme_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Persists the user's preferred ThemeMode using SharedPreferences
// (works on Android, iOS, and Web — unlike flutter_secure_storage).
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'theme_notifier.g.dart';

/// Manages the user's [ThemeMode] preference with local persistence.
@riverpod
class ThemeNotifier extends _$ThemeNotifier {
  static const String _key = 'theme_mode';

  @override
  ThemeMode build() {
    // Load the persisted preference asynchronously after first frame.
    _loadFromStorage();
    return ThemeMode.system; // Default until storage is read.
  }

  Future<void> _loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null) {
      state = _fromString(saved);
    }
  }

  /// Switches to [mode] and persists the choice.
  Future<void> setTheme(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _toString(mode));
  }

  /// Toggles between light and dark (ignores system).
  Future<void> toggle() async {
    final next = state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    await setTheme(next);
  }

  String _toString(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };

  ThemeMode _fromString(String value) => switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}
