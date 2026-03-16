import 'dart:io';

import 'package:flutter/foundation.dart';

class CommandResult {
  CommandResult({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });

  final int exitCode;
  final String stdout;
  final String stderr;

  bool get success => exitCode == 0;
}

class CommandRunner {
  Future<CommandResult> run(String command) async {
    if (command.trim().isEmpty) {
      return CommandResult(exitCode: 0, stdout: '', stderr: '');
    }

    _log('RUN', command);

    CommandResult result;
    if (Platform.isMacOS || Platform.isLinux) {
      const profileLoader = '''
source ~/.zprofile 2>/dev/null
source ~/.zshrc 2>/dev/null
source ~/.bash_profile 2>/dev/null
''';
      final wrapped = '$profileLoader$command';
      final process = await Process.run('/bin/zsh', ['-lc', wrapped]);
      result = CommandResult(
        exitCode: process.exitCode,
        stdout: (process.stdout as String).trim(),
        stderr: (process.stderr as String).trim(),
      );
    } else if (Platform.isWindows) {
      final process = await Process.run('cmd.exe', ['/c', command]);
      result = CommandResult(
        exitCode: process.exitCode,
        stdout: (process.stdout as String).trim(),
        stderr: (process.stderr as String).trim(),
      );
    } else {
      result = CommandResult(
        exitCode: 1,
        stdout: '',
        stderr: 'Unsupported platform',
      );
    }

    _logResult(command, result);
    return result;
  }

  void _log(String tag, String message) {
    if (kDebugMode) {
      // ignore: avoid_print
      print('[CommandRunner] $tag: $message');
    }
  }

  void _logResult(String command, CommandResult result) {
    if (!kDebugMode) return;
    final out = result.stdout.isNotEmpty ? result.stdout : '(empty)';
    final err = result.stderr.isNotEmpty ? result.stderr : '(empty)';
    // ignore: avoid_print
    print('[CommandRunner] RESULT exitCode=${result.exitCode}');
    // ignore: avoid_print
    print('[CommandRunner]   stdout: $out');
    // ignore: avoid_print
    print('[CommandRunner]   stderr: $err');
  }

  Future<String?> getDirectorySizeHuman(String path) async {
    if (path.trim().isEmpty) return null;

    if (Platform.isMacOS || Platform.isLinux) {
      final sizeCmd = 'du -sh "$path"';
      _log('GET_SIZE', sizeCmd);
      final result = await run(sizeCmd);
      if (!result.success || result.stdout.isEmpty) {
        _log('GET_SIZE RESULT', '(failed or empty)');
        return null;
      }
      final size = result.stdout.split(RegExp(r'\s+')).first;
      _log('GET_SIZE RESULT', size);
      return size;
    } else if (Platform.isWindows) {
      final expandedPath = _expandWindowsPath(path);
      _log('GET_SIZE', expandedPath);
      final script = '''
\$folder = Get-Item "$expandedPath" -ErrorAction SilentlyContinue;
if (-not \$folder) { Write-Output ""; exit 0 }
\$size = (Get-ChildItem -LiteralPath \$folder.FullName -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum;
Write-Output \$size;
''';
      final result = await run(
          'powershell -NoProfile -Command "${script.replaceAll('\n', ' ')}"');
      if (!result.success || result.stdout.isEmpty) {
        _log('GET_SIZE RESULT', '(failed or empty)');
        return null;
      }
      final bytes = int.tryParse(result.stdout.trim());
      if (bytes == null) {
        _log('GET_SIZE RESULT', '(parse failed)');
        return null;
      }
      final size = _formatBytes(bytes);
      _log('GET_SIZE RESULT', size);
      return size;
    }
    return null;
  }

  /// Opens the given directory in the system file manager (Finder, Explorer, etc.).
  /// [path] may contain $HOME (Mac/Linux) or %USERPROFILE% etc. (Windows); it will be expanded.
  Future<void> openDirectory(String path) async {
    if (path.trim().isEmpty) return;
    final expanded = Platform.isWindows ? _expandWindowsPath(path) : _expandUnixPath(path);
    _log('OPEN_DIR', expanded);
    if (Platform.isMacOS) {
      await Process.run('open', [expanded]);
    } else if (Platform.isWindows) {
      await Process.run('explorer', [expanded]);
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [expanded]);
    }
  }

  String _expandUnixPath(String path) {
    final home = Platform.environment['HOME'] ?? '';
    if (home.isNotEmpty) {
      return path.replaceAll(r'$HOME', home);
    }
    return path;
  }

  String _expandWindowsPath(String path) {
    var p = path;
    final env = Platform.environment;
    if (env.containsKey('USERPROFILE')) {
      p = p.replaceAll(r'%USERPROFILE%', env['USERPROFILE']!);
    }
    if (env.containsKey('APPDATA')) {
      p = p.replaceAll(r'%APPDATA%', env['APPDATA']!);
    }
    if (env.containsKey('LOCALAPPDATA')) {
      p = p.replaceAll(r'%LOCALAPPDATA%', env['LOCALAPPDATA']!);
    }
    return p;
  }

  String _formatBytes(int bytes) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    double size = bytes.toDouble();
    int unitIndex = 0;
    while (size >= 1024 && unitIndex < units.length - 1) {
      size /= 1024;
      unitIndex++;
    }
    return '${size.toStringAsFixed(1)} ${units[unitIndex]}';
  }
}
