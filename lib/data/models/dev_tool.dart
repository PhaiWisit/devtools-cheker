import 'dart:convert';

enum DevToolType { builtin, custom }

class DevTool {
  DevTool({
    required this.id,
    required this.label,
    required this.commandMac,
    required this.commandWindows,
    this.versionPattern,
    this.sizePathMac,
    this.sizePathWindows,
    this.type = DevToolType.builtin,
  });

  final String id;
  final String label;
  final String commandMac;
  final String commandWindows;
  final String? versionPattern;
  final String? sizePathMac;
  final String? sizePathWindows;
  final DevToolType type;

  DevTool copyWith({
    String? id,
    String? label,
    String? commandMac,
    String? commandWindows,
    String? versionPattern,
    String? sizePathMac,
    String? sizePathWindows,
    DevToolType? type,
  }) {
    return DevTool(
      id: id ?? this.id,
      label: label ?? this.label,
      commandMac: commandMac ?? this.commandMac,
      commandWindows: commandWindows ?? this.commandWindows,
      versionPattern: versionPattern ?? this.versionPattern,
      sizePathMac: sizePathMac ?? this.sizePathMac,
      sizePathWindows: sizePathWindows ?? this.sizePathWindows,
      type: type ?? this.type,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'commandMac': commandMac,
      'commandWindows': commandWindows,
      'versionPattern': versionPattern,
      'sizePathMac': sizePathMac,
      'sizePathWindows': sizePathWindows,
      'type': type.name,
    };
  }

  factory DevTool.fromJson(Map<String, dynamic> json) {
    return DevTool(
      id: json['id'] as String,
      label: json['label'] as String? ?? json['id'] as String,
      commandMac: json['commandMac'] as String? ?? '',
      commandWindows: json['commandWindows'] as String? ?? '',
      versionPattern: json['versionPattern'] as String?,
      sizePathMac: json['sizePathMac'] as String?,
      sizePathWindows: json['sizePathWindows'] as String?,
      type: (json['type'] as String?) == DevToolType.custom.name
          ? DevToolType.custom
          : DevToolType.builtin,
    );
  }
}

class DevToolStatus {
  DevToolStatus({
    required this.id,
    this.installed,
    this.version,
    this.output,
    this.sizeHumanReadable,
    this.lastCheckedAt,
  });

  final String id;
  final bool? installed;
  final String? version;
  final String? output;
  final String? sizeHumanReadable;
  final DateTime? lastCheckedAt;

  DevToolStatus copyWith({
    bool? installed,
    String? version,
    String? output,
    String? sizeHumanReadable,
    DateTime? lastCheckedAt,
  }) {
    return DevToolStatus(
      id: id,
      installed: installed ?? this.installed,
      version: version ?? this.version,
      output: output ?? this.output,
      sizeHumanReadable: sizeHumanReadable ?? this.sizeHumanReadable,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    );
  }
}

class DevToolSelection {
  DevToolSelection({required this.selectedIds});
  final Set<String> selectedIds;

  Map<String, dynamic> toJson() => {'selectedIds': selectedIds.toList()};

  factory DevToolSelection.fromJson(Map<String, dynamic> json) {
    final list = (json['selectedIds'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toSet();
    return DevToolSelection(selectedIds: list);
  }

  String encode() => jsonEncode(toJson());

  static DevToolSelection decode(String source) =>
      DevToolSelection.fromJson(jsonDecode(source) as Map<String, dynamic>);
}
