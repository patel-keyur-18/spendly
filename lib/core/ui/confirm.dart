import 'package:flutter/material.dart';

import 'motion.dart';
import 'surfaces.dart';
import 'ui_theme.dart';

/// The thing a question is about, shown inside it.
typedef UiConfirmItem = ({
  Widget leading,
  String title,
  String subtitle,
  String? amount,
});

/// Asks before anything big. True only when confirmed.
///
/// [action] is the verb on the coloured button and [keep] the way out.
/// [tick] turns the icon into a green tick before closing; leave it off when
/// nothing was done as such (discarding a form, say).
Future<bool> confirmUi(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String action,
  Color color = UiPalette.primaryDeep,
  String keep = 'Keep it',
  UiConfirmItem? item,
  bool tick = true,
}) async =>
    await showUiDialog<bool>(
      context,
      builder: (_) => _Confirm(
        icon: icon,
        color: color,
        title: title,
        message: message,
        action: action,
        keep: keep,
        item: item,
        tick: tick,
      ),
    ) ??
    false;

/// The red used for deleting.
const uiDeleteColor = Color(0xFFE11D48);

/// [confirmUi] for deleting something.
Future<bool> confirmUiDelete(
  BuildContext context, {
  required String title,
  required String message,
  String action = 'Delete',
  UiConfirmItem? item,
}) => confirmUi(
  context,
  icon: Icons.delete_rounded,
  color: uiDeleteColor,
  title: title,
  message: message,
  action: action,
  item: item,
);

/// Something to know, with one button.
Future<void> showUiNotice(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  Color color = UiPalette.primaryDeep,
  String action = 'Got it',
}) => showUiDialog<void>(
  context,
  builder: (dialog) => UiDialogCard(
    icon: icon,
    color: color,
    title: title,
    message: message,
    actions: [
      UiDialogButton(
        label: action,
        color: color,
        onTap: () => Navigator.of(dialog).pop(),
      ),
    ],
  ),
);

/// Opens [builder]'s card over a dimmed screen: it springs up to size, and
/// shrinks away quicker than it came.
Future<T?> showUiDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Close',
  barrierColor: const Color(0x800A0818),
  transitionDuration: context.calm
      ? Duration.zero
      : const Duration(milliseconds: 560),
  pageBuilder: (context, _, _) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        // Lifts clear of the keyboard when the card has a field in it.
        padding: EdgeInsets.fromLTRB(
          24,
          16,
          24,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Builder(builder: builder),
        ),
      ),
    ),
  ),
  transitionBuilder: (context, animation, _, child) {
    final closing = animation.status == AnimationStatus.reverse;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = closing
            // The last stretch only: 560 ms would drag on the way out.
            ? Curves.easeIn.transform(
                ((animation.value - 0.6) / 0.4).clamp(0.0, 1.0),
              )
            : SpringCurve.settle.transform(animation.value);
        return Opacity(
          opacity: (closing ? t : animation.value * 4).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - t)),
            child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
          ),
        );
      },
    );
  },
);

