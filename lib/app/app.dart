import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'bindings/home_binding.dart';
import 'bindings/settings_binding.dart';
import 'routes/app_pages.dart';
import '../controllers/settings_controller.dart';
import '../l10n/app_translations.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final settings = Get.isRegistered<SettingsController>()
          ? Get.find<SettingsController>()
          : null;
      final locale = settings?.locale ?? const Locale('en');
      final themeMode = settings?.themeMode.value ?? ThemeMode.system;

      return GetMaterialApp(
        title: 'Dev Tools Checker',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey, brightness: Brightness.light),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey, brightness: Brightness.dark),
          useMaterial3: true,
        ),
        themeMode: themeMode,
        translations: AppTranslations(),
        locale: locale,
        fallbackLocale: const Locale('en'),
        initialRoute: AppPages.home,
        getPages: AppPages.routes,
        initialBinding: InitialBinding(),
      );
    });
  }
}

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    SettingsBinding().dependencies();
    HomeBinding().dependencies();
  }
}
