import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/home_controller.dart';
import 'security_checker.dart';

class ImportFlow {
  static Future<void> importFromPath(BuildContext context, HomeController c, String path) async {
    try {
      if (!path.toLowerCase().endsWith('.json')) {
        Get.snackbar('importCommands'.tr, 'importInvalid'.tr, snackPosition: SnackPosition.BOTTOM);
        return;
      }
      final content = await File(path).readAsString();
      final payload = c.parseImportJson(content);
      if (payload == null) {
        Get.snackbar('importCommands'.tr, 'importInvalid'.tr, snackPosition: SnackPosition.BOTTOM);
        return;
      }

      await SecurityChecker.instance.ensureLoaded();
      final findings = SecurityChecker.instance.checkTools(payload.tools);
      if (findings.isNotEmpty) {
        final proceed = await _showSecurityWarning(context, findings);
        if (proceed != true || !context.mounted) return;
      }

      final confirmed = await Get.dialog<bool>(
        AlertDialog(
          title: Text('importPreviewTitle'.tr),
          content: SizedBox(
            width: 520,
            height: 420,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'importWarningReplace'.tr,
                  style: TextStyle(color: Get.theme.colorScheme.error),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: payload.order.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final id = payload.order[index];
                      final tool = payload.tools.firstWhere((t) => t.id == id);
                      return ListTile(
                        dense: true,
                        title: Text(tool.label),
                        subtitle: Text(tool.id),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
            FilledButton(
              onPressed: () => Get.back(result: true),
              child: Text('importConfirm'.tr),
            ),
          ],
        ),
      );

      if (confirmed != true || !context.mounted) return;

      await c.applyImport(payload);
      Get.snackbar(
        'importCommands'.tr,
        ('importSuccess'.tr).replaceFirst('%s', payload.tools.length.toString()),
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {
      if (context.mounted) {
        Get.snackbar('importCommands'.tr, 'importFailed'.tr, snackPosition: SnackPosition.BOTTOM);
      }
    }
  }

  static Future<bool?> _showSecurityWarning(BuildContext context, List<SecurityFinding> findings) {
    final theme = Theme.of(context);
    return Get.dialog<bool>(
      AlertDialog(
        title: Text('securityWarningTitle'.tr),
        content: SizedBox(
          width: 560,
          height: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'securityWarningSubtitle'.tr,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: findings.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final f = findings[index];
                    final level = f.riskLevel.name.toUpperCase();
                    final levelColor = switch (f.riskLevel) {
                      RiskLevel.critical => theme.colorScheme.error,
                      RiskLevel.high => theme.colorScheme.tertiary,
                      RiskLevel.medium => theme.colorScheme.primary,
                      _ => theme.colorScheme.onSurfaceVariant,
                    };
                    return ListTile(
                      dense: true,
                      title: Text('${f.tool.label} (${f.tool.id})'),
                      subtitle: Text(
                        '${f.platformLabel}\n$level • ${f.description}\nMatch: ${f.matchedPattern}\nCmd: ${f.command}',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: Text(level, style: TextStyle(color: levelColor, fontWeight: FontWeight.w700)),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('securityCancel'.tr),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: Text('securityProceed'.tr),
          ),
        ],
      ),
    );
  }
}

