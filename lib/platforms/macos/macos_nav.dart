import 'package:flutter/material.dart';

import 'macos_tab.dart';

/// Whether the page this is on is the one being shown. The others stay built;
/// anything on them that moves for ever should rest.
class MacosShowing extends InheritedWidget {
  const MacosShowing({super.key, required this.showing, required super.child});

  final bool showing;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MacosShowing>()?.showing ??
      true;

  @override
  bool updateShouldNotify(MacosShowing old) => old.showing != showing;
}

/// Lets any screen move around the app without threading callbacks through
/// every constructor. [MacosShell] is the only one that provides it.
class MacosNav extends InheritedWidget {
  const MacosNav({
    super.key,
    required this.goTo,
    required this.grow,
    required super.child,
  });

  /// Goes to [tab] as the sidebar would, or out of the tile it was opened
  /// from when [card] and its [color] are given.
  final void Function(MacosTab tab, {BuildContext? card, Color? color}) goTo;

  /// Lets [card]'s own colour grow until it fills the page, then shows
  /// whatever [then] changes underneath it.
  final void Function(BuildContext card, Color color, VoidCallback then) grow;

  static MacosNav of(BuildContext context) {
    final nav = context.getInheritedWidgetOfExactType<MacosNav>();
    assert(nav != null, 'MacosNav.of() called outside MacosShell');
    return nav!;
  }

  @override
  bool updateShouldNotify(MacosNav oldWidget) => false;
}
