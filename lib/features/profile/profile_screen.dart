import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/ui.dart';
import '../accounts/accounts_screen.dart';
import '../backup/backup_restore_screen.dart';
import '../expenses/recurring_screen.dart';
import '../goals/goals_screen.dart';
import '../insights/insights_screen.dart';
import '../ledger/income_screen.dart';
import '../recap/monthly_recap_screen.dart';
import '../reports/monthly_report_screen.dart';
import '../reports/past_month_picker_sheet.dart';
import '../security/app_lock_provider.dart';
import '../settings/theme_mode_provider.dart';
import 'avatar.dart';
import 'avatar_picker_screen.dart';
import 'delete_all_data_flow.dart';
import 'edit_profile_screen.dart';
import 'lifetime_stats.dart';
import 'profile_provider.dart';

/// Profile (FR-51, FR-57), the fourth main tab: who you are, lifetime stats,
/// and the way into everything that isn't a tab of its own — accounts,
/// recurring, income, recap, goals, insights — plus theme, backup, app lock
/// and the backup-gated Delete-all-data action.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(profileProvider);
    final profile = async.value;
    if (profile == null) {
      return UiStatePage(
        title: 'Profile',
        back: false,
        child: async.hasError
            ? UiError(
                message: "Couldn't load your profile.",
                onRetry: () => ref.invalidate(profileProvider),
              )
            : const UiLoading(),
      );
    }

    final stats = ref.watch(lifetimeStatsProvider).value ?? LifetimeStats.zero;
    final mode = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    void open(Widget screen) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    final now = DateTime.now();
    final tiles = <(IconData, String, Color, Widget Function())>[
      (
        Icons.account_balance_wallet_rounded,
        'Accounts',
        UiPalette.primary,
        () => const AccountsScreen(),
      ),
      (
        Icons.repeat_rounded,
        'Recurring',
        UiPalette.amberFill,
        () => const RecurringScreen(),
      ),
      (
        Icons.savings_rounded,
        'Income',
        UiPalette.greenFill,
        () => const IncomeScreen(),
      ),
      (
        Icons.celebration_rounded,
        'Monthly recap',
        UiPalette.pink,
        () => MonthlyRecapScreen(month: DateTime(now.year, now.month - 1)),
      ),
      (
        Icons.flag_rounded,
        'Savings goals',
        const Color(0xFF14B8A6),
        () => const GoalsScreen(),
      ),
      (
        Icons.insights_rounded,
        'Insights',
        const Color(0xFFA855F7),
        () => const InsightsScreen(),
      ),
    ];
    Widget pair(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
    );
    Widget tile(int i) {
      final (icon, label, color, screen) = tiles[i];
      return Rise(
        index: i + 2,
        child: _Tile(
          icon: icon,
          label: label,
          color: color,
          onTap: (card) => pushGrowing<void>(
            card,
            page: (_) => screen(),
            color: tint(color, 16),
            radius: 28,
          ),
        ),
      );
    }

    return UiLightStatusBar(
      child: Scaffold(
        body: Chain(
          child: ListView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.only(
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _Header(
                profile: profile,
                months: stats.monthsTracked,
                stats: [
                  (stats.monthsTracked, 'month'),
                  (stats.expensesLogged, 'expense'),
                  (stats.categoriesUsed, 'categor'),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: uiGutter),
                child: Column(
                  children: [
                    for (var i = 0; i < tiles.length; i += 2) ...[
                      const SizedBox(height: 12),
                      pair(tile(i), tile(i + 1)),
                    ],
                    const SizedBox(height: 12),
                    Rise(
                      index: 8,
                      child: UiCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 2,
                        ),
                        child: UiDivided(
                          children: [
                            _MenuRow(
                              icon: Icons.dark_mode_rounded,
                              color: UiPalette.primaryDeep,
                              title: 'Theme',
                              value: _themeLabel(mode),
                              onTap: () => _pickTheme(context, ref, mode),
                            ),
                            _MenuRow(
                              icon: Icons.cloud_rounded,
                              color: const Color(0xFF0EA5E9),
                              title: 'Backup and restore',
                              onTap: () => open(const BackupRestoreScreen()),
                            ),
                            _MenuRow(
                              icon: Icons.download_rounded,
                              color: const Color(0xFF64748B),
                              title: 'Export a past month',
                              onTap: () async {
                                final picked = await showPastMonthPickerSheet(
                                  context,
                                );
                                if (picked != null && context.mounted) {
                                  open(MonthlyReportScreen(month: picked));
                                }
                              },
                            ),
                            const _AppLockRow(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Rise(
                      index: 9,
                      child: UiTextButton(
                        label: 'Delete all data',
                        color: context.ui.red,
                        height: 56,
                        onTap: () => runDeleteAllDataFlow(context, ref),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _themeLabel(ThemeMode m) => switch (m) {
    ThemeMode.system => 'Auto',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  void _pickTheme(BuildContext context, WidgetRef ref, ThemeMode current) =>
      showUiSheet<void>(
        context,
        title: 'Theme',
        builder: (sheet) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (mode, icon, subtitle) in const [
              (
                ThemeMode.system,
                Icons.brightness_auto_rounded,
                'Follows your phone',
              ),
              (ThemeMode.light, Icons.light_mode_rounded, null),
              (ThemeMode.dark, Icons.dark_mode_rounded, null),
            ])
              UiOption(
                icon: icon,
                title: _themeLabel(mode),
                subtitle: subtitle,
                selected: mode == current,
                onTap: () {
                  ref.read(themeModeProvider.notifier).setMode(mode);
                  Navigator.of(sheet).pop();
                },
              ),
          ],
        ),
      );
}

/// Name and photo on the brand gradient, with three figures overlapping its
/// lower edge.
class _Header extends StatelessWidget {
  const _Header({
    required this.profile,
    required this.months,
    required this.stats,
  });

  final Profile profile;
  final int months;
  final List<(int, String)> stats;

  static String _plural(int n, String word) => word == 'categor'
      ? (n == 1 ? 'category' : 'categories')
      : (n == 1 ? word : '${word}s');

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    void open(Widget screen) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    return Stack(
      children: [
        Positioned.fill(
          bottom: 26,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: UiGradients.hero,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(38)),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            uiGutter,
            28 + MediaQuery.paddingOf(context).top,
            uiGutter,
            0,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Squash(
                      onTap: () => open(const AvatarPickerScreen()),
                      label: 'Change photo',
                      sx: 0.92,
                      sy: 0.9,
                      child: UiAvatar(
                        profile: profile,
                        size: 76,
                        radius: 28,
                        fontSize: 30,
                        background: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: sora(26, 34, color: Colors.white),
                          ),
                          Text(
                            months == 0
                                ? 'New to Spendly'
                                : '$months ${_plural(months, 'month')} with '
                                      'Spendly',
                            style: inter(14, 20, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    UiIconButton(
                      icon: Icons.edit_rounded,
                      label: 'Edit profile',
                      background: const Color(0x33FFFFFF),
                      color: Colors.white,
                      onTap: () => open(const EditProfileScreen()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  for (final (i, (n, word)) in stats.indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Rise(
                        index: i,
                        child: UiCard(
                          radius: 24,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 14,
                          ),
                          child: Column(
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: RollingText(
                                  '$n',
                                  style: sora(23, 30, color: ui.text),
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _plural(n, word),
                                  style: inter(13, 18, color: ui.dim),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;

  /// Given the tile's own context, for its page to grow out of.
  final void Function(BuildContext card) onTap;

  @override
  Widget build(BuildContext context) => Builder(
    builder: (card) => Squash(
      onTap: () => onTap(card),
      label: label,
      sx: 0.94,
      sy: 0.89,
      child: Container(
        constraints: const BoxConstraints(minHeight: 118),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tint(color, 16),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 30, color: context.ui.icon(color)),
            const SizedBox(height: 35),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: inter(
                  15,
                  21,
                  weight: FontWeight.w600,
                  color: context.ui.text,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      label: value == null ? title : '$title, $value',
      sx: 0.98,
      sy: 0.93,
      child: _row(
        ui,
        icon,
        color,
        title,
        trailing: [
          if (value != null) ...[
            Text(value!, style: inter(13, 18, color: ui.dim)),
            const SizedBox(width: 12),
          ],
          Icon(Icons.chevron_right_rounded, size: 22, color: ui.dim),
        ],
      ),
    );
  }
}

Widget _row(
  UiPalette ui,
  IconData icon,
  Color color,
  String title, {
  String? subtitle,
  required List<Widget> trailing,
}) => ConstrainedBox(
  constraints: const BoxConstraints(minHeight: 60),
  child: Row(
    children: [
      UiIconBox(icon, color, size: 40),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: inter(15, 21, weight: FontWeight.w500, color: ui.text),
            ),
            if (subtitle != null)
              Text(subtitle, style: inter(13, 18, color: ui.dim)),
          ],
        ),
      ),
      const SizedBox(width: 8),
      ...trailing,
    ],
  ),
);

/// App lock switch. Disabled with an explanation on a device with no
/// biometric enrolment and no PIN or passcode, since turning it on there
/// would lock the user out with no way back in.
class _AppLockRow extends ConsumerWidget {
  const _AppLockRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(appLockEnabledProvider).value ?? false;
    final supported = ref.watch(appLockSupportedProvider).value;
    return _row(
      context.ui,
      Icons.lock_rounded,
      UiPalette.primaryDeep,
      'App lock',
      subtitle: supported == false
          ? 'Set a PIN or fingerprint on your phone to use this'
          : null,
      trailing: [
        UiSwitch(
          value: enabled,
          label: 'App lock',
          onChanged: supported == true
              ? (v) => ref.read(appLockEnabledProvider.notifier).setEnabled(v)
              : null,
        ),
      ],
    );
  }
}
