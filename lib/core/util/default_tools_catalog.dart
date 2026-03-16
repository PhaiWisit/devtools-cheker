import 'package:flutter/services.dart' show rootBundle;

import '../../data/models/dev_tool.dart';

class DefaultToolsCatalog {
  static Future<List<DevTool>> loadFromCsvAsset() async {
    final raw = await rootBundle.loadString('tech_stack_list.csv');
    final lines = raw.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return const [];

    // Skip header.
    final data = lines.skip(1);

    final tools = <DevTool>[];
    final seenIds = <String>{};
    for (final line in data) {
      final cols = _parseCsvLine(line);
      if (cols.length < 5) continue;
      final category = cols[1].trim();
      final tech = cols[2].trim();
      final commandRaw = cols[3].trim();

      if (tech.isEmpty || commandRaw.isEmpty) continue;

      final idBase = _slugify(tech);
      var id = idBase;
      var i = 2;
      while (seenIds.contains(id)) {
        id = '${idBase}_$i';
        i++;
      }
      seenIds.add(id);

      final command = _normalizeCommand(commandRaw);

      tools.add(
        DevTool(
          id: id,
          label: tech,
          commandMac: command,
          commandWindows: command,
          category: category.isEmpty ? null : category,
          type: DevToolType.builtin,
        ),
      );
    }
    return tools;
  }

  // Minimal CSV parsing with quotes support.
  static List<String> _parseCsvLine(String line) {
    final out = <String>[];
    final buf = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        // Handle escaped quotes "" inside quoted field.
        final nextIsQuote = (i + 1 < line.length) && line[i + 1] == '"';
        if (inQuotes && nextIsQuote) {
          buf.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
        continue;
      }
      if (ch == ',' && !inQuotes) {
        out.add(buf.toString());
        buf.clear();
        continue;
      }
      buf.write(ch);
    }
    out.add(buf.toString());
    return out;
  }

  static String _normalizeCommand(String raw) {
    // Prefer the first alternative (Thai "หรือ" / English "or")
    final s = raw.replaceAll(' หรือ ', ' OR ');
    final parts = s.split(RegExp(r'\s+OR\s+|\s+or\s+', caseSensitive: false));
    return parts.first.trim();
  }

  static String _slugify(String input) {
    final lower = input.toLowerCase().trim();
    final cleaned = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return cleaned.replaceAll(RegExp(r'^_+|_+$'), '');
  }
}

