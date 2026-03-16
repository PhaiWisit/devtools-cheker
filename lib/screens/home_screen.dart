import 'dart:io';

import 'package:flutter/material.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import '../core/util/import_flow.dart';
import '../data/models/dev_tool.dart';
import '../app/routes/app_pages.dart';

/// Max content width for desktop-style layout.
const _kDesktopMaxWidth = 1000.0;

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
            tooltip: 'settings'.tr,
            onPressed: () => Get.toNamed(AppPages.settings),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kDesktopMaxWidth),
          child: _HomeImportDropTarget(
            child: GetBuilder<HomeController>(
              builder: (c) {
                if (!c.hasTools) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.settings_suggest, size: 64, color: Theme.of(context).colorScheme.outline),
                        const SizedBox(height: 16),
                        Text(
                          'homeEmptyMessage'.tr,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: () => Get.toNamed(AppPages.profileChecker),
                          icon: const Icon(Icons.list_alt),
                          label: Text('homeGoToProfileChecker'.tr),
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
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Toolbar(controller: c),
                    const SizedBox(height: 16),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Card(
                          elevation: 0,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: Theme.of(context).colorScheme.outlineVariant.withOpacity(0.5),
                            ),
                          ),
                          child: _ToolsList(),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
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
        ],
      ),
    );
  }

  static void showLogDialog(DevTool tool, DevToolStatus? status, {required String command}) {
    final output = status?.output?.trim();
    final hasOutput = output != null && output.isNotEmpty;
    final resultText = (output != null && output.isNotEmpty) ? output : 'logNotScanned'.tr;
    final theme = Theme.of(Get.context!);
    Get.dialog(
      AlertDialog(
        title: Text('${'logTitle'.tr}: ${tool.label}'),
        content: SizedBox(
          width: 580,
          height: 380,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'logCommand'.tr,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  command.isEmpty ? 'notSet'.tr : command,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'logResult'.tr,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  resultText,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    color: hasOutput ? null : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('close'.tr),
          ),
        ],
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, size: 22),
                hintText: 'searchHint'.tr,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: controller.setSearchQuery,
            ),
          ),
          const SizedBox(width: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: controller.isScanning ? null : () => controller.scanAll(),
            icon: controller.isScanning
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.onPrimary,
                    ),
                  )
                : const Icon(Icons.play_arrow_rounded, size: 22),
            label: Text('scanSelected'.tr),
          ),
        ],
      ),
    );
  }
}

class _ToolsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GetBuilder<HomeController>(
      builder: (c) {
        final tools = c.visibleTools;
        if (tools.isEmpty) {
          return Center(
            child: Text(
              'noResults'.tr,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          itemCount: tools.length,
          separatorBuilder: (_, __) => const Divider(height: 1, indent: 72, endIndent: 12),
          itemBuilder: (context, index) {
            final tool = tools[index];
            final status = c.statuses[tool.id];
            final statusText = _statusText(status);
            final sizeText = status?.sizeHumanReadable;
            final isInstalled = status?.installed == true;
            return Material(
              color: theme.colorScheme.surface,
              child: ListTile(
                key: ValueKey(tool.id),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: CircleAvatar(
                  radius: 22,
                  backgroundColor: isInstalled
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.surfaceContainerHighest,
                  child: Icon(
                    isInstalled ? Icons.check_circle_rounded : Icons.terminal_rounded,
                    color: isInstalled
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.onSurfaceVariant,
                    size: 24,
                  ),
                ),
                title: Text(
                  tool.label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: (statusText != null || sizeText != null)
                    ? Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (statusText != null)
                              Text(
                                statusText,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            if (sizeText != null)
                              Text(
                                ('sizeApprox'.tr).replaceFirst('%s', sizeText),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outline,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      )
                    : null,
                trailing: PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 24,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  tooltip: 'More',
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (value) => _onToolMenuSelected(context, value, tool, status, c),
                  itemBuilder: (context) {
                    final hasPath = _hasFolderPath(tool);
                    return [
                      if (hasPath)
                        PopupMenuItem<String>(
                          value: 'open_folder',
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.folder_open_rounded, size: 20),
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
                            const Icon(Icons.terminal_rounded, size: 20),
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
                            const Icon(Icons.info_outline_rounded, size: 20),
                            const SizedBox(width: 12),
                            Text('viewCommand'.tr),
                          ],
                        ),
                      ),
                    ];
                  },
                ),
              ),
            );
          },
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

class _HomeImportDropTarget extends StatefulWidget {
  const _HomeImportDropTarget({required this.child});

  final Widget child;

  @override
  State<_HomeImportDropTarget> createState() => _HomeImportDropTargetState();
}

class _HomeImportDropTargetState extends State<_HomeImportDropTarget> {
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
        final path = detail.files.first.path;
        final c = Get.find<HomeController>();
        await ImportFlow.importFromPath(context, c, path);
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
