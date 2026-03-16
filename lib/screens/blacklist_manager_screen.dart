import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/util/security_checker.dart';

class BlacklistManagerScreen extends StatefulWidget {
  const BlacklistManagerScreen({super.key});

  @override
  State<BlacklistManagerScreen> createState() => _BlacklistManagerScreenState();
}

class _BlacklistManagerScreenState extends State<BlacklistManagerScreen> {
  final _controller = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final raw = await SecurityChecker.instance.loadRawSource();
    _controller.text = _prettyOrRaw(raw);
    if (mounted) setState(() => _loading = false);
  }

  String _prettyOrRaw(String raw) {
    try {
      final decoded = jsonDecode(raw);
      const encoder = JsonEncoder.withIndent('  ');
      return encoder.convert(decoded);
    } catch (_) {
      return raw;
    }
  }

  String? _validate(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return 'blacklistInvalid'.tr;
      final reg = decoded['dangerous_commands_registry'];
      if (reg is! List) return 'blacklistInvalid'.tr;
      return null;
    } catch (_) {
      return 'blacklistInvalid'.tr;
    }
  }

  Future<void> _save() async {
    final raw = _controller.text;
    final err = _validate(raw);
    if (err != null) {
      Get.snackbar('blacklistTitle'.tr, err, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    setState(() => _saving = true);
    await SecurityChecker.instance.saveOverride(_prettyOrRaw(raw));
    if (!mounted) return;
    setState(() => _saving = false);
    Get.snackbar('blacklistTitle'.tr, 'blacklistSaved'.tr, snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> _reset() async {
    await SecurityChecker.instance.clearOverride();
    await _load();
    if (!mounted) return;
    Get.snackbar('blacklistTitle'.tr, 'blacklistResetDone'.tr, snackPosition: SnackPosition.BOTTOM);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('blacklistTitle'.tr),
        actions: [
          TextButton(
            onPressed: _saving ? null : _reset,
            child: Text('blacklistReset'.tr),
          ),
          const SizedBox(width: 4),
          FilledButton(
            onPressed: (_loading || _saving) ? null : _save,
            child: _saving
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.onPrimary),
                  )
                : Text('blacklistSave'.tr),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'blacklistSubtitle'.tr,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLines: null,
                      expands: true,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: '{\\n  \"dangerous_commands_registry\": [...]\\n}',
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

