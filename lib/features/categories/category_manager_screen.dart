import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../budgets/budget_repository.dart';
import '../budgets/budget_setup_screen.dart';
import 'archived_categories_screen.dart';
import 'category_edit_screen.dart';
import 'category_repository.dart';

/// Categories (FR-9,10,11), the third main tab: a tile each, showing how much
/// of its budget has gone. Tap to edit; press and hold, then drag, to reorder.
/// Archived categories live on their own screen.
class CategoryManagerScreen extends ConsumerStatefulWidget {
  const CategoryManagerScreen({super.key});

  @override
  ConsumerState<CategoryManagerScreen> createState() =>
      _CategoryManagerScreenState();
}

class _CategoryManagerScreenState extends ConsumerState<CategoryManagerScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const title = 'Categories';
    final async = ref.watch(allCategoriesProvider);
    final actions = [
      UiIconButton(
        icon: Icons.wallet_rounded,
        label: 'Budgets',
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const BudgetSetupScreen())),
      ),
    ];
    final categories = async.value;
    if (categories == null) {
      return UiStatePage(
        title: title,
        actions: actions,
        back: false,
        child: async.hasError
            ? UiError(
                message: "Couldn't load categories.",
                onRetry: () => ref.invalidate(allCategoriesProvider),
              )
            : const UiLoading(),
      );
    }

    final active = [
      for (final c in categories)
        if (!c.isArchived) c,
    ];
    final archived = categories.length - active.length;
    final budgets = ref.watch(perCategoryBudgetsProvider);
    final spent =
        ref
            .watch(categorySpendForMonthProvider(monthKeyFor(DateTime.now())))
            .value ??
        const <int, Money>{};
    return UiPage(
      title: title,
      actions: actions,
      back: false,
      controller: _scroll,
      children: [
        Transform.translate(
          offset: const Offset(0, -6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              active.length > 1
                  ? 'Press and hold a tile, then drag it where you want'
                  : 'Tap a tile to change it',
              style: inter(13, 18, color: context.ui.dim),
            ),
          ),
        ),
        const SizedBox(height: 6),
        _TileGrid(
          categories: active,
          scroll: _scroll,
          tile: (c, lifted) => _CategoryTile(
            category: c,
            budget: budgets[c.id],
            spent: spent[c.id] ?? Money.zero,
            lifted: lifted,
          ),
          onReorder: (ids) => ref.read(categoryRepositoryProvider).reorder(ids),
        ),
        if (archived > 0)
          UiTextButton(
            label: archived == 1
                ? '1 archived category'
                : '$archived archived categories',
            color: context.ui.dim,
            height: 56,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ArchivedCategoriesScreen(),
              ),
            ),
          ),
      ],
    );
  }
}

/// Two-column grid whose tiles can be picked up and dropped anywhere. The
/// others slide out of the way as you go, and the page scrolls when the tile
/// is held near the top or bottom.
class _TileGrid extends StatefulWidget {
  const _TileGrid({
    required this.categories,
    required this.scroll,
    required this.tile,
    required this.onReorder,
  });

  final List<CategoryRow> categories;
  final ScrollController scroll;
  final Widget Function(CategoryRow category, bool lifted) tile;
  final ValueChanged<List<int>> onReorder;

  @override
  State<_TileGrid> createState() => _TileGridState();
}

class _TileGridState extends State<_TileGrid> {
  static const _gap = 12.0;

  /// The order being arranged; kept after a drop until the saved order comes
  /// back, so tiles never flick to their old places in between.
  List<int>? _order;
  int? _held;

  /// Just dropped: glides home above the rest.
  int? _landing;
  Offset _grab = Offset.zero;
  Offset _finger = Offset.zero;
  Timer? _edge;

  /// Once the saved order has caught up, it leads again — it can also change
  /// without a drag, by restoring a backup.
  @override
  void didUpdateWidget(_TileGrid old) {
    super.didUpdateWidget(old);
    final order = _order;
    if (order == null || _held != null) return;
    if (listEquals(order, [for (final c in widget.categories) c.id])) {
      _order = null;
    }
  }

