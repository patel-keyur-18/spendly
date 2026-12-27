import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/home/dashboard_providers.dart';

/// Income as one stream: what was spent and what is still saved, then the
/// spent part running on into each category.
class MacIncomeFlow extends StatefulWidget {
  const MacIncomeFlow({
    super.key,
    required this.income,
    required this.spent,
    required this.slices,
    this.height = 190,
  });

  final Money income;
  final Money spent;
  final List<CategorySlice> slices;
  final double height;

  @override
  State<MacIncomeFlow> createState() => _MacIncomeFlowState();
}

/// One category at the end of the flow.
typedef _End = ({String name, int minor, Color color});

class _MacIncomeFlowState extends State<MacIncomeFlow>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    context.calm || Chain.isOpen(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static const _gap = 6.0;

  /// Each end keeps room for its name, however small its share.
  static const _least = 20.0;

  /// As many as the height has room to name; the rest run together.
  List<_End> _ends() {
    final most = ((widget.height + _gap) / (_least + _gap)).floor();
    final all = widget.slices;
    final folds = all.length > most;
    final shown = folds ? all.take(most - 1) : all;
    final rest = all.skip(shown.length);
    return [
      for (final (c, total, _) in shown)
        (name: c.name, minor: total.minor, color: c.color),
      if (folds)
        (
          name: '${rest.length} more',
          minor: rest.fold(0, (s, x) => s + x.$2.minor),
          color: UiPalette.primary,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final MacIncomeFlow(:income, :spent, :height) = widget;
    if (income.minor <= 0) {
      return SizedBox(
        height: 84,
        child: Center(
          child: Text(
            'No income this month yet.',
            style: inter(14, 20, color: ui.dim),
          ),
        ),
      );
    }
    final over = spent.minor > income.minor;
    final saved = over ? Money.zero : income - spent;
    final ends = _ends();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label:
              '${income.show()} came in. ${spent.show()} was spent'
              '${over ? '' : ' and ${saved.show()} is still saved'}',
          excludeSemantics: true,
          child: SizedBox(
            height: height,
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth;
                final flow = _Flow(
                  size: Size(w, height),
                  spent: over ? 1 : spent.minor / income.minor,
                  ends: ends,
                );
                Widget label(
                  String name,
                  Money amount, {
                  double? left,
                  double? right,
                  required double middle,
                }) => Positioned(
                  left: left,
                  right: right,
                  top: (middle - 21).clamp(0, height - 42),
                  child: Column(
                    crossAxisAlignment: left != null
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.end,
                    children: [
                      Text(name, style: inter(13, 18, color: ui.text)),
                      Text(amount.show(), style: sora(16, 22, color: ui.text)),
                    ],
                  ),
                );
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _c,
                        builder: (context, _) =>
                            CustomPaint(painter: _FlowPainter(flow, _c.value)),
                      ),
                    ),
                    label(
                      'Came in',
                      income,
                      left: _Flow.node + 12,
                      middle: height * 0.72,
                    ),
                    if (spent.minor > 0)
                      label(
                        'Spent',
                        spent,
                        right: w - flow.middle + 12,
                        // Kept above "Came in" when it runs the whole height.
                        middle: (flow.spentHeight / 2).clamp(21, height * 0.4),
                      ),
                    if (saved.minor > 0 && height - flow.savedTop > 40)
                      label(
                        'Still saved',
                        saved,
                        left: flow.middle + _Flow.node + 12,
                        middle: (flow.savedTop + height) / 2,
                      ),
                    for (final (i, e) in ends.indexed)
                      Positioned(
                        left: flow.end + _Flow.node + 8,
                        right: 0,
                        top: flow.ends[i].center.dy - 10,
                        child: Text(
                          e.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: inter(
                            13,
                            20,
                            weight: FontWeight.w500,
                            color: ui.text,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        if (over) ...[
          const SizedBox(height: 12),
          Text(
            '${(spent - income).show()} more was spent than came in.',
            style: inter(13, 18, weight: FontWeight.w600, color: ui.red),
          ),
        ],
      ],
    );
  }
}

/// Where everything in the flow goes.
class _Flow {
  _Flow({required this.size, required this.spent, required List<_End> ends})
    : middle = size.width * 0.36,
      end = size.width - 128,
      colors = [for (final e in ends) e.color] {
    final total = ends.fold(0, (s, e) => s + e.minor);
    final room =
        size.height - _MacIncomeFlowState._gap * math.max(0, ends.length - 1);
    double own(_End e) => total == 0 ? 0 : e.minor / total;
    // Spread to fill the height, small ones lifted to where a name fits.
    final small = ends.where((e) => own(e) * room < _MacIncomeFlowState._least);
    final lifted = small.length * _MacIncomeFlowState._least;
    final big = ends.fold(0.0, (s, e) => small.contains(e) ? s : s + own(e));
    // Only as tall as the names need, so a small spend doesn't fan out wide.
    final wanted = math.max(
      spentHeight,
      ends.length * (_MacIncomeFlowState._least + 6),
    );
    var y = 0.0, from = 0.0;
    for (final e in ends) {
      final h = small.contains(e)
          ? _MacIncomeFlowState._least
          : math.max(
              _MacIncomeFlowState._least,
              own(e) /
                  math.max(big, 0.0001) *
                  (math.min(room, wanted) - lifted),
            );
      this.ends.add(Rect.fromLTWH(end, y, node, h));
      starts.add((from, own(e) * spentHeight));
      from += own(e) * spentHeight;
      y += h + _MacIncomeFlowState._gap;
    }
  }

  static const node = 14.0;

  final Size size;

  /// Share of the income.
  final double spent;
  final double middle;
  final double end;
  final List<Color> colors;
  final List<Rect> ends = [];

  /// Where each category leaves the spent part, and how much of it it takes.
  final List<(double, double)> starts = [];

  double get _scale => size.height - (spent < 1 ? _MacIncomeFlowState._gap : 0);
  double get spentHeight => _scale * spent;
  double get savedTop => spentHeight + _MacIncomeFlowState._gap;
}

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.flow, this.t);

  final _Flow flow;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const node = _Flow.node;
    // Each stream runs in from its left end, one just after another.
    void stream(
      int i,
      double x1,
      double y1,
      double h1,
      double x2,
      double y2,
      double h2,
      Color color,
    ) {
      final ms = t * 1600 - 100 - i * 70;
      final k = const Cubic(0.3, 0, 0.1, 1).transform((ms / 900).clamp(0, 1));
      if (k == 0) return;
      final mx = (x1 + x2) / 2;
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(x1, -1, x1 + (x2 - x1) * k, size.height + 1))
        ..drawPath(
          Path()
            ..moveTo(x1, y1)
            ..cubicTo(mx, y1, mx, y2, x2, y2)
            ..lineTo(x2, y2 + h2)
            ..cubicTo(mx, y2 + h2, mx, y1 + h1, x1, y1 + h1)
            ..close(),
          Paint()..color = color,
        )
        ..restore();
    }

    void block(double x, double y, double h, Color color) {
      if (h <= 0) return;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, node, h),
          const Radius.circular(5),
        ),
        Paint()..color = color,
      );
    }

    final m = flow.middle, h = size.height, spentHeight = flow.spentHeight;
    final savedHeight = h - flow.savedTop;
    stream(
      0,
      node,
      0,
      spentHeight,
      m,
      0,
      spentHeight,
      tint(UiPalette.primary, 24),
    );
    if (flow.spent < 1) {
      stream(
        1,
        node,
        spentHeight,
        h - spentHeight,
        m,
        flow.savedTop,
        savedHeight,
        tint(UiPalette.greenFill, 24),
      );
    }
    for (final (i, end) in flow.ends.indexed) {
      final (from, own) = flow.starts[i];
      stream(
        2 + i,
        m + node,
        from,
        own,
        flow.end,
        end.top,
        end.height,
        tint(flow.colors[i], 42),
      );
      block(end.left, end.top, end.height, flow.colors[i]);
    }
    block(0, 0, h, UiPalette.primaryDeep);
    block(m, 0, spentHeight, UiPalette.primary);
    if (flow.spent < 1) {
      block(m, flow.savedTop, savedHeight, UiPalette.greenFill);
    }
  }

  @override
  bool shouldRepaint(_FlowPainter old) => true;
}
