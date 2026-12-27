import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../features/backup/backup_format.dart';
import '../../features/backup/backup_import.dart';
import '../../features/backup/backup_providers.dart';
import '../../features/profile/profile_provider.dart';
import 'macos_state.dart';

/// Where bringing a backup over has got to.
sealed class SyncStep {
  const SyncStep();
}

/// Waiting for a file. [problem] says why the last one didn't work.
class SyncIdle extends SyncStep {
  const SyncIdle({this.problem});
  final String? problem;
}

/// Reading a file, or replacing the copy with it.
class SyncBusy extends SyncStep {
  const SyncBusy(this.what);
  final String what;
}

/// The file is locked. [wrong] once a password has been tried.
class SyncLocked extends SyncStep {
  const SyncLocked(this.path, {this.wrong = false, this.opening = false});
  final String path;
  final bool wrong;
  final bool opening;
}

/// Read and checked, but nothing on this Mac has changed yet.
class SyncReady extends SyncStep {
  const SyncReady(this.preview, this.path, {this.problem});
  final BackupPreview preview;
  final String path;
  final String? problem;
}

class SyncDone extends SyncStep {
  const SyncDone(this.preview);
  final BackupPreview preview;
}

/// Asks for a backup file. Its own provider so tests can hand one over.
final pickBackupProvider = Provider<Future<String?> Function()>(
  (ref) => () async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'spendly'],
    );
    return picked?.files.single.path;
  },
);

/// Takes in a backup from the iPhone. The only thing in the Mac app that
/// writes to its database, through the same reading, checking and replacing
/// as the phone's own Restore.
class SyncNotifier extends Notifier<SyncStep> {
  @override
  SyncStep build() => const SyncIdle();

  Future<void> choose() async {
    if (state is SyncBusy) return;
    final path = await ref.read(pickBackupProvider)();
    if (path != null) await open(path);
  }

  Future<void> open(String path, {String? password}) async {
    state = password == null
        ? const SyncBusy('Reading the file')
        : SyncLocked(path, opening: true);
    try {
      state = SyncReady(await loadAndValidate(path, password: password), path);
    } on BackupPasswordRequiredException {
      state = SyncLocked(path, wrong: password != null);
    } on BackupWrongPasswordException {
      state = SyncLocked(path, wrong: true);
    } on BackupCorruptException {
      state = const SyncIdle(
        problem:
            "That file isn't a Spendly backup, or it was damaged on the way. "
            'Try sharing it again.',
      );
    } on BackupVersionTooNewException {
      state = const SyncIdle(
        problem:
            'That backup is from a newer Spendly than this one. Update '
            'Spendly on this Mac first.',
      );
    } catch (_) {
      state = const SyncIdle(problem: "That file couldn't be opened.");
    }
  }

  void forget() => state = const SyncIdle();

  /// This Mac's own choices. Replacing the copy empties the settings table
  /// and fills it with the phone's, so these are put back afterwards.
  static const _ownKeys = [
    SettingsRepository.themeModeKey,
    SettingsRepository.appLockEnabledKey,
    SidebarFoldedNotifier.key,
  ];

  Future<void> replace() async {
    final step = state;
    if (step is! SyncReady) return;
    state = const SyncBusy('Bringing it over');
    final settings = ref.read(settingsRepositoryProvider);
    try {
      final own = {for (final k in _ownKeys) k: await settings.get(k)};
      await executeRestore(
        step.preview.payload,
        RestoreMode.replace,
        ref.read(backupRepositoryProvider),
      );
      for (final MapEntry(:key, :value) in own.entries) {
        await settings.set(key, value);
      }
      await settings.set(macosLastSyncKey, DateTime.now().toIso8601String());
      // Neither follows the settings table by itself.
      ref
        ..invalidate(lastSyncedProvider)
        ..invalidate(profileProvider);
      state = SyncDone(step.preview);
    } catch (e) {
      debugPrint('Sync failed: $e');
      state = SyncReady(
        step.preview,
        step.path,
        problem: "That didn't work, so nothing on this Mac has changed.",
      );
    }
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncStep>(SyncNotifier.new);
