import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../core/util/command_runner.dart';
import '../data/models/dev_tool.dart';

class HomeController extends GetxController {
  HomeController(this._runner) {
    _init();
  }

  final CommandRunner _runner;

  List<DevTool> _builtinTools = [];
  List<DevTool> _customTools = [];
  final Map<String, DevToolStatus> _statuses = {};
  final Set<String> _selectedIds = <String>{};

  String _searchQuery = '';
  bool _isScanning = false;

  List<DevTool> get allTools {
    final result = <DevTool>[];
    final customById = {for (var t in _customTools) t.id: t};
    for (var t in _builtinTools) {
      result.add(customById[t.id] ?? t);
    }
    for (var t in _customTools) {
      if (!_builtinTools.any((b) => b.id == t.id)) result.add(t);
    }
    return result;
  }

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
    _builtinTools = _defaultBuiltinTools();
    await _loadCustomTools();
    await _loadSelections();
    update();
  }

  List<DevTool> _defaultBuiltinTools() {
    return [
      DevTool(id: 'node', label: 'Node.js', commandMac: 'node -v', commandWindows: 'node -v'),
      DevTool(id: 'npm', label: 'npm', commandMac: 'npm -v', commandWindows: 'npm -v'),
      DevTool(id: 'nvm', label: 'NVM', commandMac: 'nvm --version', commandWindows: 'nvm version'),
      DevTool(id: 'fvm', label: 'FVM', commandMac: 'fvm --version', commandWindows: 'fvm --version'),
      DevTool(id: 'flutter', label: 'Flutter', commandMac: 'flutter --version', commandWindows: 'flutter --version'),
      DevTool(id: 'docker', label: 'Docker', commandMac: 'docker --version', commandWindows: 'docker --version'),
      DevTool(id: 'dotnet', label: '.NET SDKs', commandMac: 'dotnet --list-sdks', commandWindows: 'dotnet --list-sdks'),
      DevTool(id: 'ng', label: 'Angular CLI', commandMac: 'ng version', commandWindows: 'ng version'),
      DevTool(id: 'psql', label: 'PostgreSQL (psql)', commandMac: 'psql --version', commandWindows: 'psql --version'),
      DevTool(id: 'git', label: 'Git', commandMac: 'git --version', commandWindows: 'git --version'),
      DevTool(id: 'python3', label: 'Python 3', commandMac: 'python3 --version', commandWindows: 'python --version'),
      DevTool(id: 'java', label: 'Java', commandMac: 'java -version', commandWindows: 'java -version'),
      DevTool(id: 'pod', label: 'CocoaPods (pod)', commandMac: 'pod --version', commandWindows: ''),
      DevTool(id: 'ruby', label: 'Ruby', commandMac: 'ruby -v', commandWindows: 'ruby -v'),
      DevTool(id: 'gem', label: 'gem', commandMac: 'gem -v', commandWindows: 'gem -v'),
      DevTool(id: 'bundler', label: 'Bundler', commandMac: 'bundler -v', commandWindows: 'bundler -v'),
      DevTool(id: 'go', label: 'Go', commandMac: 'go version', commandWindows: 'go version'),
      DevTool(id: 'tsc', label: 'TypeScript (tsc)', commandMac: 'tsc -v', commandWindows: 'tsc -v'),
    ];
  }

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
    _isScanning = true;
    update();

    final toScan = allTools.where((t) => _selectedIds.contains(t.id)).toList();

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
      if (sizePath != null && sizePath.isNotEmpty) {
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

  String? _extractVersion(String text) {
    final match = RegExp(r'(\d+\.\d+\.\d+)').firstMatch(text);
    return match?.group(1) ?? text.split('\n').first.trim();
  }

  Future<void> addOrUpdateCustomTool(DevTool tool) async {
    final customTool = tool.copyWith(type: DevToolType.custom);
    final i = _customTools.indexWhere((e) => e.id == tool.id);
    if (i >= 0) {
      _customTools[i] = customTool;
    } else {
      _customTools.add(customTool);
    }
    _selectedIds.add(customTool.id);
    await _saveCustomTools();
    await _saveSelections();
    update();
  }

  Future<void> deleteCustomTool(String id) async {
    _customTools.removeWhere((t) => t.id == id);
    _selectedIds.remove(id);
    _statuses.remove(id);
    await _saveCustomTools();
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
