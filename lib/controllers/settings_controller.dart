import 'dart:ui';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

const _keyLocale = 'app_locale';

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
}
