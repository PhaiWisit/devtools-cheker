import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import '../data/models/dev_tool.dart';
import '../app/routes/app_pages.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('appTitle'.tr),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Get.toNamed(AppPages.settings),
          ),
        ],
      ),
      body: GetBuilder<HomeController>(
        builder: (c) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: 'searchHint'.tr,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: c.setSearchQuery,
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: c.isScanning ? null : () => c.scanSelected(),
                      icon: c.isScanning
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.play_arrow),
                      label: Text('scanSelected'.tr),
                    ),
                  ],
                ),
              ),
              Expanded(child: _ToolsList()),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => controller.openEditToolDialog(),
        icon: const Icon(Icons.add),
        label: Text('addCommand'.tr),
      ),
    );
  }

  static void showViewCommandDialog(DevTool tool) {
    Get.dialog(
      AlertDialog(
        title: Text('${'viewCommand'.tr}: ${tool.label}'),
        content: SizedBox(
          width: 520,
          child: SelectableText.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${'commandMac'.tr}:\n',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                    text: tool.commandMac.isEmpty ? 'notSet'.tr : tool.commandMac),
                const TextSpan(text: '\n\n'),
                TextSpan(
                  text: '${'commandWin'.tr}:\n',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                    text: tool.commandWindows.isEmpty ? 'notSet'.tr : tool.commandWindows),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('close'.tr),
          ),
          FilledButton(
            onPressed: () {
              Get.back();
              Get.find<HomeController>().openEditToolDialog(tool);
            },
            child: Text('edit'.tr),
          ),
        ],
      ),
    );
  }
}

class _ToolsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GetBuilder<HomeController>(
      builder: (c) {
        final tools = c.visibleTools;
        if (tools.isEmpty) {
          return Center(child: Text('noResults'.tr));
        }
        return ListView.separated(
          itemCount: tools.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final tool = tools[index];
            final status = c.statuses[tool.id];
            final statusText = _statusText(status);
            final sizeText = status?.sizeHumanReadable;
            return ListTile(
              leading: Checkbox(
                value: c.isSelected(tool.id),
                onChanged: (_) => c.toggleSelected(tool.id),
              ),
              title: Text(tool.label),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (statusText != null) Text(statusText),
                  if (sizeText != null) Text(('sizeApprox'.tr).replaceFirst('%s', sizeText)),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.info_outline),
                    tooltip: 'viewCommand'.tr,
                    onPressed: () => HomeScreen.showViewCommandDialog(tool),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'editCommand'.tr,
                    onPressed: () => c.openEditToolDialog(tool),
                  ),
                  if (tool.type == DevToolType.custom)
                    IconButton(
                      icon: const Icon(Icons.delete),
                      tooltip: 'deleteItem'.tr,
                      onPressed: () => c.deleteCustomTool(tool.id),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String? _statusText(DevToolStatus? status) {
    if (status == null) return 'statusNotScanned'.tr;
    if (status.installed == true) {
      if (status.version != null && status.version!.isNotEmpty) {
        return ('statusInstalledVersion'.tr).replaceFirst('%s', status.version!);
      }
      return 'statusInstalled'.tr;
    }
    if (status.installed == false) return 'statusNotFound'.tr;
    return status.output;
  }
}
