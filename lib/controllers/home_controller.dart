import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../core/util/command_runner.dart';
import '../core/util/default_tools_catalog.dart';
import '../core/util/security_checker.dart';
import '../data/models/dev_tool.dart';

class HomeController extends GetxController {
  HomeController(this._runner) {
    _init();
  }

  final CommandRunner _runner;

  List<DevTool> _customTools = [];
  List<String> _orderedToolIds = [];
  final Map<String, DevToolStatus> _statuses = {};
  final Set<String> _selectedIds = <String>{};
  List<DevTool> _defaultCatalog = [];

  String _searchQuery = '';
  bool _isScanning = false;

  Map<String, DevTool> _toolsById() {
    return {for (var t in _customTools) t.id: t};
  }

  List<String> _defaultOrderIds() {
    return _customTools.map((t) => t.id).toList();
  }

  List<DevTool> get allTools {
    final order = _orderedToolIds.isEmpty ? _defaultOrderIds() : _orderedToolIds;
    final byId = _toolsById();
    final result = <DevTool>[];
    for (var id in order) {
      if (byId.containsKey(id)) result.add(byId[id]!);
    }
    for (var id in byId.keys) {
      if (!order.contains(id)) result.add(byId[id]!);
    }
    return result;
  }

  bool get hasTools => allTools.isNotEmpty;

  List<DevTool> get visibleTools {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return allTools;
    return allTools
        .where(
          (t) =>
              t.label.toLowerCase().contains(query) ||
              t.id.toLowerCase().contains(query),
        )
        .toList();
  }

  Map<String, DevToolStatus> get statuses => _statuses;
  bool get isScanning => _isScanning;
  bool isSelected(String id) => _selectedIds.contains(id);
  String get searchQuery => _searchQuery;

  Future<void> _init() async {
    _defaultCatalog = await DefaultToolsCatalog.loadFromCsvAsset();
    await _loadCustomTools();
    await _loadOrder();
    await _loadSelections();
    update();
  }