  @override
  void dispose() {
    _edge?.cancel();
    super.dispose();
  }

  List<CategoryRow> get _items {
    final order = _order;
    if (order == null) return widget.categories;
    final byId = {for (final c in widget.categories) c.id: c};
    // Something was added, archived or deleted meanwhile: the saved order
    // is the one to trust.
    if (order.length != byId.length || !order.every(byId.containsKey)) {
      return widget.categories;
    }
    return [for (final id in order) byId[id]!];
  }

  Offset _local(Offset global) =>
      (context.findRenderObject()! as RenderBox).globalToLocal(global);

  void _pickUp(int id, Offset global, Offset inTile) {
    HapticFeedback.mediumImpact();
    setState(() {
      _order = [for (final c in _items) c.id];
      _held = id;
      _landing = null;
      _grab = inTile;
      _finger = global;
    });
    _edge = Timer.periodic(const Duration(milliseconds: 16), (_) => _creep());
  }

  void _move(Offset global) {
    _finger = global;
    _settleOrder();
  }

  /// Moves the held tile's place to whichever slot it is over.
  void _settleOrder() {
    final (w, h) = _size;
    final centre = _local(_finger) - _grab + Offset(w / 2, h / 2);
    final col = (centre.dx / (w + _gap)).floor().clamp(0, 1);
    final row = math.max(0, (centre.dy / (h + _gap)).floor());
    final to = math.min(row * 2 + col, _order!.length - 1);
    final from = _order!.indexOf(_held!);
    setState(() {
      if (to != from) {
        HapticFeedback.selectionClick();
        _order = [..._order!]
          ..removeAt(from)
          ..insert(to, _held!);
      }
    });
  }

  void _creep() {
    final screen = MediaQuery.sizeOf(context).height;
    final double by;
    if (_finger.dy < 130) {
      by = -(130 - _finger.dy) / 12;
    } else if (_finger.dy > screen - 170) {
      by = (_finger.dy - (screen - 170)) / 12;
    } else {
      return;
    }
    final p = widget.scroll.position;
    final next = (p.pixels + by).clamp(p.minScrollExtent, p.maxScrollExtent);
    if (next == p.pixels) return;
    widget.scroll.jumpTo(next);
    _settleOrder();
  }

  void _drop() {
    _edge?.cancel();
    if (_held == null) return;
    HapticFeedback.lightImpact();
    final ids = _order!;
    setState(() {
      _landing = _held;
      _held = null;
    });
    final before = [for (final c in widget.categories) c.id];
    for (var i = 0; i < ids.length; i++) {
      if (i >= before.length || ids[i] != before[i]) {
        widget.onReorder(ids);
        return;
      }
    }
  }

  void _nudge(int id, int by) {
    final ids = [for (final c in _items) c.id];
    final at = ids.indexOf(id);
    ids
      ..removeAt(at)
      ..insert(at + by, id);
    setState(() => _order = ids);
    widget.onReorder(ids);
  }

  (double, double) _size = (0, 0);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final w = (box.maxWidth - _gap) / 2;
      final double h = 148 + 46 * math.max(0.0, scale - 1);
      _size = (w, h);
      final items = _items;
      Offset place(int i) =>
          Offset((i % 2) * (w + _gap), (i ~/ 2) * (h + _gap));
      final rows = (items.length + 2) ~/ 2;
      final duration = context.calm
          ? Duration.zero
          : const Duration(milliseconds: 600);

