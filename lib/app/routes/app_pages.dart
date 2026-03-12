import 'package:get/get.dart';

import '../../screens/home_screen.dart';
import '../../screens/settings_screen.dart';

abstract class AppPages {
  static const home = '/';
  static const settings = '/settings';

  static final routes = [
    GetPage(name: home, page: () => const HomeScreen()),
    GetPage(name: settings, page: () => const SettingsScreen()),
  ];
}
