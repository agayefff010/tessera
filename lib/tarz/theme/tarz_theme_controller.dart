import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// İşıqlı / qaranlıq mövzu idarəedicisi — lokal saxlanma ilə.
class TarzThemeController extends ChangeNotifier {
  TarzThemeController._();

  static final TarzThemeController instance = TarzThemeController._();

  static const _storageKey = 'tarz_theme_mode';

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  ThemeMode _themeMode = ThemeMode.light;
  bool _loaded = false;
  Future<void>? _loadFuture;
  String? _memoryMode;

  ThemeMode get themeMode => _themeMode;

  bool get isDark => _themeMode == ThemeMode.dark;

  Future<void> ensureLoaded() {
    if (_loaded) return Future<void>.value();
    return _loadFuture ??= _load();
  }

  Future<void> _load() async {
    String? raw;
    try {
      raw = await _storage.read(key: _storageKey);
    } catch (_) {}
    raw ??= _memoryMode;

    final next = raw == 'dark' ? ThemeMode.dark : ThemeMode.light;
    final changed = next != _themeMode;
    _themeMode = next;
    _loaded = true;
    _applySystemUi();
    if (changed) notifyListeners();
  }

  Future<void> toggle() => setDark(!isDark);

  Future<void> setDark(bool dark) async {
    final next = dark ? ThemeMode.dark : ThemeMode.light;
    _loaded = true;
    if (_themeMode != next) {
      _themeMode = next;
      _applySystemUi();
      notifyListeners();
    } else {
      _applySystemUi();
    }

    final encoded = dark ? 'dark' : 'light';
    try {
      await _storage.write(key: _storageKey, value: encoded);
      _memoryMode = null;
    } catch (_) {
      if (kDebugMode) {
        _memoryMode = encoded;
      }
    }
  }

  void _applySystemUi() {
    final dark = _themeMode == ThemeMode.dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor:
            dark ? const Color(0xFF141416) : const Color(0xFFFFFFFF),
        systemNavigationBarIconBrightness:
            dark ? Brightness.light : Brightness.dark,
      ),
    );
  }

  @visibleForTesting
  void resetForTest({bool clearMemory = false}) {
    _themeMode = ThemeMode.light;
    _loaded = false;
    _loadFuture = null;
    if (clearMemory) _memoryMode = null;
  }
}
