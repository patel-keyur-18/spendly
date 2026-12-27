import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/ui/ui.dart';
import '../../features/security/app_lock_provider.dart';
import '../../features/settings/theme_mode_provider.dart';
import 'macos_database.dart';
import 'macos_shell.dart';
import 'macos_state.dart';
import 'macos_sync.dart';
import 'macos_tab.dart';
import 'screens/macos_first_screen.dart';
import 'screens/macos_lock_screen.dart';
import 'screens/macos_sync_screen.dart' show SyncPasswordAsker;
import 'widgets/macos_menu_bar.dart';

/// Root widget for the read-only macOS build.
///
/// Deliberately separate from [SpendlyApp] (`lib/app.dart`) rather than
/// reusing it behind a flag — that widget wires `home_widget`, local
/// notifications and other mobile-only plugins that have no macOS
/// implementation and would throw if touched here. The macOS build gets its
/// own shell, its own screens, and never calls into mobile-only code.
///
/// [databaseProvider] is overridden with a Mac-only database (its own file
/// under Application Support, see `macos_database.dart`) — every other
/// provider in the app (categories, budgets, accounts, backup, …) is reused
/// completely unmodified and simply reads through to that database.
///
/// Uses `overrideWith` (a provider-creation callback Riverpod calls exactly
/// once per container), not `overrideWithValue` — the latter took
/// `openMacosDatabase()` as a plain expression inside `build()`, which
/// constructed a brand new `AppDatabase`/`LazyDatabase` every time this
/// widget rebuilt (any hot reload) and never registered disposal for the
/// old one, producing drift's "AppDatabase created multiple times" warning
/// and a leaked connection. `overrideWith` is the same pattern
/// `databaseProvider`'s own definition already uses in
/// `core/db/providers.dart`.
class MacosSpendlyApp extends StatelessWidget {
  const MacosSpendlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) {
          final db = openMacosDatabase();
          ref.onDispose(db.close);
          return db;
        }),
      ],
      child: const MacosWindowApp(),
    );
  }
}

/// The app itself, in the same theme as the phone's. Apart from the database
/// above, so tests can bring their own.
class MacosWindowApp extends ConsumerWidget {
  const MacosWindowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    title: 'Spendly',
    debugShowCheckedModeBanner: false,
    theme: uiTheme(Brightness.light),
    darkTheme: uiTheme(Brightness.dark),
    themeMode: ref.watch(themeModeProvider).value ?? ThemeMode.system,
    builder: (context, child) => AnimatedTheme(
      data: Theme.of(context),
      duration: const Duration(milliseconds: 400),
      curve: Curves.ease,
      child: UiDesktop(child: child!),
    ),
    home: const _Gate(),
  );
}

/// What the window opens on: the lock, the first launch, or the app.
///
/// App lock is a setting of this Mac's own (see `macos_sync.dart`), so it is
/// on or off here whatever the iPhone does.
class _Gate extends ConsumerStatefulWidget {
  const _Gate();

  @override
  ConsumerState<_Gate> createState() => _GateState();
}

class _GateState extends ConsumerState<_Gate> {
  final _shell = GlobalKey<MacosShellState>();

  @override
  Widget build(BuildContext context) {
    final lock = ref.watch(appLockEnabledProvider);
    final folded = ref.watch(sidebarFoldedProvider);
    final never = ref.watch(neverSyncedProvider);
    final step = ref.watch(syncProvider);

    final Widget page;
    if (lock.isLoading || folded.isLoading || never == null) {
      // Nothing of the data may show before it is known whether to lock, and
      // the sidebar shouldn't be seen folding by itself.
      page = const Scaffold();
    } else if (lock.value == true && !ref.watch(appUnlockedProvider)) {
      page = const MacosLockScreen();
    } else if (never && step is! SyncReady && step is! SyncDone) {
      page = const SyncPasswordAsker(child: MacosFirstScreen());
    } else {
      page = SyncPasswordAsker(
        child: MacosShell(
          key: _shell,
          // Straight to the file that was just chosen.
          initial: never ? MacosTab.sync : MacosTab.home,
        ),
      );
    }
    final inside = page is SyncPasswordAsker && page.child is MacosShell;
    // One menu bar over all of them: macOS has a single one, and it can't be
    // handed from one page to the next.
    return MacosMenuBar(
      onSelectTab: inside ? (tab) => _shell.currentState?.select(tab) : null,
      onFold: inside ? ref.read(sidebarFoldedProvider.notifier).toggle : null,
      folded: folded.value ?? false,
      child: page,
    );
  }
}
