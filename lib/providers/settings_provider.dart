import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Theme preset ───────────────────────────────────────────────────────────────

class AppThemePreset {
  final String name;
  final Color color;
  const AppThemePreset({required this.name, required this.color});
}

// ── Provider ───────────────────────────────────────────────────────────────────

class SettingsProvider extends ChangeNotifier {
  static const _kLowStockAlerts = 'settings_low_stock_alerts';
  static const _kExpiryAlerts = 'settings_expiry_alerts';
  static const _kThemeIndex = 'settings_theme_index';
  static const _kDarkMode = 'settings_dark_mode';

  static const List<AppThemePreset> themePresets = [
    AppThemePreset(name: 'Ocean Blue', color: Color(0xFF119FFA)),
    AppThemePreset(name: 'Emerald', color: Color(0xFF10B981)),
    AppThemePreset(name: 'Violet', color: Color(0xFF7C3AED)),
    AppThemePreset(name: 'Rose', color: Color(0xFFE11D48)),
    AppThemePreset(name: 'Amber', color: Color(0xFFF59E0B)),
    AppThemePreset(name: 'Teal', color: Color(0xFF0D9488)),
  ];

  bool _lowStockAlerts = true;
  bool _expiryAlerts = true;
  int _themeIndex = 0;
  bool _isDarkMode = false;
  bool _loaded = false;

  bool get lowStockAlerts => _lowStockAlerts;
  bool get expiryAlerts => _expiryAlerts;
  int get themeIndex => _themeIndex;
  bool get isDarkMode => _isDarkMode;
  bool get loaded => _loaded;

  Color get themeColor => themePresets[_themeIndex].color;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  SettingsProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _lowStockAlerts = prefs.getBool(_kLowStockAlerts) ?? true;
    _expiryAlerts = prefs.getBool(_kExpiryAlerts) ?? true;
    _themeIndex = prefs.getInt(_kThemeIndex) ?? 0;
    _isDarkMode = prefs.getBool(_kDarkMode) ?? false;
    _loaded = true;
    notifyListeners();
  }

  Future<void> setLowStockAlerts(bool value) async {
    _lowStockAlerts = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLowStockAlerts, value);
  }

  Future<void> setExpiryAlerts(bool value) async {
    _expiryAlerts = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kExpiryAlerts, value);
  }

  Future<void> setThemeIndex(int index) async {
    if (index < 0 || index >= themePresets.length) return;
    _themeIndex = index;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kThemeIndex, index);
  }

  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkMode, value);
  }

  // ── Theme builders ──────────────────────────────────────────────────────────

  ThemeData get lightTheme => _buildTheme(Brightness.light);
  ThemeData get darkTheme => _buildTheme(Brightness.dark);

  ThemeData _buildTheme(Brightness brightness) {
    final color = themeColor;
    final isDark = brightness == Brightness.dark;
    final swatch = _toMaterialColor(color);

    return ThemeData(
      useMaterial3: false,
      brightness: brightness,
      primaryColor: color,
      primarySwatch: swatch,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: isDark
          ? const Color.fromARGB(255, 24, 24, 24)
          : const Color(0xFFF7FBFE),
      cardColor: isDark ? const Color(0xFF1E1E2E) : Colors.white,
      dividerColor: isDark ? Colors.white12 : Colors.black12,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? const Color(0xFF1E1E2E) : color,
        foregroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      bottomAppBarTheme: BottomAppBarThemeData(
        color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: color,
        foregroundColor: Colors.white,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? color : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? color.withValues(alpha: 0.4)
              : null,
        ),
      ),
      textTheme: ThemeData(
        brightness: brightness,
        fontFamily: 'Poppins',
      ).textTheme,
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  static MaterialColor _toMaterialColor(Color color) {
    return MaterialColor(color.value, {
      50: _tint(color, 0.9),
      100: _tint(color, 0.8),
      200: _tint(color, 0.6),
      300: _tint(color, 0.4),
      400: _tint(color, 0.2),
      500: color,
      600: _shade(color, 0.1),
      700: _shade(color, 0.2),
      800: _shade(color, 0.3),
      900: _shade(color, 0.4),
    });
  }

  static Color _tint(Color c, double factor) => Color.fromRGBO(
    (c.red + ((255 - c.red) * factor)).round(),
    (c.green + ((255 - c.green) * factor)).round(),
    (c.blue + ((255 - c.blue) * factor)).round(),
    1,
  );

  static Color _shade(Color c, double factor) => Color.fromRGBO(
    (c.red * (1 - factor)).round(),
    (c.green * (1 - factor)).round(),
    (c.blue * (1 - factor)).round(),
    1,
  );
}
