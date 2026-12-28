import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/ui/ui.dart';
import '../../../features/backup/backup_import.dart';
import '../macos_nav.dart';
import '../macos_sidebar.dart' show clock, syncedOn;
import '../macos_state.dart';
import '../macos_sync.dart';
import '../macos_tab.dart';
import '../widgets/macos_page.dart';

/// Brings a backup over from the iPhone: choose it, see what is in it, then
/// replace this Mac's copy with it. The work is done by [SyncNotifier].
class MacosSyncScreen extends ConsumerWidget {
  const MacosSyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = ref.watch(syncProvider);
    return MacPage(
      title: 'Sync from iPhone',
      trailing: const MacAside('Your iPhone is never changed'),
      builder: (context, room) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 125,
            child: AnimatedSize(
              duration: context.calm
                  ? Duration.zero
                  : const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: KeyedSubtree(
                // A new step comes in by itself, as a page would.
                key: ValueKey(_kind(step)),
                child: Chain(
                  child: Rise(
                    child: switch (step) {
                      SyncReady() => _Ready(step),
                      SyncDone(:final preview) => _Done(preview),
                      SyncIdle(:final problem) => _Choose(problem: problem),
                      SyncBusy(:final what) => _Choose(busy: what),
                      SyncLocked() => const _Choose(),
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(flex: 100, child: Rise(index: 2, child: _Steps())),
        ],
      ),
    );
  }

  /// Steps drawn on the same card share a kind.
  static Object _kind(SyncStep step) => switch (step) {
    SyncReady() => 'ready',
    SyncDone() => 'done',
    _ => 'choose',
  };
}

/// Asks for the password while a file needs one. Sits above every page, since
/// a file can be chosen from the first launch too.
class SyncPasswordAsker extends ConsumerStatefulWidget {
  const SyncPasswordAsker({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SyncPasswordAsker> createState() => _SyncPasswordAskerState();
}

class _SyncPasswordAskerState extends ConsumerState<SyncPasswordAsker> {
  bool _asking = false;

  Future<void> _ask() async {
    if (_asking) return;
    _asking = true;
    await showUiDialog<void>(context, builder: (_) => const _Password());
    _asking = false;
    if (!mounted) return;
    // Closed without an answer.
    if (ref.read(syncProvider) is SyncLocked) {
      ref.read(syncProvider.notifier).forget();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(syncProvider, (_, step) {
      if (step is SyncLocked) _ask();
    });
    return widget.child;
  }
}

class _Password extends ConsumerStatefulWidget {
  const _Password();

  @override
  ConsumerState<_Password> createState() => _PasswordState();
}

class _PasswordState extends ConsumerState<_Password> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _open() {
    final step = ref.read(syncProvider);
    if (step is! SyncLocked || step.opening || _text.text.isEmpty) return;
    ref.read(syncProvider.notifier).open(step.path, password: _text.text);
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    ref.listen(syncProvider, (_, step) {
      // Opened, or it turned out not to be readable at all.
      if (step is! SyncLocked && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    });
    final step = ref.watch(syncProvider);
    final opening = step is SyncLocked && step.opening;
    final wrong = step is SyncLocked && step.wrong;
    return UiDialogCard(
      icon: Icons.lock_rounded,
      title: 'This backup has a password',
      message: 'The one you chose on your iPhone.',
      actions: [
        UiDialogButton(
          label: 'Cancel',
          onTap: () => Navigator.of(context).pop(),
        ),
        UiDialogButton(
          label: opening ? 'Opening' : 'Open it',
          color: UiPalette.primaryDeep,
          onTap: opening ? null : _open,
        ),
      ],
      child: Column(
        children: [
          TextField(
            controller: _text,
            autofocus: true,
            obscureText: true,
            textAlign: TextAlign.center,
            // Keeps the keyboard here for another try.
            onEditingComplete: _open,
            style: inter(16, 22, color: ui.text),
            decoration: InputDecoration(
              hintText: 'Password',
              hintStyle: inter(16, 22, color: ui.dim),
            ),
          ),
          if (wrong)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'That isn’t it. Try again.',
                  style: inter(13, 18, color: ui.red),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The large round picture of a step.
class _Bubble extends StatelessWidget {
  const _Bubble(this.icon, {required this.ring, required this.color});

  final IconData icon;
  final Color ring;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 170,
    height: 170,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: ring, width: 14),
    ),
    child: Icon(icon, size: 72, color: color),
  );
}

/// Picture, heading, a line about it and a button.
class _Card extends StatelessWidget {
  const _Card({
    required this.picture,
    required this.title,
    required this.message,
    required this.action,
    this.under,
  });

  final Widget picture;
  final String title;
  final String message;
  final Widget action;
  final Widget? under;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiCard(
      padding: const EdgeInsets.fromLTRB(40, 48, 40, 40),
      child: Column(
        children: [
          picture,
          const SizedBox(height: 26),
          Text(
            title,
            textAlign: TextAlign.center,
            style: sora(26, 34, color: ui.text),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: inter(15, 22, color: ui.dim),
            ),
          ),
          const SizedBox(height: 26),
          action,
          if (under != null) ...[const SizedBox(height: 22), under!],
        ],
      ),
    );
  }
}

class _Choose extends ConsumerWidget {
  const _Choose({this.problem, this.busy});

  final String? problem;
  final String? busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final at = ref.watch(lastSyncedProvider).value;
    return _Card(
      picture: _Bubble(
        Icons.phone_iphone_rounded,
        ring: tint(UiPalette.primary, 22),
        color: ui.primaryText,
      ),
      title: 'Bring over your latest',
      message:
          'Choose the backup you shared from your iPhone. This Mac then shows '
          'exactly what your phone does.',
      action: SizedBox(
        width: 200,
        child: UiCta(
          label: busy ?? 'Choose file',
          height: 48,
          radius: 17,
          onTap: busy != null ? null : ref.read(syncProvider.notifier).choose,
        ),
      ),
      under: problem == null
          ? Text(
              at == null ? 'Not synced yet' : 'Last synced ${syncedOn(at)}',
              style: inter(13, 18, color: ui.dim),
            )
          : SyncProblem(problem!),
    );
  }
}

/// What went wrong, in red on its own tint.
class SyncProblem extends StatelessWidget {
  const SyncProblem(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: tint(UiPalette.redFill, 13),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(text, style: inter(14, 20, color: context.ui.red)),
    ),
  );
}

class _Ready extends ConsumerWidget {
  const _Ready(this.step);

  final SyncReady step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final p = step.preview;
    final parts = step.path.split(Platform.pathSeparator);
    final folder = parts.length > 1 ? parts[parts.length - 2] : '';
    final sync = ref.read(syncProvider.notifier);
    return UiCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const UiIconBox(
                Icons.description_rounded,
                UiPalette.primary,
                size: 58,
                radius: 20,
                solid: true,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(
                        16,
                        20,
                        weight: FontWeight.w600,
                        color: ui.text,
                      ),
                    ),
                    Text(
                      [
                        if (folder.isNotEmpty) 'In $folder',
                        sizeLabel(p.fileSizeBytes),
                      ].join(', '),
                      style: inter(13, 18, color: ui.dim),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: UiDivided(
              children: [
                MacFact('Backed up on', _when(p.exportedAt), minHeight: 52),
                MacFact('Expenses', _count(p.expenseCount), minHeight: 52),
                MacFact('Categories', _count(p.categoryCount), minHeight: 52),
              ],
            ),
          ),
          if (step.problem != null)
            SyncProblem(step.problem!)
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: tint(UiPalette.amberFill, 15),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'The copy on this Mac is replaced by this file. Your iPhone '
                'stays as it is.',
                style: inter(14, 20, color: ui.text),
              ),
            ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                flex: 10,
                child: UiButton(
                  label: 'Not this one',
                  display: true,
                  height: 48,
                  radius: 17,
                  onTap: sync.forget,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 16,
                child: UiCta(
                  label: 'Sync now',
                  height: 48,
                  radius: 17,
                  onTap: sync.replace,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _when(DateTime d) => '${DateFormat('d MMMM y').format(d)}, ${clock(d)}';

String _count(int n) => NumberFormat.decimalPattern('en_IN').format(n);

/// "180 KB".
String sizeLabel(int bytes) => bytes < 1024
    ? '$bytes bytes'
    : bytes < 1024 * 1024
    ? '${(bytes / 1024).round()} KB'
    : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

class _Done extends ConsumerWidget {
  const _Done(this.preview);

  final BackupPreview preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = preview;
    final n = p.expenseCount;
    return _Card(
      picture: _Bubble(
        Icons.check_rounded,
        ring: UiPalette.greenFill,
        color: context.ui.green,
      ),
      title: 'You’re up to date',
      message:
          '${_count(n)} ${n == 1 ? 'expense' : 'expenses'} from '
          '${DateFormat('d MMMM').format(p.exportedAt)}, '
          '${clock(p.exportedAt)} are on this Mac now.',
      action: SizedBox(
        width: 220,
        child: UiCta(
          label: 'See your money',
          height: 48,
          radius: 17,
          onTap: () {
            MacosNav.of(context).goTo(MacosTab.home);
            // Ready for the next one when this page is opened again.
            ref.read(syncProvider.notifier).forget();
          },
        ),
      ),
    );
  }
}

/// How to get a backup from the iPhone onto this Mac.
const syncSteps = [
  (
    icon: Icons.ios_share_rounded,
    title: 'Share a backup',
    text: 'Profile, then Backup and restore. Share the file with AirDrop.',
  ),
  (
    icon: Icons.laptop_mac_rounded,
    title: 'Accept it on this Mac',
    text: 'It lands in your Downloads folder.',
  ),
  (
    icon: Icons.sync_rounded,
    title: 'Choose it here',
    text: 'You see what is in it before anything changes.',
  ),
];

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const MacHeading('From your iPhone'),
          for (final (i, s) in syncSteps.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiIconBox(s.icon, UiPalette.primary, size: 46, radius: 16),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ${s.title}',
                          style: inter(
                            15,
                            20,
                            weight: FontWeight.w600,
                            color: ui.text,
                          ),
                        ),
                        Text(s.text, style: inter(14, 20, color: ui.dim)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
