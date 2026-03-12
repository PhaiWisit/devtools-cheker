import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/settings_controller.dart';

class SettingsScreen extends GetView<SettingsController> {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('settings'.tr),
      ),
      body: ListView(
        children: [
          ListTile(
            title: Text('language'.tr),
            subtitle: Text(controller.isThai ? 'languageThai'.tr : 'languageEnglish'.tr),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _showLanguageSheet(),
          ),
        ],
      ),
    );
  }

  void _showLanguageSheet() {
    Get.bottomSheet(
      SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('languageThai'.tr),
              leading: Icon(Icons.check, color: controller.isThai ? Theme.of(Get.context!).colorScheme.primary : null),
              onTap: () {
                controller.setLocale(const Locale('th'));
                Get.back();
              },
            ),
            ListTile(
              title: Text('languageEnglish'.tr),
              leading: Icon(Icons.check, color: controller.isEnglish ? Theme.of(Get.context!).colorScheme.primary : null),
              onTap: () {
                controller.setLocale(const Locale('en'));
                Get.back();
              },
            ),
          ],
        ),
      ),
    );
  }
}
