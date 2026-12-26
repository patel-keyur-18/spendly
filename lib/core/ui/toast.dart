import 'package:flutter/material.dart';

import 'motion.dart';
import 'ui_theme.dart';

/// A short message above everything else — including an open sheet, where a
/// SnackBar would sit hidden underneath. For "Enter a name" and the like.
void showUiToast(BuildContext context, String message) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _current?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Toast(
      message: message,
      onDone: () {
        if (_current == entry) _current = null;
        entry.remove();
      },
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

OverlayEntry? _current;

class _Toast extends StatefulWidget {
  const _Toast({required this.message, required this.onDone});

  final String message;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  // One controller for the whole life of the message, so nothing is left
  // ticking if the screen under it goes away.
  late final AnimationController _c =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2800),
        )
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) widget.onDone();
        })
        ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: 20,
    right: 20,
    top: MediaQuery.viewPaddingOf(context).top + 12,
    child: IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final into = (_c.value / 0.2).clamp(0.0, 1.0);
          final out = ((_c.value - 0.92) / 0.08).clamp(0.0, 1.0);
          final t = context.calm ? 1.0 : SpringCurve.settle.transform(into);
          return Opacity(
            opacity: (into * 3).clamp(0.0, 1.0) * (1 - out),
            child: Transform.translate(
              offset: Offset(0, -28 * (1 - t)),
              child: child,
            ),
          );
        },
        child: Center(
          child: Semantics(
            liveRegion: true,
            child: Material(
              color: context.ui.isDark ? context.ui.pill : UiPalette.navPlum,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: inter(
                    14,
                    20,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
