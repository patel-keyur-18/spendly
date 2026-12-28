import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/ui/ui.dart';
import '../macos_tab.dart';

/// The menu bar at the top of the screen: about and quit, every page with a
/// number of its own, folding the sidebar, and the window's own commands.
class MacosMenuBar extends StatelessWidget {
  const MacosMenuBar({
    super.key,
    required this.child,
    this.onSelectTab,
    this.onFold,
    this.folded = false,
  });

  /// Null greys the pages out: nothing to see yet, or still locked.
  final ValueChanged<MacosTab>? onSelectTab;
  final VoidCallback? onFold;
  final bool folded;
  final Widget child;

  static const _numbers = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
  ];

  PlatformMenuItem _page(MacosTab tab, LogicalKeyboardKey key) =>
      PlatformMenuItem(
        label: tab.label,
        shortcut: SingleActivator(key, meta: true),
        onSelected: onSelectTab == null ? null : () => onSelectTab!(tab),
      );

  /// Opened with Flutter's own [showDialog] rather than [showUiDialog], and it
  /// has to stay that way: with Flutter 3.44.5 a Mac release can't be built
  /// unless something in the app uses it. The compiler otherwise keeps only
  /// half of Flutter's window code and stops with "Class with illegal cid".
  Future<void> _about(BuildContext context) => showDialog<void>(
    context: context,
    barrierColor: const Color(0x800A0818),
    builder: (context) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: UiDialogCard(
          icon: Icons.laptop_mac_rounded,
          title: 'Spendly for Mac',
          message:
              'A read-only copy of your iPhone. This Mac never changes your '
              'phone, and nothing goes online.',
          actions: [
            UiDialogButton(
              label: 'Got it',
              color: UiPalette.primaryDeep,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ),
  );

  /// The system's own commands, as a group. Nothing where it has none of
  /// them: only macOS does, and the tests run elsewhere.
  List<PlatformMenuItem> _own(List<PlatformProvidedMenuItemType> types) {
    final members = [
      for (final t in types)
        if (PlatformProvidedMenuItem.hasMenu(t))
          PlatformProvidedMenuItem(type: t),
    ];
    return [if (members.isNotEmpty) PlatformMenuItemGroup(members: members)];
  }

  @override
  Widget build(BuildContext context) => PlatformMenuBar(
    menus: [
      PlatformMenu(
        label: 'Spendly',
        menus: [
          PlatformMenuItem(
            label: 'About Spendly',
            onSelected: () => _about(context),
          ),
          PlatformMenuItemGroup(
            members: [_page(MacosTab.settings, LogicalKeyboardKey.comma)],
          ),
          ..._own(const [
            PlatformProvidedMenuItemType.hide,
            PlatformProvidedMenuItemType.hideOtherApplications,
          ]),
          ..._own(const [PlatformProvidedMenuItemType.quit]),
        ],
      ),
      PlatformMenu(
        label: 'View',
        menus: [
          PlatformMenuItemGroup(
            members: [
              for (final (i, key) in _numbers.indexed)
                _page(MacosTab.values[i], key),
            ],
          ),
          PlatformMenuItemGroup(
            members: [_page(MacosTab.sync, LogicalKeyboardKey.keyR)],
          ),
          PlatformMenuItemGroup(
            members: [
              PlatformMenuItem(
                label: folded ? 'Open Sidebar' : 'Fold Sidebar',
                shortcut: const SingleActivator(
                  LogicalKeyboardKey.keyS,
                  meta: true,
                  control: true,
                ),
                onSelected: onFold,
              ),
            ],
          ),
          ..._own(const [PlatformProvidedMenuItemType.toggleFullScreen]),
        ],
      ),
      PlatformMenu(
        label: 'Window',
        menus: _own(const [
          PlatformProvidedMenuItemType.minimizeWindow,
          PlatformProvidedMenuItemType.zoomWindow,
        ]),
      ),
    ],
    child: child,
  );
}
