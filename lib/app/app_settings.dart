import 'package:flutter/material.dart';

import '../core/key_value_store.dart';

/// Theme override and "hide balance", remembered between launches.
class AppSettings extends ChangeNotifier {
  AppSettings(this._store)
    : _themeMode = _readTheme(_store),
      _hideBalance = _store.getBool(StoreKeys.hideBalance) ?? false;

  final KeyValueStore _store;
  ThemeMode _themeMode;
  bool _hideBalance;

  /// [ThemeMode.system] follows the phone; light/dark override it.
  ThemeMode get themeMode => _themeMode;
  bool get hideBalance => _hideBalance;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _store.setString(StoreKeys.themeMode, mode.name);
  }

  Future<void> setHideBalance(bool hide) async {
    if (hide == _hideBalance) return;
    _hideBalance = hide;
    notifyListeners();
    await _store.setBool(StoreKeys.hideBalance, hide);
  }

  static ThemeMode _readTheme(KeyValueStore s) {
    final v = s.getString(StoreKeys.themeMode);
    return ThemeMode.values.firstWhere((m) => m.name == v, orElse: () => ThemeMode.system);
  }
}
