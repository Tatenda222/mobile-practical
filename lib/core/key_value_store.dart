import 'package:shared_preferences/shared_preferences.dart';

/// Small persistence port for non-sensitive preferences (theme, hidden
/// balance, demo status). Screens and controllers depend on this, not on
/// shared_preferences, so tests use [MemoryKeyValueStore] and the package
/// could be swapped in one file.
abstract interface class KeyValueStore {
  String? getString(String key);
  Future<void> setString(String key, String value);
  bool? getBool(String key);
  Future<void> setBool(String key, bool value);
  Future<void> remove(String key);
}

class PrefsKeyValueStore implements KeyValueStore {
  PrefsKeyValueStore(this._prefs);

  /// Loads all values once at startup so reads are synchronous and the
  /// first frame already has the right theme (no flash of light mode).
  static Future<PrefsKeyValueStore> create() async => PrefsKeyValueStore(
    await SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions()),
  );

  final SharedPreferencesWithCache _prefs;

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) => _prefs.setString(key, value);

  @override
  bool? getBool(String key) => _prefs.getBool(key);

  @override
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

class MemoryKeyValueStore implements KeyValueStore {
  MemoryKeyValueStore([Map<String, Object>? initial]) : _m = {...?initial};

  final Map<String, Object> _m;

  @override
  String? getString(String key) => _m[key] as String?;

  @override
  Future<void> setString(String key, String value) async => _m[key] = value;

  @override
  bool? getBool(String key) => _m[key] as bool?;

  @override
  Future<void> setBool(String key, bool value) async => _m[key] = value;

  @override
  Future<void> remove(String key) async => _m.remove(key);
}

/// Every key in one place.
abstract final class StoreKeys {
  static const themeMode = 'theme_mode';
  static const hideBalance = 'hide_balance';
  static const walletProvider = 'wallet_provider';
  static const identityStatus = 'identity_status';
  static const identitySubmittedAt = 'identity_submitted_at';
  static const cardFrozen = 'card_frozen';
}
