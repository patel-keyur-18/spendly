import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The Mac window itself has no title bar: the page runs to its top edge. This
/// is what lets the top of the page be used like one (see
/// `macos/Runner/MainFlutterWindow.swift`).
abstract final class MacosWindow {
  static const channel = MethodChannel('spendly/window');

  static Future<void> _call(String method, [Object? arguments]) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) return;
    try {
      await channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Nothing to move in a test.
    }
  }

  /// Moves the window with the pointer, which is already down.
  static Future<void> drag() => _call('drag');

  /// Moves the window's three buttons to where a [folded] sidebar has room for
  /// them, or back.
  static Future<void> folded(bool folded) => _call('folded', folded);

  /// What a double click on a title bar does: zoom, or minimise if the user
  /// has set that.
  static Future<void> doubleClick() => _call('doubleClick');
}

/// Empty space that moves the window when dragged. Buttons on top of it still
/// get their own clicks.
class MacosDragArea extends StatelessWidget {
  const MacosDragArea({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onPanStart: (_) => MacosWindow.drag(),
    onDoubleTap: MacosWindow.doubleClick,
    child: child,
  );
}
