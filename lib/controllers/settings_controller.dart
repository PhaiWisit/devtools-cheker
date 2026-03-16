import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

const _keyLocale = 'app_locale';
const _keyThemeMode = 'app_theme_mode';

class SettingsController extends GetxController {
  static final _storage = GetStorage();

  Locale get locale {
    final code = _storage.read<String>(_keyLocale);
    if (code == 'th') return const Locale('th');
    return const Locale('en');
  }

  void setLocale(Locale value) {
    _storage.write(_keyLocale, value.languageCode);
    Get.updateLocale(value);
  }

  bool get isThai => locale.languageCode == 'th';
  bool get isEnglish => locale.languageCode == 'en';

  final themeMode = _loadThemeMode().obs;

  static ThemeMode _loadThemeMode() {
    final v = _storage.read<String>(_keyThemeMode);
    if (v == 'dark') return ThemeMode.dark;
    if (v == 'light') return ThemeMode.light;
    return ThemeMode.system;
  }

  void setThemeMode(ThemeMode value) {
    _storage.write(_keyThemeMode, value == ThemeMode.dark ? 'dark' : value == ThemeMode.light ? 'light' : 'system');
    themeMode.value = value;
    Get.changeThemeMode(value);
    update();
  }

  bool get isLight => themeMode.value == ThemeMode.light;
  bool get isDark => themeMode.value == ThemeMode.dark;
  bool get isSystemTheme => themeMode.value == ThemeMode.system;
}
