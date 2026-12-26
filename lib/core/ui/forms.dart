import 'package:flutter/material.dart';

import 'controls.dart';
import 'motion.dart';
import 'surfaces.dart';
import 'ui_theme.dart';

/// A pushed screen whose [children] fill the height exactly (an [Expanded]
/// inside takes up the slack), and scroll instead when the phone is short or
/// the text is large.
class UiFillPage extends StatelessWidget {
  const UiFillPage({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
    this.close = false,
    this.white = false,
    this.onBack,
    this.gutter = uiGutter,
  });

  final String title;
  final List<Widget> actions;
  final List<Widget> children;
  final bool close;
  final bool white;
  final VoidCallback? onBack;
  final double gutter;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: white ? context.ui.card : context.ui.bg,
    body: SafeArea(
      child: Chain(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      UiTopBar(
                        title: title,
                        actions: actions,
                        close: close,
                        onBack: onBack,
                      ),
                      ...inLine(children),
                    ],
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

/// Sheet for typing one line of text. Resolves to the text (possibly empty),
/// or null if dismissed.
Future<String?> showUiTextSheet(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
  String action = 'Done',
  TextCapitalization capitalization = TextCapitalization.sentences,
}) => showUiSheet<String>(
  context,
  title: title,
  builder: (_) => _TextSheet(
    initial: initial,
    hint: hint,
    action: action,
    capitalization: capitalization,
  ),
);

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.initial,
    required this.hint,
    required this.action,
    required this.capitalization,
  });

  final String initial;
  final String? hint;
  final String action;
  final TextCapitalization capitalization;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiField(
          controller: _text,
          hint: widget.hint,
          autofocus: true,
          capitalization: widget.capitalization,
        ),
        const SizedBox(height: 14),
        UiCta(
          label: widget.action,
          onTap: () => Navigator.of(context).pop(_text.text.trim()),
        ),
      ],
    ),
  );
}

/// Swipe left to delete, over a red panel. The caller deletes and offers undo.
class UiSwipeDelete extends StatelessWidget {
  const UiSwipeDelete({
    required Key super.key,
    required this.onDelete,
    required this.child,
    this.radius = 22,
  });

  final VoidCallback onDelete;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => Dismissible(
    key: key!,
    direction: DismissDirection.endToStart,
    background: Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: UiPalette.redFill,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: const Icon(Icons.delete_rounded, color: Colors.white),
    ),
    onDismissed: (_) => onDelete(),
    child: child,
  );
}

/// A white card naming a choice, e.g. "From / Salary account".
class UiChoiceCard extends StatelessWidget {
  const UiChoiceCard({
    super.key,
    required this.label,
    required this.leading,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final String label;
  final Widget leading;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      onTap: onTap,
      label: '$label, $title${subtitle == null ? '' : ', $subtitle'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: inter(13, 20, color: ui.dim)),
          const SizedBox(height: 6),
          Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(
                        16,
                        22,
                        weight: FontWeight.w600,
                        color: ui.text,
                      ),
                    ),
                    Text(
                      subtitle ?? ' ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(13, 18, color: ui.dim),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The figure on a review screen, with what will happen underneath.
class UiReview extends StatelessWidget {
  const UiReview({
    super.key,
    required this.caption,
    required this.amount,
    required this.facts,
  });

  final String caption;
  final String amount;
  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Column(
      children: [
        const SizedBox(height: 28),
        Text(caption, style: inter(14, 20, color: ui.dim)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: RollingText(amount, style: sora(52, 66, color: ui.text)),
        ),
        const SizedBox(height: 24),
        UiCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: UiDivided(
            children: [for (final (l, v) in facts) UiFact(l, v)],
          ),
        ),
      ],
    );
  }
}

/// Lets a save button's tick land, then closes the screen or sheet with
/// [result].
///
/// Only if it is still the one in front. Someone can leave during the tick —
/// the cross, a swipe back, a tap outside a sheet — and closing again then
/// would take the screen underneath with it.
Future<void> closeAfterTick<T>(BuildContext context, [T? result]) async {
  final route = ModalRoute.of(context);
  if (!context.calm) await Future<void>.delayed(UiCta.doneHold);
  if (!context.mounted || route?.isCurrent != true) return;
  Navigator.of(context).pop(result);
}

/// A page that sometimes has something to do before it is left: ask about what
/// was typed, or step back from a review. While [canPop] is false [onBack] runs
/// instead of leaving.
///
/// Flutter switches the iPhone's swipe back off for such a page altogether, so
/// this watches for it: a swipe does what the back button does.
class UiBackGuard extends StatefulWidget {
  const UiBackGuard({
    super.key,
    required this.canPop,
    required this.onBack,
    required this.child,
  });

  final bool canPop;
  final VoidCallback onBack;
  final Widget child;

  @override
  State<UiBackGuard> createState() => _UiBackGuardState();
}

class _UiBackGuardState extends State<UiBackGuard> {
  double _dragged = 0;

  @override
  Widget build(BuildContext context) {
    final swipes =
        !widget.canPop && Theme.of(context).platform == TargetPlatform.iOS;
    return PopScope(
      canPop: widget.canPop,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) widget.onBack();
      },
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            // As wide as the system's own.
            width: swipes ? 20 : 0,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              excludeFromSemantics: true,
              onHorizontalDragStart: swipes ? (_) => _dragged = 0 : null,
              onHorizontalDragUpdate: swipes
                  ? (d) => _dragged += d.delta.dx
                  : null,
              onHorizontalDragEnd: swipes
                  ? (d) {
                      if (_dragged > 60 ||
                          (_dragged > 10 && (d.primaryVelocity ?? 0) > 300)) {
                        Navigator.of(context).maybePop();
                      }
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
