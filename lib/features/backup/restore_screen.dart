import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/ui/ui.dart';
import 'backup_format.dart';
import 'backup_import.dart';
import 'backup_providers.dart';
import 'backup_restore_screen.dart' show backupSize;

/// Restore flow (FR-38, FR-39, FR-40): pick a file, see what's in it, then
/// replace what's on this phone.
class RestoreScreen extends ConsumerStatefulWidget {
  const RestoreScreen({super.key});

  @override
  ConsumerState<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends ConsumerState<RestoreScreen> {
  BackupPreview? _preview;
  bool _busy = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final preview = _preview;
    return UiFillPage(
      title: 'Restore from a file',
      white: true,
      gutter: 22,
      children: [
        Rise(
          child: Squash(
            onTap: _busy ? null : _pickFile,
            label: preview == null
                ? 'Choose a backup file'
                : 'Chosen file, ${preview.fileName}. Choose another',
            sx: 0.97,
            sy: 0.93,
            child: Container(
              constraints: const BoxConstraints(minHeight: 190),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AngleGradient(
                  135,
                  colors: [
                    tint(UiPalette.primary, 28),
                    tint(UiPalette.pink, 28),
                  ],
                ),
                borderRadius: BorderRadius.circular(36),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ui.card,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 28,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          )
                        : Icon(
                            preview == null
                                ? Icons.folder_open_rounded
                                : Icons.description_rounded,
                            size: 34,
                            color: ui.primaryText,
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    preview?.fileName ?? 'Choose a backup file',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: inter(
                      15,
                      21,
                      weight: FontWeight.w600,
                      color: ui.text,
                    ),
                  ),
                  Text(
                    preview == null
                        ? 'From Files, iCloud Drive or Google Drive'
                        : 'Tap to choose another',
                    textAlign: TextAlign.center,
                    style: inter(13, 18, color: ui.text),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: inter(14, 20, color: ui.red),
            ),
          ),
        ],
        if (preview != null) ...[
          const UiSection("What's in it", inset: 0),
          UiDivided(
            children: [
              UiFact(
                'Backed up',
                DateFormat('d MMM y, h:mm a').format(preview.exportedAt),
              ),
              UiFact('Expenses', '${preview.expenseCount}'),
              if (preview.expenseDateRange != null)
                UiFact(
                  'Covers',
                  '${DateFormat.yMMM().format(preview.expenseDateRange!.$1)} '
                      'to '
                      '${DateFormat.yMMM().format(preview.expenseDateRange!.$2)}',
                ),
              UiFact('Size', backupSize(preview.fileSizeBytes)),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tint(UiPalette.amberFill, 16),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_rounded, size: 24, color: ui.amber),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Everything on this phone now is erased and replaced '
                    'with this backup.',
                    style: inter(14, 20, color: ui.text),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          const SizedBox(height: 20),
          UiCta(
            label: _busy ? 'Restoring' : 'Restore this backup',
            onTap: _busy ? null : _restore,
          ),
        ] else
          const Spacer(),
      ],
    );
  }

  Future<void> _pickFile() async {
    setState(() {
      _error = null;
      _preview = null;
    });
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = result?.files.single.path;
    if (path == null || !mounted) return;
    await _loadFile(path);
  }

  Future<void> _loadFile(String path, {String? password}) async {
    setState(() => _busy = true);
    try {
      final preview = await loadAndValidate(path, password: password);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _error = null;
      });
    } on BackupPasswordRequiredException {
      if (!mounted) return;
      final entered = await _askPassword(
        context,
        wrongPassword: password != null,
      );
      if (entered == null || !mounted) return;
      await _loadFile(path, password: entered);
      return;
    } on BackupWrongPasswordException {
      if (!mounted) return;
      final entered = await _askPassword(context, wrongPassword: true);
      if (entered == null || !mounted) return;
      await _loadFile(path, password: entered);
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askPassword(
    BuildContext context, {
    required bool wrongPassword,
  }) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('This backup has a password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (wrongPassword)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  "That password didn't work. Try again.",
                  style: inter(14, 20, color: dialog.ui.red),
                ),
              ),
            TextField(
              controller: controller,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(controller.text),
            child: const Text('Unlock'),
          ),
        ],
      ),
    );
  }

  Future<void> _restore() async {
    final preview = _preview;
    if (preview == null) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final repo = ref.read(backupRepositoryProvider);
      await executeRestore(preview.payload, RestoreMode.replace, repo);
      messenger.showSnackBar(const SnackBar(content: Text('Data restored')));
      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Restore failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
