import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/ui.dart';
import '../../../features/security/app_lock_provider.dart';
import '../../../features/settings/theme_mode_provider.dart';
import '../widgets/macos_page.dart';

/// How this Mac looks and whether it locks. Both are this Mac's own and are
/// kept through a sync; nothing about the data can be set here.
class MacosSettingsScreen extends ConsumerWidget {
  const MacosSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final mode = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    final locks = ref.watch(appLockEnabledProvider).value ?? false;
    final canLock = ref.watch(appLockSupportedProvider).value ?? false;
    return MacPage(
      title: 'Settings',
      builder: (context, room) => Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Rise(
                child: UiCard(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const MacHeading('Appearance'),
                      Row(
                        children: [
                          for (final (i, m) in ThemeMode.values.indexed) ...[
                            if (i > 0) const SizedBox(width: macGap),
                            Expanded(
                              child: _Look(
                                mode: m,
                                picked: m == mode,
                                onTap: () => ref
                                    .read(themeModeProvider.notifier)
                                    .setMode(m),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Rise(
                index: 1,
                child: UiCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  child: UiDivided(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: MacRow(
                              minHeight: 74,
                              leading: const UiIconBox(
                                Icons.lock_rounded,
                                UiPalette.primary,
                                size: 46,
                                radius: 16,
                              ),
                              title: 'App lock',
                              subtitle: canLock
                                  ? 'Asks for Touch ID or your Mac password'
                                  : 'Give this Mac a password first to use it',
                            ),
                          ),
                          const SizedBox(width: 12),
                          UiSwitch(
                            label: 'App lock',
                            value: locks,
                            onChanged: canLock
                                ? ref
                                      .read(appLockEnabledProvider.notifier)
                                      .setEnabled
                                : null,
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Expanded(
                            child: MacRow(
                              minHeight: 74,
                              leading: UiIconBox(
                                Icons.currency_rupee_rounded,
                                UiPalette.greenFill,
                                size: 46,
                                radius: 16,
                              ),
                              title: 'Currency',
                              subtitle: 'The same as on your iPhone',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Indian rupee',
                            style: inter(
                              14,
                              20,
                              weight: FontWeight.w600,
                              color: ui.text,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Rise(
                index: 2,
                child: UiCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                  child: Row(
                    children: [
                      const SpendlyLogo(size: 58, radius: 18),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Spendly for Mac',
                              style: inter(
                                15,
                                20,
                                weight: FontWeight.w600,
                                color: ui.text,
                              ),
                            ),
                            Text(
                              'A read-only copy of your iPhone. This Mac never '
                              'changes your phone, and nothing goes online.',
                              style: inter(14, 20, color: ui.dim),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One appearance, as a tiny window in it.
class _Look extends StatelessWidget {
  const _Look({required this.mode, required this.picked, required this.onTap});

  final ThemeMode mode;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final name = switch (mode) {
      ThemeMode.system => 'Match this Mac',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };
    return Squash(
      onTap: onTap,
      label: name,
      selected: picked,
      focusRadius: 24,
      sx: 0.97,
      sy: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
        decoration: BoxDecoration(
          color: picked ? ui.fill : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: picked
              ? Border.all(color: UiPalette.primary, width: 2.5)
              : null,
        ),
        child: Column(
          children: [
            Container(
              height: 128,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ui.line),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Tiny(
                    mode == ThemeMode.dark ? UiPalette.dark : UiPalette.light,
                  ),
                  if (mode == ThemeMode.system)
                    const ClipPath(
                      clipper: _RightHalf(),
                      child: _Tiny(UiPalette.dark),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              name,
              style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
            ),
          ],
        ),
      ),
    );
  }
}

class _RightHalf extends CustomClipper<Path> {
  const _RightHalf();

  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width * 0.56, 0)
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height)
    ..lineTo(s.width * 0.44, s.height)
    ..close();

  @override
  bool shouldReclip(_RightHalf old) => false;
}

class _Tiny extends StatelessWidget {
  const _Tiny(this.look);

  final UiPalette look;

  @override
  Widget build(BuildContext context) {
    Widget box(Color c) => DecoratedBox(
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(11),
      ),
      child: const SizedBox.expand(),
    );
    return ColoredBox(
      color: look.bg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
        child: Row(
          children: [
            SizedBox(width: 38, child: box(look.nav)),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Column(
                  children: [
                    SizedBox(
                      height: 38,
                      child: Row(
                        children: [
                          Expanded(flex: 88, child: box(UiPalette.primaryDeep)),
                          const SizedBox(width: 8),
                          Expanded(flex: 70, child: box(look.card)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(child: box(look.card)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