  Future<File> _orderFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/dev_tools_order.json');
  }

  Future<void> _loadOrder() async {
    try {
      final file = await _orderFile();
      if (!file.existsSync()) {
        _orderedToolIds = _defaultOrderIds();
        return;
      }
      final content = await file.readAsString();
      if (content.trim().isEmpty) {
        _orderedToolIds = _defaultOrderIds();
        return;
      }
      final list = jsonDecode(content) as List<dynamic>;
      _orderedToolIds = list.map((e) => e.toString()).toList();
      final byId = _toolsById();
      _orderedToolIds = _orderedToolIds.where((id) => byId.containsKey(id)).toList();
      for (var id in byId.keys) {
        if (!_orderedToolIds.contains(id)) _orderedToolIds.add(id);
      }
    } catch (_) {
      _orderedToolIds = _defaultOrderIds();
    }
  }

  Future<void> _saveOrder() async {
    try {
      final file = await _orderFile();
      await file.writeAsString(jsonEncode(_orderedToolIds));
    } catch (_) {}
  }

  /// Reorders the list. [visibleTools] is the current displayed list (may be filtered);
  /// [oldIndex] and [newIndex] are positions in that list.
  void reorderTools(List<DevTool> visibleTools, int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    final visibleIds = visibleTools.map((t) => t.id).toList();
    final newVisibleOrder = List<DevTool>.from(visibleTools);
    final item = newVisibleOrder.removeAt(oldIndex);
    newVisibleOrder.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, item);
    final visibleIdsNewOrder = newVisibleOrder.map((t) => t.id).toList();
    final visibleSet = visibleIds.toSet();
    var j = 0;
    _orderedToolIds = _orderedToolIds
        .map((id) => visibleSet.contains(id) ? visibleIdsNewOrder[j++] : id)
        .toList();
    _saveOrder();
    update();
  }

  List<DevTool> _defaultBuiltinTools() => _defaultCatalog;

  Future<File> _customToolsFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/dev_tools_custom.json');
  }

  Future<File> _selectionFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/dev_tools_selection.json');
  }

  Future<void> _loadCustomTools() async {
    try {
      final file = await _customToolsFile();
      if (!file.existsSync()) {
        _customTools = [];
        return;
      }
      final content = await file.readAsString();
      if (content.trim().isEmpty) {
        _customTools = [];
        return;
      }
      final list = jsonDecode(content) as List<dynamic>;
      _customTools = list.map((e) => DevTool.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      _customTools = [];
    }
  }

  Future<void> _loadSelections() async {
    try {
      final file = await _selectionFile();
      if (!file.existsSync()) {
        _selectedIds.clear();
        _selectedIds.addAll(allTools.map((t) => t.id));
        return;
      }
      final content = await file.readAsString();
      if (content.trim().isEmpty) {
        _selectedIds.clear();
        _selectedIds.addAll(allTools.map((t) => t.id));
        return;
      }
      final selection = DevToolSelection.decode(content);
      _selectedIds.clear();
      _selectedIds.addAll(selection.selectedIds);
    } catch (_) {
      _selectedIds.clear();
      _selectedIds.addAll(allTools.map((t) => t.id));
    }
  }

  Future<void> _saveSelections() async {
    try {
      final file = await _selectionFile();
      await file.writeAsString(DevToolSelection(selectedIds: _selectedIds).encode());
    } catch (_) {}
  }

  /// Resets ALL tool commands/settings (tools, order, selections, statuses).
  /// After reset, the app returns to the empty-first state.
  Future<void> resetAllCommands() async {
    _customTools = [];
    _orderedToolIds = [];
    _selectedIds.clear();
    _statuses.clear();
    _searchQuery = '';
    _isScanning = false;

    try {
      final f1 = await _customToolsFile();
      if (f1.existsSync()) await f1.delete();
    } catch (_) {}
    try {
      final f2 = await _orderFile();
      if (f2.existsSync()) await f2.delete();
    } catch (_) {}
    try {
      final f3 = await _selectionFile();
      if (f3.existsSync()) await f3.delete();
    } catch (_) {}

    update();
  }

  void toggleSelected(String id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    _saveSelections();
    update();
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    update();
  }

  Future<void> scanSelected() async {
    if (_isScanning) return;

    final toScan = allTools.where((t) => _selectedIds.contains(t.id)).toList();
    await SecurityChecker.instance.ensureLoaded();
    final findings = SecurityChecker.instance.checkTools(toScan);
    if (findings.isNotEmpty) {
      final proceed = await _confirmScanRisk(findings);
      if (proceed != true) return;
    }

    _isScanning = true;
    update();

    for (final tool in toScan) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('[HomeController] Scanning: ${tool.id} (${tool.label})');
      }
      final command = (Platform.isWindows ? tool.commandWindows : tool.commandMac).trim();
      if (command.isEmpty) {
        _statuses[tool.id] = DevToolStatus(
          id: tool.id,
          installed: null,
          version: null,
          output: 'No command configured for this platform',
          sizeHumanReadable: null,
          lastCheckedAt: DateTime.now(),
        );
        update();
        continue;
      }

      final result = await _runner.run(command);
      final installed = result.exitCode == 0;
      final version = _extractVersion(result.stdout.isNotEmpty ? result.stdout : result.stderr);

      String? size;
      final sizePath = Platform.isWindows ? tool.sizePathWindows : tool.sizePathMac;
      if (installed && sizePath != null && sizePath.isNotEmpty) {
        size = await _runner.getDirectorySizeHuman(sizePath);
      }

      _statuses[tool.id] = DevToolStatus(
        id: tool.id,
        installed: installed,
        version: version,
        output: result.stdout.isNotEmpty ? result.stdout : result.stderr,
        sizeHumanReadable: size,
        lastCheckedAt: DateTime.now(),
      );
      update();
    }

    _isScanning = false;
    update();
  }

  Future<bool?> _confirmScanRisk(List<SecurityFinding> findings) {
    final theme = Theme.of(Get.context!);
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

  /// Scans all visible tools (used on Home when no checkboxes).
  Future<void> scanAll() async {
    final toScan = visibleTools;
    if (toScan.isEmpty) return;
    _selectedIds.clear();
    for (final t in toScan) _selectedIds.add(t.id);
    await scanSelected();
  }

  String? _extractVersion(String text) {
    final match = RegExp(r'(\d+\.\d+\.\d+)').firstMatch(text);
    return match?.group(1) ?? text.split('\n').first.trim();
  }

  Future<void> openToolFolder(DevTool tool) async {
    final path = Platform.isWindows ? tool.sizePathWindows : tool.sizePathMac;
    if (path == null || path.trim().isEmpty) return;
    await _runner.openDirectory(path);
  }

  /// Opens a directory in the system file manager (e.g. after export).
  Future<void> openFolderPath(String path) async {
    if (path.isEmpty) return;
    await _runner.openDirectory(path);
  }

  Future<void> addOrUpdateCustomTool(DevTool tool) async {
    final customTool = tool.copyWith(type: DevToolType.custom);
    final i = _customTools.indexWhere((e) => e.id == tool.id);
    if (i >= 0) {
      _customTools[i] = customTool;
    } else {
      _customTools.add(customTool);
      if (!_orderedToolIds.contains(customTool.id)) {
        _orderedToolIds.add(customTool.id);
        await _saveOrder();
      }
    }
    _selectedIds.add(customTool.id);
    await _saveCustomTools();
    await _saveSelections();
    update();
  }

  Future<void> deleteCustomTool(String id) async {
    _customTools.removeWhere((t) => t.id == id);
    _orderedToolIds.remove(id);
    _selectedIds.remove(id);
    _statuses.remove(id);
    await _saveCustomTools();
    await _saveOrder();
    await _saveSelections();
    update();
  }

  /// Default tool definitions for "add from app defaults" in Profile Checker.
  List<DevTool> get defaultBuiltinTools => _defaultBuiltinTools();

  /// Adds a tool from the app default catalog. Skips if id already exists.
  Future<void> addDefaultTool(DevTool tool) async {
    if (_customTools.any((t) => t.id == tool.id)) return;
    final added = tool.copyWith(type: DevToolType.builtin);
    _customTools.add(added);
    _orderedToolIds.add(added.id);
    _selectedIds.add(added.id);
    await _saveCustomTools();
    await _saveOrder();
    await _saveSelections();
    update();
  }

  /// Adds multiple default tools. Skips any id that already exists.
  Future<void> addDefaultTools(List<DevTool> tools) async {
    var changed = false;
    for (final tool in tools) {
      if (_customTools.any((t) => t.id == tool.id)) continue;
      final added = tool.copyWith(type: DevToolType.builtin);
      _customTools.add(added);
      _orderedToolIds.add(added.id);
      _selectedIds.add(added.id);
      changed = true;
    }
    if (changed) {
      await _saveCustomTools();
      await _saveOrder();
      await _saveSelections();
      update();
    }
  }

  /// Exports the current tool list to a JSON file with the given [filename].
  /// Returns the file path, or null on error.
  Future<String?> exportToolsToJsonFile(String filename) async {
    try {
      var name = filename.trim();
      if (name.isEmpty) return null;
      if (!name.endsWith('.json')) name = '$name.json';
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$name');
      final payload = {
        'tools': allTools.map((t) => t.toJson()).toList(),
        'order': _orderedToolIds,
      };
      const encoder = JsonEncoder.withIndent('  ');
      await file.writeAsString(encoder.convert(payload));
      return file.path;
    } catch (_) {
      return null;
    }
  }

  /// Default suggested filename for export (e.g. dev_tools_export_2025-03-12.json).
  String get defaultExportFilename {
    final now = DateTime.now();
    return 'dev_tools_export_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.json';
  }

  DevToolsImportPayload? parseImportJson(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic>) return null;
      final toolsAny = decoded['tools'];
      if (toolsAny is! List) return null;
      final tools = <DevTool>[];
      for (final item in toolsAny) {
        if (item is! Map) return null;
        tools.add(DevTool.fromJson(item.cast<String, dynamic>()));
      }
      final toolsById = <String, DevTool>{for (final t in tools) t.id: t};

      final orderAny = decoded['order'];
      final order = <String>[];
      if (orderAny is List) {
        for (final v in orderAny) {
          final id = v.toString();
          if (toolsById.containsKey(id) && !order.contains(id)) order.add(id);
        }
      }
      if (order.isEmpty) {
        order.addAll(tools.map((t) => t.id));
      } else {
        for (final id in toolsById.keys) {
          if (!order.contains(id)) order.add(id);
        }
      }

      return DevToolsImportPayload(tools: tools, order: order);
    } catch (_) {
      return null;
    }
  }

  /// Replaces ALL existing tools/order with the imported payload.
  Future<void> applyImport(DevToolsImportPayload payload) async {
    _customTools = payload.tools;
    _orderedToolIds = payload.order;
    _statuses.clear();
    _selectedIds
      ..clear()
      ..addAll(payload.tools.map((t) => t.id));
    _searchQuery = '';
    await _saveCustomTools();
    await _saveOrder();
    await _saveSelections();
    update();
  }

  Future<void> _saveCustomTools() async {
    try {
      final file = await _customToolsFile();
      await file.writeAsString(jsonEncode(_customTools.map((t) => t.toJson()).toList()));
    } catch (_) {}
  }

  Future<void> openEditToolDialog([DevTool? tool]) async {
    final idController = TextEditingController(text: tool?.id ?? '');
    final labelController = TextEditingController(text: tool?.label ?? '');
    final commandMacController = TextEditingController(text: tool?.commandMac ?? '');
    final commandWinController = TextEditingController(text: tool?.commandWindows ?? '');
    final formKey = GlobalKey<FormState>();
    final isEditing = tool != null;

    await Get.dialog(
      AlertDialog(
        title: Text(isEditing ? 'editCommandTitle'.tr : 'addCommandTitle'.tr),
        content: SizedBox(
          width: 480,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: idController,
                    decoration: InputDecoration(labelText: 'fieldId'.tr),
                    readOnly: isEditing,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'validateId'.tr : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: labelController,
                    decoration: InputDecoration(labelText: 'fieldLabel'.tr),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'validateLabel'.tr : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: commandMacController,
                    decoration: InputDecoration(
                      labelText: 'fieldCommandMac'.tr,
                      hintText: 'fieldCommandMacHint'.tr,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: commandWinController,
                    decoration: InputDecoration(
                      labelText: 'fieldCommandWin'.tr,
                      hintText: 'fieldCommandWinHint'.tr,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              addOrUpdateCustomTool(DevTool(
                id: idController.text.trim(),
                label: labelController.text.trim(),
                commandMac: commandMacController.text.trim(),
                commandWindows: commandWinController.text.trim(),
                type: DevToolType.custom,
              ));
              Get.back();
            },
            child: Text('save'.tr),
          ),
        ],
      ),
    );
  }
}

class DevToolsImportPayload {
  DevToolsImportPayload({required this.tools, required this.order});
  final List<DevTool> tools;
  final List<String> order;
}
