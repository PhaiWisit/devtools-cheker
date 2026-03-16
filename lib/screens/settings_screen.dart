import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/routes/app_pages.dart';
import '../controllers/home_controller.dart';
import '../controllers/settings_controller.dart';

class SettingsScreen extends GetView<SettingsController> {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('settings'.tr),
      ),
      body: GetBuilder<SettingsController>(
        builder: (_) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              ListTile(
                leading: const Icon(Icons.list_alt),
                title: Text('profileCheckerTitle'.tr),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Get.toNamed(AppPages.profileChecker),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.security_rounded),
                title: Text('blacklistTitle'.tr),
                subtitle: Text('blacklistSubtitle'.tr),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Get.toNamed(AppPages.blacklistManager),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded),
                title: Text('resetCommandsTitle'.tr),
                subtitle: Text('resetCommandsSubtitle'.tr),
                onTap: () => _confirmResetCommands(),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text('language'.tr),
                subtitle: Text(controller.isThai ? 'languageThai'.tr : 'languageEnglish'.tr),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showLanguageSheet(theme),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(controller.isDark ? Icons.dark_mode : Icons.light_mode, size: 24),
                title: Text('theme'.tr),
                subtitle: Text(_themeModeSubtitle()),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showThemeSheet(theme),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  String _themeModeSubtitle() {
    if (controller.isLight) return 'themeLight'.tr;
    if (controller.isDark) return 'themeDark'.tr;
    return 'themeSystem'.tr;
  }

  void _showLanguageSheet(ThemeData theme) {
    Get.bottomSheet(
      SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('languageThai'.tr),
              leading: Icon(Icons.check, color: controller.isThai ? theme.colorScheme.primary : null),
              onTap: () {
                controller.setLocale(const Locale('th'));
                Get.back();
              },
            ),
            ListTile(
              title: Text('languageEnglish'.tr),
              leading: Icon(Icons.check, color: controller.isEnglish ? theme.colorScheme.primary : null),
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

  void _showThemeSheet(ThemeData theme) {
    Get.bottomSheet(
      SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.light_mode),
              title: Text('themeLight'.tr),
              trailing: Icon(Icons.check, color: controller.isLight ? theme.colorScheme.primary : null),
              onTap: () {
                controller.setThemeMode(ThemeMode.light);
                Get.back();
              },
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode),
              title: Text('themeDark'.tr),
              trailing: Icon(Icons.check, color: controller.isDark ? theme.colorScheme.primary : null),
              onTap: () {
                controller.setThemeMode(ThemeMode.dark);
                Get.back();
              },
            ),
            ListTile(
              leading: const Icon(Icons.brightness_auto),
              title: Text('themeSystem'.tr),
              trailing: Icon(Icons.check, color: controller.isSystemTheme ? theme.colorScheme.primary : null),
              onTap: () {
                controller.setThemeMode(ThemeMode.system);
                Get.back();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmResetCommands() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('resetCommandsConfirmTitle'.tr),
        content: Text('resetCommandsConfirmBody'.tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: Text('resetCommands'.tr),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await Get.find<HomeController>().resetAllCommands();
    // After reset, go back to Home (empty state).
    Get.offAllNamed(AppPages.home);
  }
}
