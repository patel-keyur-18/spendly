import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/ui/ui.dart';
import '../expenses/widgets/expense_tile.dart' show relativeDayLabel;
import 'backup_export.dart';
import 'backup_providers.dart';
import 'local_auto_backup.dart';
import 'restore_screen.dart';

/// "184320" → "180 KB".
String backupSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Backup and restore (FR-33..43).
class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() =>
      _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  bool _busy = false;
  bool _done = false;

  Future<void> _backUpNow() async {
    setState(() => _busy = true);
    final made = await performManualBackup(context, ref);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = made;
    });
    if (!made) return;
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) setState(() => _done = false);
  }

  @override
  Widget build(BuildContext context) {
    const title = 'Backup and restore';
    final statusAsync = ref.watch(lastBackupStatusProvider);
    final autoAsync = ref.watch(autoBackupSettingsProvider);
    if (statusAsync.hasError || autoAsync.hasError) {
      return UiStatePage(
        title: title,
        white: true,
        child: UiError(
          message: "Couldn't load your backup settings.",
          onRetry: () {
            ref.invalidate(lastBackupStatusProvider);
            ref.invalidate(autoBackupSettingsProvider);
          },
        ),
      );
    }
    if (!statusAsync.hasValue || !autoAsync.hasValue) {
      return const UiStatePage(title: title, white: true, child: UiLoading());
    }

    final ui = context.ui;
    final status = statusAsync.value;
    final at = status?.lastBackupAt;
    final size = status?.lastBackupSizeBytes;
    final auto = autoAsync.value;
    final on = auto?.enabled ?? false;
    final safe = at != null;
    return UiFillPage(
      title: title,
      white: true,
      gutter: 22,
      children: [
        const SizedBox(height: 26),
        Rise(
          child: Column(
            children: [
              UiRing(
                size: 190,
                stroke: 16,
                gap: 0,
                total: 100,
                track: ui.fill,
                slices: [if (safe) (100, UiPalette.greenFill)],
                child: Icon(
                  safe ? Icons.cloud_rounded : Icons.cloud_off_rounded,
                  size: 84,
                  color: safe ? ui.green : ui.dim,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                safe ? 'You are backed up' : 'Not backed up yet',
                textAlign: TextAlign.center,
                style: sora(25, 34, color: ui.text),
              ),
              Text(
                safe
                    ? [
                        '${relativeDayLabel(at)} at '
                            '${DateFormat.jm().format(at)}',
                        if (size != null) backupSize(size),
                      ].join(', ')
                    : 'Back up now to keep your data safe',
                textAlign: TextAlign.center,
                style: inter(14, 20, color: ui.dim),
              ),
            ],
          ),
        ),
        const SizedBox(height: 34),
        UiSwitchRow(
          title: 'Automatic backup',
          value: on,
          onChanged: (v) =>
              ref.read(autoBackupSettingsProvider.notifier).setEnabled(v),
        ),
        AnimatedOpacity(
          opacity: on ? 1 : 0.55,
          duration: const Duration(milliseconds: 200),
          child: UiSegment(
            labels: const ['Daily', 'Weekly', 'Monthly'],
            index: BackupFrequency.values.indexOf(
              auto?.frequency ?? BackupFrequency.weekly,
            ),
            onChanged: (i) => ref
                .read(autoBackupSettingsProvider.notifier)
                .setFrequency(BackupFrequency.values[i]),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'A backup holds everything: expenses, income, accounts, budgets, '
          'trips, goals, receipts and settings.',
          textAlign: TextAlign.center,
          style: inter(13, 18, color: ui.dim),
        ),
        const Spacer(),
        const SizedBox(height: 20),
        UiCta(
          label: _busy ? 'Backing up' : 'Back up now',
          done: _done,
          onTap: _busy || _done ? null : _backUpNow,
        ),
        const SizedBox(height: 10),
        UiButton(
          label: 'Restore from a file',
          display: true,
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const RestoreScreen())),
        ),
      ],
    );
  }
}

/// The full manual "Back up now" flow (optional-password dialog, build the
/// file, share sheet, record status) — shared by this screen's own button and
/// Profile's backup-first delete-all-data gate (`delete_all_data_flow.dart`).
/// True once a file was handed to the share sheet.
Future<bool> performManualBackup(BuildContext context, WidgetRef ref) async {
  final password = await _askOptionalPassword(context);
  if (password == null || !context.mounted) return false; // cancelled
  final messenger = ScaffoldMessenger.of(context);
  try {
    final repo = ref.read(backupRepositoryProvider);
    final settings = ref.read(settingsRepositoryProvider);
    await shareBackupFile(
      repo,
      settings,
      password: password.isEmpty ? null : password,
    );
    ref.invalidate(lastBackupStatusProvider);
    messenger.showSnackBar(const SnackBar(content: Text('Backup created')));
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Backup failed: $e')));
    return false;
  }
}

/// Returns null if the user cancels; otherwise the password to encrypt
/// with, or '' for no password (optional password protection, PRD open Q6).
Future<String?> _askOptionalPassword(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Back up now'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('You can protect this backup with a password.'),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password, optional'),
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
          child: const Text('Back up'),
        ),
      ],
    ),
  );
}
