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
    return GetMaterialApp(
      title: 'Dev Tools Checker',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      translations: AppTranslations(),
      locale: _locale,
      fallbackLocale: const Locale('en'),
      initialRoute: AppPages.home,
      getPages: AppPages.routes,
      initialBinding: InitialBinding(),
    );
  }

  Locale get _locale =>
      Get.isRegistered<SettingsController>()
          ? Get.find<SettingsController>().locale
          : const Locale('en');
}

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    SettingsBinding().dependencies();
    HomeBinding().dependencies();
  }
}