/// The card itself: icon, question, whatever [child] adds, and buttons side
/// by side (stacked when there are more than two).
class UiDialogCard extends StatelessWidget {
  const UiDialogCard({
    super.key,
    required this.icon,
    required this.title,
    required this.actions,
    this.message,
    this.child,
    this.color = UiPalette.primaryDeep,
    this.done = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? message;
  final Widget? child;
  final List<Widget> actions;

  /// Swaps the icon for a green tick.
  final bool done;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      label: title,
      explicitChildNodes: true,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
          decoration: BoxDecoration(
            color: ui.card,
            borderRadius: BorderRadius.circular(34),
            border: ui.cardBorder,
            boxShadow: [
              cssShadow(const Offset(0, 24), 60, const Color(0x52141032)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DropIn(
                child: _Badge(icon: icon, color: color, done: done),
              ),
              const SizedBox(height: 16),
              Rise(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: sora(21, 28, weight: FontWeight.w600, color: ui.text),
                ),
              ),
              if (message != null) ...[
                const SizedBox(height: 8),
                Rise(
                  index: 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: inter(15, 22, color: ui.dim),
                    ),
                  ),
                ),
              ],
              if (child != null) ...[
                const SizedBox(height: 18),
                Rise(index: 2, child: child!),
              ],
              const SizedBox(height: 18),
              Rise(
                index: 3,
                child: actions.length == 2
                    ? Row(
                        children: [
                          Expanded(child: actions[0]),
                          const SizedBox(width: 10),
                          Expanded(child: actions[1]),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (i, a) in actions.indexed) ...[
                            if (i > 0) const SizedBox(height: 8),
                            a,
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A button on a [UiDialogCard]. [color] null is the quiet one.
class UiDialogButton extends StatelessWidget {
  const UiDialogButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
  });

  final String label;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      label: label,
      sy: 0.86,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Container(
          height: 54 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.3),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: color ?? ui.fill,
            borderRadius: BorderRadius.circular(18),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: sora(
                15,
                20,
                weight: FontWeight.w600,
                color: color == null ? ui.text : Colors.white,
                tracking: 0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Confirm extends StatefulWidget {
  const _Confirm({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    required this.action,
    required this.keep,
    required this.item,
    required this.tick,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final String action;
  final String keep;
  final UiConfirmItem? item;
  final bool tick;

  @override
  State<_Confirm> createState() => _ConfirmState();
}

class _ConfirmState extends State<_Confirm> {
  bool _done = false;

  Future<void> _yes() async {
    if (_done) return;
    if (widget.tick && !context.calm) {
      setState(() => _done = true);
      await Future<void>.delayed(const Duration(milliseconds: 560));
      if (!mounted) return;
    }
    // Tapped outside during the tick: it is already on its way out, and
    // closing again would take the screen underneath with it.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final item = widget.item;
    return PopScope(
      // Once agreed to, a tap outside mustn't turn it back into a "no".
      canPop: !_done,
      child: UiDialogCard(
        icon: widget.icon,
        color: widget.color,
        title: widget.title,
        message: widget.message,
        done: _done,
        actions: [
          UiDialogButton(
            label: widget.keep,
            onTap: _done ? null : () => Navigator.of(context).pop(false),
          ),
          UiDialogButton(
            label: widget.action,
            color: widget.color,
            onTap: _yes,
          ),
        ],
        child: item == null
            ? null
            : Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: ui.fill,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: UiRow(
                  minHeight: 44,
                  leading: item.leading,
                  title: item.title,
                  subtitle: item.subtitle,
                  amount: item.amount,
                ),
              ),
      ),
    );
  }
}

/// The icon in its rounded square, which rounds off into a green tick.
class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color, required this.done});

  final IconData icon;
  final Color color;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final d = context.calm ? Duration.zero : const Duration(milliseconds: 420);
    Widget glyph(IconData i, bool shown) => AnimatedScale(
      scale: shown ? 1 : 0,
      duration: d,
      curve: shown ? SpringCurve.bounce : Curves.easeIn,
      child: Icon(i, size: shown == done ? 36 : 32, color: Colors.white),
    );
    return AnimatedContainer(
      duration: d,
      curve: Curves.easeOutCubic,
      width: 76,
      height: 76,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done ? const Color(0xFF16A34A) : color,
        borderRadius: BorderRadius.circular(done ? 38 : 28),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [glyph(icon, !done), glyph(Icons.check_rounded, done)],
      ),
    );
  }
}

/// Falls in from above with a small turn, and bounces once.
class _DropIn extends StatefulWidget {
  const _DropIn({required this.child});

  final Widget child;

  @override
  State<_DropIn> createState() => _DropInState();
}

class _DropInState extends State<_DropIn> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 880),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    context.calm ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final t = const Interval(
        0.14,
        1,
        curve: SpringCurve.bounce,
      ).transform(_c.value);
      return Opacity(
        opacity: (_c.value * 6 - 0.8).clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, -46 * (1 - t)),
          child: Transform.rotate(angle: -0.31 * (1 - t), child: child),
        ),
      );
    },
  );
}