      Widget positioned(int i) {
        final c = items[i];
        final held = c.id == _held;
        final at = held ? _local(_finger) - _grab : place(i);
        return AnimatedPositioned(
          key: ValueKey(c.id),
          duration: held ? Duration.zero : duration,
          curve: c.id == _landing ? SpringCurve.settle : SpringCurve.bounce,
          left: at.dx,
          top: at.dy,
          width: w,
          height: h,
          child: Semantics(
            customSemanticsActions: {
              if (i > 0)
                const CustomSemanticsAction(label: 'Move earlier'): () =>
                    _nudge(c.id, -1),
              if (i < items.length - 1)
                const CustomSemanticsAction(label: 'Move later'): () =>
                    _nudge(c.id, 1),
            },
            child: RawGestureDetector(
              gestures: {
                if (items.length > 1)
                  LongPressGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        LongPressGestureRecognizer
                      >(
                        () => LongPressGestureRecognizer(
                          duration: const Duration(milliseconds: 260),
                        ),
                        (g) => g
                          ..onLongPressStart = ((d) =>
                              _pickUp(c.id, d.globalPosition, d.localPosition))
                          ..onLongPressMoveUpdate = ((d) =>
                              _move(d.globalPosition))
                          ..onLongPressEnd = ((_) => _drop())
                          ..onLongPressCancel = _drop,
                      ),
              },
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: _held == null || held ? 1 : 0.72,
                child: AnimatedScale(
                  duration: duration,
                  curve: SpringCurve.bounce,
                  scale: held ? 1.05 : 1,
                  child: Rise(index: i, child: widget.tile(c, held)),
                ),
              ),
            ),
          ),
        );
      }

      // Later children are drawn on top, so the held (or landing) tile goes
      // last.
      final top = items.indexWhere((c) => c.id == (_held ?? _landing));
      return SizedBox(
        height: rows * h + (rows - 1) * _gap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: place(items.length).dx,
              top: place(items.length).dy,
              width: w,
              height: h,
              child: Rise(index: items.length, child: const _AddTile()),
            ),
            for (var i = 0; i < items.length; i++)
              if (i != top) positioned(i),
            if (top >= 0) positioned(top),
          ],
        ),
      );
    },
  );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.budget,
    required this.spent,
    required this.lifted,
  });

  final CategoryRow category;
  final Money? budget;
  final Money spent;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final color = category.color;
    final limit = budget == null || budget!.minor <= 0 ? null : budget!;
    final over = limit != null && spent.minor > limit.minor;
    final pct = limit == null ? null : (spent.ratioOf(limit) * 100).round();
    final status = limit == null
        ? 'No budget set'
        : over
        ? '${(spent - limit).show()} over'
        : '${(limit - spent).show()} left';
    return Squash(
      sx: 0.95,
      sy: 0.91,
      onTap: () => openCategoryEdit(context, existing: category, card: context),
      label:
          '${category.name}, $status'
          '${pct == null ? '' : ', $pct percent used'}',
      longPressHint: 'Move this tile',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          // Solid underneath, so tiles don't show through the one being moved.
          color: Color.alphaBlend(tint(color, 16), ui.card),
          borderRadius: BorderRadius.circular(30),
          boxShadow: lifted
              ? [cssShadow(const Offset(0, 20), 44, const Color(0x4D141032))]
              : const [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiRing(
                  size: 62,
                  stroke: 6,
                  gap: 0,
                  total: 1,
                  track: tint(color, 22),
                  slices: [
                    if (limit != null)
                      (spent.ratioOf(limit).clamp(0.0, 1.0), color),
                  ],
                  child: CategoryIcon(
                    category.icon,
                    size: 26,
                    color: ui.icon(color),
                  ),
                ),
                Expanded(
                  child: pct == null
                      ? const SizedBox()
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topRight,
                          child: Text(
                            '$pct%',
                            style: inter(
                              13,
                              24,
                              weight: FontWeight.w600,
                              color: over ? ui.red : ui.text,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 2),
                Transform.translate(
                  offset: const Offset(6, 2),
                  child: Icon(
                    Icons.drag_indicator_rounded,
                    size: 20,
                    color: ui.dim,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: sora(16, 22, weight: FontWeight.w600, color: ui.text),
            ),
            Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: inter(13, 20, color: ui.text),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile();

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Squash(
      onTap: () => openCategoryEdit(context, card: context),
      label: 'Add a category',
      sx: 0.95,
      sy: 0.91,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: ui.line, width: 2),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, size: 30, color: ui.primaryText),
            const SizedBox(height: 8),
            Text(
              'Add a category',
              textAlign: TextAlign.center,
              style: inter(
                14,
                20,
                weight: FontWeight.w600,
                color: ui.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
