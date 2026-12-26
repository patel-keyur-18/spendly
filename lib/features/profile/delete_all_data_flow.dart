import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/ui/ui.dart';
import '../backup/backup_restore_screen.dart' show performManualBackup;
import '../settings/theme_mode_provider.dart';
import 'profile_provider.dart';

enum _BackupChoice { backUp, skip, cancel }

/// FR-58: "Delete all data" — gated behind a backup-first prompt so a user
/// can't lose data by accident. Moved here (from the old SettingsScreen) as
/// part of folding destructive reset into Profile's "Account actions".
Future<void> runDeleteAllDataFlow(BuildContext context, WidgetRef ref) async {
  final choice = await showUiDialog<_BackupChoice>(
    context,
    builder: (_) => const _BackupFirstDialog(),
  );
  if (choice == null || choice == _BackupChoice.cancel) return;
  if (!context.mounted) return;

  if (choice == _BackupChoice.backUp) {
    await performManualBackup(context, ref);
    if (!context.mounted) return;
  }

  final confirmed = await showUiDialog<bool>(
    context,
    builder: (_) => const ResetConfirmDialog(),
  );
  if (confirmed != true) return;

  await ref.read(databaseProvider).resetToDefaults();
  ref.invalidate(themeModeProvider);
  ref.invalidate(profileProvider);

  if (!context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('App has been reset')));
}

class _BackupFirstDialog extends StatelessWidget {
  const _BackupFirstDialog();

  @override
  Widget build(BuildContext context) {
    return UiDialogCard(
      icon: Icons.cloud_upload_rounded,
      title: 'Back up your data first?',
      message:
          "Deleting everything can't be undone. With a backup you can bring "
          'it back later.',
      actions: [
        UiDialogButton(
          label: 'Back up now',
          color: UiPalette.primaryDeep,
          onTap: () => Navigator.of(context).pop(_BackupChoice.backUp),
        ),
        UiDialogButton(
          label: 'Continue without backing up',
          onTap: () => Navigator.of(context).pop(_BackupChoice.skip),
        ),
        UiTextButton(
          label: 'Cancel',
          height: 44,
          onTap: () => Navigator.of(context).pop(_BackupChoice.cancel),
        ),
      ],
    );
  }
}

/// Type-to-confirm gate before the destructive reset — pops `true` only once
/// the typed text matches [_confirmWord].
class ResetConfirmDialog extends StatefulWidget {
  const ResetConfirmDialog({super.key});

  static const _confirmWord = 'DELETE';

  @override
  State<ResetConfirmDialog> createState() => _ResetConfirmDialogState();
}

class _ResetConfirmDialogState extends State<ResetConfirmDialog> {
  final _controller = TextEditingController();
  bool _matches = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return UiDialogCard(
      icon: Icons.delete_forever_rounded,
      color: uiDeleteColor,
      title: 'Delete all data?',
      message:
          'This erases every expense, income, account, goal, budget, event, '
          'category and setting on this phone. Backups are not affected.',
      actions: [
        UiDialogButton(
          label: 'Cancel',
          onTap: () => Navigator.of(context).pop(false),
        ),
        UiDialogButton(
          label: 'Delete all',
          color: uiDeleteColor,
          onTap: _matches ? () => Navigator.of(context).pop(true) : null,
        ),
      ],
      child: UiField(
        controller: _controller,
        label: 'Type ${ResetConfirmDialog._confirmWord} to confirm',
        capitalization: TextCapitalization.characters,
        onChanged: (v) =>
            setState(() => _matches = v == ResetConfirmDialog._confirmWord),
      ),
    );
  }
}
