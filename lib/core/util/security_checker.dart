import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../../data/models/dev_tool.dart';

enum RiskLevel { critical, high, medium, low, unknown }

class SecurityFinding {
  SecurityFinding({
    required this.tool,
    required this.platformLabel,
    required this.command,
    required this.ruleCommand,
    required this.matchedPattern,
    required this.description,
    required this.riskLevel,
  });

  final DevTool tool;
  final String platformLabel; // 'macos/linux' | 'windows'
  final String command;
  final String ruleCommand;
  final String matchedPattern;
  final String description;
  final RiskLevel riskLevel;
}

class SecurityChecker {
  SecurityChecker._();

  static final SecurityChecker instance = SecurityChecker._();

  static const String _overrideFilename = 'security_blacklist_override.json';

  bool _loaded = false;
  List<_RuleGroup> _groups = const [];

  Future<void> reload() async {
    _loaded = false;
    _groups = const [];
    await ensureLoaded();
  }

  Future<File> _overrideFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/$_overrideFilename');
  }

  Future<void> clearOverride() async {
    final file = await _overrideFile();
    if (file.existsSync()) {
      await file.delete();
    }
    await reload();
  }

  Future<void> saveOverride(String rawJson) async {
    final file = await _overrideFile();
    await file.writeAsString(rawJson);
    await reload();
  }

  Future<String> loadRawSource() async {
    final file = await _overrideFile();
    if (file.existsSync()) {
      final s = await file.readAsString();
      if (s.trim().isNotEmpty) return s;
    }
    return await rootBundle.loadString('security_blacklist.json');
  }

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final raw = await loadRawSource();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final registry = (decoded['dangerous_commands_registry'] as List<dynamic>? ?? []);
    _groups = registry
        .whereType<Map>()
        .map((e) => _RuleGroup.fromJson(e.cast<String, dynamic>()))
        .toList();
    _loaded = true;
  }

  List<SecurityFinding> checkTools(List<DevTool> tools) {
    final isWindows = Platform.isWindows;
    final platform = isWindows ? 'windows' : 'macos';
    final platformLabel = isWindows ? 'windows' : 'macos/linux';

    final applicableGroups = _groups.where((g) => g.osTarget.contains(platform)).toList();
    if (applicableGroups.isEmpty) return const [];

    final findings = <SecurityFinding>[];
    for (final tool in tools) {
      final command = (isWindows ? tool.commandWindows : tool.commandMac).trim();
      if (command.isEmpty) continue;

      for (final group in applicableGroups) {
        for (final rule in group.commands) {
          final match = rule.match(command);
          if (match == null) continue;
          findings.add(
            SecurityFinding(
              tool: tool,
              platformLabel: platformLabel,
              command: command,
              ruleCommand: rule.command,
              matchedPattern: match,
              description: rule.description,
              riskLevel: rule.riskLevel,
            ),
          );
        }
      }
    }
    return findings;
  }
}

class _RuleGroup {
  _RuleGroup({required this.osTarget, required this.commands});

  final List<String> osTarget;
  final List<_CommandRule> commands;

  factory _RuleGroup.fromJson(Map<String, dynamic> json) {
    return _RuleGroup(
      osTarget: (json['os_target'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      commands: (json['commands'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => _CommandRule.fromJson(e.cast<String, dynamic>()))
          .toList(),
    );
  }
}

class _CommandRule {
  _CommandRule({
    required this.command,
    required this.criticalPatterns,
    required this.description,
    required this.riskLevel,
  });

  final String command;
  final List<String> criticalPatterns;
  final String description;
  final RiskLevel riskLevel;

  factory _CommandRule.fromJson(Map<String, dynamic> json) {
    return _CommandRule(
      command: json['command']?.toString() ?? '',
      criticalPatterns: (json['critical_patterns'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .where((s) => s.trim().isNotEmpty)
          .toList(),
      description: json['description']?.toString() ?? '',
      riskLevel: _parseRisk(json['risk_level']?.toString()),
    );
  }

  String? match(String commandLine) {
    final line = commandLine.toLowerCase();
    final cmd = command.toLowerCase().trim();
    final baseMatches = cmd.isEmpty ? true : _baseCommandMatches(line, cmd);
    if (!baseMatches) return null;

    if (criticalPatterns.isEmpty) return cmd.isEmpty ? 'unknown' : cmd;
    for (final p in criticalPatterns) {
      final needle = p.toLowerCase();
      if (needle.isEmpty) continue;
      if (line.contains(needle)) return p;
    }
    // If the base command matches but no critical pattern matched, still flag it.
    // This is used to warn users that a risky command exists at all (even if the
    // most destructive variants weren't detected in the current string).
    return cmd.isEmpty ? 'unknown' : cmd;
  }

  bool _baseCommandMatches(String line, String cmd) {
    // Handles labels like "chmod/chown" and "curl/wget execute"
    if (cmd.contains('/')) {
      final parts = cmd.split('/').map((s) => s.trim()).where((s) => s.isNotEmpty);
      return parts.any((p) => _containsWordOrSubstring(line, p));
    }
    return _containsWordOrSubstring(line, cmd);
  }

  bool _containsWordOrSubstring(String line, String token) {
    if (token.contains(' ')) return line.contains(token);
    // Quick word-ish match: start, whitespace, or shell separators.
    final re = RegExp(r'(^|[\s;&|()])' + RegExp.escape(token) + r'($|[\s;&|()])');
    return re.hasMatch(line);
  }
}

RiskLevel _parseRisk(String? v) {
  switch ((v ?? '').toLowerCase()) {
    case 'critical':
      return RiskLevel.critical;
    case 'high':
      return RiskLevel.high;
    case 'medium':
      return RiskLevel.medium;
    case 'low':
      return RiskLevel.low;
    default:
      return RiskLevel.unknown;
  }
}

