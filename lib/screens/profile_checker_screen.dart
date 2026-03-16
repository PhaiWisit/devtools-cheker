import 'dart:io';

import 'package:flutter/material.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import '../core/util/import_flow.dart';
import '../data/models/dev_tool.dart';
import 'home_screen.dart';

const _kDesktopMaxWidth = 1000.0;

class ProfileCheckerScreen extends GetView<HomeController> {
  const ProfileCheckerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('profileCheckerTitle'.tr),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
        actions: [
          GetBuilder<HomeController>(
            builder: (c) {
              if (!c.hasTools) {
                return IconButton(
                  icon: const Icon(Icons.upload_file_rounded),
                  tooltip: 'importCommands'.tr,
                  onPressed: () => _importFromPicker(context, c),
                );
              }
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.upload_file_rounded),
                    tooltip: 'importCommands'.tr,
                    onPressed: () => _importFromPicker(context, c),
                  ),
                  IconButton(
                    icon: const Icon(Icons.download_rounded),
                    tooltip: 'exportCommands'.tr,
                    onPressed: () => _exportToJson(context, c),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kDesktopMaxWidth),
          child: GetBuilder<HomeController>(
            builder: (c) {
              return _ImportDropTarget(
                onFilePath: (path) => _importFromPath(context, c, path),
                child: !c.hasTools
                    ? _EmptyState(
                        onAddCommands: () => _showAddCommandDialog(context, c),
                        onImport: () => _importFromPicker(context, c),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ProfileToolbar(controller: c),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Card(
                              margin: const EdgeInsets.symmetric(horizontal: 16),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: _ProfileToolsList(controller: c),
                              ),
                            ),
                          ),
                        ],
                      ),
              );
            },
          ),
        ),
      ),
      floatingActionButton: GetBuilder<HomeController>(
        builder: (c) {
          if (!c.hasTools) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () => _showAddCommandDialog(context, c),
            icon: const Icon(Icons.add),
            label: Text('addCommands'.tr),
          );
        },
      ),
    );
  }

  static Future<void> _exportToJson(BuildContext context, HomeController c) async {
    final nameController = TextEditingController(text: c.defaultExportFilename);
    final formKey = GlobalKey<FormState>();

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('exportDialogTitle'.tr),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: TextFormField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'exportFileName'.tr,
                hintText: 'exportFileNameHint'.tr,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'exportFileNameRequired'.tr;
                return null;
              },
              onFieldSubmitted: (_) {
                if (formKey.currentState?.validate() ?? false) {
                  Get.back(result: true);
                }
              },
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Get.back(result: true);
              }
            },
            child: Text('save'.tr),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final filename = nameController.text.trim();
    final path = await c.exportToolsToJsonFile(filename);
    if (context.mounted) {
      if (path != null) {
        final dirPath = path.substring(0, path.lastIndexOf(Platform.pathSeparator));
        Get.snackbar(
          'exportCommands'.tr,
          ('exportSuccess'.tr).replaceFirst('%s', path),
          snackPosition: SnackPosition.BOTTOM,
          mainButton: TextButton(
            onPressed: () => c.openFolderPath(dirPath),
            child: Text('openFolder'.tr),
          ),
        );
      } else {
        Get.snackbar('exportCommands'.tr, 'exportFailed'.tr, snackPosition: SnackPosition.BOTTOM);
      }
    }
  }

  static Future<void> _importFromPicker(BuildContext context, HomeController c) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      allowMultiple: false,
      withData: false,
    );
    final path = result?.files.single.path;
    if (path == null || path.trim().isEmpty || !context.mounted) return;
    await _importFromPath(context, c, path);
  }

  static Future<void> _importFromPath(BuildContext context, HomeController c, String path) async {
    await ImportFlow.importFromPath(context, c, path);
  }

  static void _showAddCommandDialog(BuildContext context, HomeController c) {
    Get.dialog(
      AlertDialog(
        title: Text('addCommands'.tr),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: () {
                  Get.back();
                  _showAddFromDefaultsDialog(c);
                },
                icon: const Icon(Icons.list),
                label: Text('addFromDefaults'.tr),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Get.back();
                  c.openEditToolDialog();
                },
                icon: const Icon(Icons.edit_note),
                label: Text('addCustomCommand'.tr),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('cancel'.tr),
          ),
        ],
      ),
    );
  }

  static void _showAddFromDefaultsDialog(HomeController c) {
    Get.dialog(
      AlertDialog(
        title: Text('addFromDefaults'.tr),
        content: SizedBox(
          width: 480,
          height: 400,
          child: GetBuilder<HomeController>(
            builder: (c) {
              final defaults = c.defaultBuiltinTools;
              final existingIds = c.allTools.map((t) => t.id).toSet();
              final available = defaults.where((t) => !existingIds.contains(t.id)).toList();
              if (available.isEmpty) {
                return Center(
                  child: Text('All default tools are already added.', style: TextStyle(color: Get.theme.colorScheme.onSurfaceVariant)),
                );
              }
              final groups = <String, List<DevTool>>{};
              for (final t in available) {
                final key = (t.category?.trim().isNotEmpty ?? false) ? t.category!.trim() : 'Other';
                (groups[key] ??= []).add(t);
              }
              final categories = groups.keys.toList()..sort();

              return ListView.builder(
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  final tools = groups[cat]!;
                  return ExpansionTile(
                    title: Text(cat),
                    children: [
                      for (final tool in tools)
                        ListTile(
                          dense: true,
                          title: Text(tool.label),
                          subtitle: Text(tool.id),
                          trailing: FilledButton(
                            onPressed: () async => c.addDefaultTool(tool),
                            child: Text('addCommand'.tr),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('close'.tr),
          ),
          GetBuilder<HomeController>(
            builder: (c) {
              final defaults = c.defaultBuiltinTools;
              final existingIds = c.allTools.map((t) => t.id).toSet();
              final available = defaults.where((t) => !existingIds.contains(t.id)).toList();
              return FilledButton(
                onPressed: available.isEmpty
                    ? null
                    : () async {
                        await c.addDefaultTools(available);
                        Get.back();
                      },
                child: Text('addCommands'.tr),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAddCommands, required this.onImport});

  final VoidCallback onAddCommands;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.list_alt, size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 16),
          Text(
            'profileCheckerEmptyMessage'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAddCommands,
            icon: const Icon(Icons.add),
            label: Text('addCommands'.tr),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onImport,
            icon: const Icon(Icons.upload_file_rounded),
            label: Text('importBrowse'.tr),
          ),
          const SizedBox(height: 12),
          Text(
            'importDropHint'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _ProfileToolbar extends StatelessWidget {
  const _ProfileToolbar({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search, size: 20),
          hintText: 'searchHint'.tr,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          isDense: true,
        ),
        onChanged: controller.setSearchQuery,
      ),
    );
  }
}

class _ProfileToolsList extends StatelessWidget {
  const _ProfileToolsList({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final tools = controller.visibleTools;
    if (tools.isEmpty) {
      return Center(child: Text('noResults'.tr));
    }
    return ReorderableListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: tools.length,
      onReorder: (oldIndex, newIndex) => controller.reorderTools(tools, oldIndex, newIndex),
      itemBuilder: (context, index) {
        final tool = tools[index];
        final status = controller.statuses[tool.id];
        final statusText = _statusText(status);
        final sizeText = status?.sizeHumanReadable;
        return ListTile(
          key: ValueKey(tool.id),
          dense: true,
          visualDensity: VisualDensity.compact,
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Icon(Icons.drag_handle, size: 20, color: Colors.grey),
              ),
              Checkbox(
                value: controller.isSelected(tool.id),
                onChanged: (_) => controller.toggleSelected(tool.id),
              ),
            ],
          ),
          title: Text(tool.label),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (statusText != null) Text(statusText, style: const TextStyle(fontSize: 12)),
              if (sizeText != null)
                Text(('sizeApprox'.tr).replaceFirst('%s', sizeText), style: const TextStyle(fontSize: 12)),
            ],
          ),
          trailing: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 22),
            tooltip: 'More',
            onSelected: (value) => _onToolMenuSelected(context, value, tool, status, controller),
            itemBuilder: (context) {
              final hasPath = _hasFolderPath(tool);
              final isCustom = tool.type == DevToolType.custom;
              return [
                if (hasPath)
                  PopupMenuItem<String>(
                    value: 'open_folder',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.folder_open, size: 20),
                        const SizedBox(width: 12),
                        Text('openFolder'.tr),
                      ],
                    ),
                  ),
                PopupMenuItem<String>(
                  value: 'log',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.terminal, size: 20),
                      const SizedBox(width: 12),
                      Text('viewLog'.tr),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'view_command',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.info_outline, size: 20),
                      const SizedBox(width: 12),
                      Text('viewCommand'.tr),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'edit',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.edit, size: 20),
                      const SizedBox(width: 12),
                      Text('editCommand'.tr),
                    ],
                  ),
                ),
                if (isCustom)
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.delete_outline, size: 20),
                        const SizedBox(width: 12),
                        Text('deleteItem'.tr),
                      ],
                    ),
                  ),
              ];
            },
          ),
        );
      },
    );
  }

  bool _hasFolderPath(DevTool tool) {
    final path = Platform.isWindows ? tool.sizePathWindows : tool.sizePathMac;
    return path != null && path.trim().isNotEmpty;
  }

  void _onToolMenuSelected(
    BuildContext context,
    String value,
    DevTool tool,
    DevToolStatus? status,
    HomeController c,
  ) {
    switch (value) {
      case 'open_folder':
        c.openToolFolder(tool);
        break;
      case 'log':
        HomeScreen.showLogDialog(
          tool,
          status,
          command: Platform.isWindows ? tool.commandWindows : tool.commandMac,
        );
        break;
      case 'view_command':
        HomeScreen.showViewCommandDialog(tool);
        break;
      case 'edit':
        c.openEditToolDialog(tool);
        break;
      case 'delete':
        c.deleteCustomTool(tool.id);
        break;
    }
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

class _ImportDropTarget extends StatefulWidget {
  const _ImportDropTarget({required this.child, required this.onFilePath});

  final Widget child;
  final Future<void> Function(String path) onFilePath;

  @override
  State<_ImportDropTarget> createState() => _ImportDropTargetState();
}

class _ImportDropTargetState extends State<_ImportDropTarget> {
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DropTarget(
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: (detail) async {
        setState(() => _isDragging = false);
        if (detail.files.isEmpty) return;
        await widget.onFilePath(detail.files.first.path);
      },
      child: Stack(
        children: [
          widget.child,
          if (_isDragging)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _isDragging ? 1 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: Container(
                    color: Colors.black.withOpacity(0.35),
                    alignment: Alignment.center,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.upload_file_rounded, color: theme.colorScheme.primary),
                          const SizedBox(width: 12),
                          Text(
                            'importDropOverlay'.tr,
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
