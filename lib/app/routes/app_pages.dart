import 'package:get/get.dart';

import '../../screens/home_screen.dart';
import '../../screens/blacklist_manager_screen.dart';
import '../../screens/profile_checker_screen.dart';
import '../../screens/settings_screen.dart';

abstract class AppPages {
  static const home = '/';
  static const settings = '/settings';
  static const profileChecker = '/profile-checker';
  static const blacklistManager = '/blacklist-manager';

  static final routes = [
    GetPage(name: home, page: () => const HomeScreen()),
    GetPage(name: settings, page: () => const SettingsScreen()),
    GetPage(name: profileChecker, page: () => const ProfileCheckerScreen()),
    GetPage(name: blacklistManager, page: () => const BlacklistManagerScreen()),
  ];
}
