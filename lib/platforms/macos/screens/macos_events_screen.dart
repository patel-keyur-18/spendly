import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/expenses/expense_repository.dart';
import '../../../features/tags/tag_look.dart';
import '../../../features/tags/tag_repository.dart';
import '../macos_nav.dart';
import '../macos_state.dart';
import '../widgets/macos_page.dart';
import 'macos_event_screen.dart';

/// Events: what is going on now in large tiles, finished ones underneath. One
/// opens out of its own tile.
class MacosEventsScreen extends ConsumerWidget {
  const MacosEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(activeTagsProvider);
    final open = ref.watch(openEventProvider);
    final event = tags.value?.where((t) => t.id == open).firstOrNull;
    // Both stay built, so going back finds the list where it was left.
    return Stack(
      children: [
        Positioned.fill(
          child: Offstage(
            offstage: event != null,
            child: ExcludeFocus(
              excluding: event != null,
              child: _List(tags: tags),
            ),
          ),
        ),
        if (event != null)
          Positioned.fill(
            child: MacosEventScreen(key: ValueKey(event.id), tag: event),
          ),
      ],
    );
  }
}

class _List extends ConsumerWidget {
  const _List({required this.tags});

  final AsyncValue<List<TagRow>> tags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(tagTotalsProvider).value ?? const <int, Money>{};
    final spans =
        ref.watch(tagSpanProvider).value ?? const <int, (DateTime, DateTime)>{};
    final now = DateTime.now();
    DateTime when(TagRow t) =>
        t.tripStartDate ?? spans[t.id]?.$2 ?? t.createdAt;
    final sorted = [...?tags.value]..sort((a, b) => when(b).compareTo(when(a)));
    final on = [
      for (final t in sorted)
        if (eventIsOn(t, now, lastExpense: spans[t.id]?.$2)) t,
    ];
    final over = [
      for (final t in sorted)
        if (!on.contains(t)) t,
    ];
    String? dates(TagRow t) {
      final span = spans[t.id];
      return tripDates(t) ?? (span == null ? null : dateSpan(span.$1, span.$2));
    }

    return MacPage(
      title: 'Events',
      builder: (context, room) {
        if (!tags.hasValue) {
          return const SizedBox(height: 320, child: UiLoading());
        }
        if (sorted.isEmpty) {
          return const MacEmpty(
            icon: Icons.local_activity_rounded,
            message:
                'No events yet. Add a trip, a wedding or anything else on '
                'your iPhone to see what it cost in all.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (on.isNotEmpty)
              MacGrid(
                across: on.length == 1
                    ? 1
                    : on.length >= 3 && room.width >= 1300
                    ? 3
                    : 2,
                height: 300,
                children: [
                  for (final (i, t) in on.indexed)
                    Rise(
                      key: ValueKey(t.id),
                      index: i,
                      child: _Ongoing(
                        tag: t,
                        total: totals[t.id] ?? Money.zero,
                        dates: dates(t),
                      ),
                    ),
                ],
              ),
            if (over.isNotEmpty) ...[
              SizedBox(height: on.isEmpty ? 0 : 22),
              const MacHeading('Finished'),
              MacGrid(
                across: room.width >= 1300 ? 4 : 3,
                height: 190,
                children: [
                  for (final (i, t) in over.indexed)
                    Rise(
                      key: ValueKey(t.id),
                      index: on.length + 1 + i,
                      child: _Finished(
                        tag: t,
                        total: totals[t.id] ?? Money.zero,
                        dates: dates(t),
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

String countExpenses(int n) => n == 1 ? '1 expense' : '$n expenses';

/// "₹65,700 left", "₹1,200 over", or null without a limit.
String? eventLeft(TagRow tag, Money total) {
  if (tag.limitMinor == null) return null;
  final left = Money.fromMinor(tag.limitMinor!) - total;
  return left.minor < 0 ? '${left.abs().show()} over' : '${left.show()} left';
}

class _Ongoing extends ConsumerWidget {
  const _Ongoing({required this.tag, required this.total, required this.dates});

  final TagRow tag;
  final Money total;
  final String? dates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = eventColor(tag.colorValue);
    final count = countExpenses(
      ref.watch(tagExpenseCountProvider(tag.id)).value ?? 0,
    );
    final left = eventLeft(tag, total);
    final white = inter(14, 20, color: Colors.white);
    return Builder(
      builder: (card) => Squash(
        onTap: () => MacosNav.of(context).grow(
          card,
          color,
          () => ref.read(openEventProvider.notifier).set(tag.id),
        ),
        label: [tag.name, ?dates, total.show(), ?left, count].join(', '),
        focusRadius: 30,
        sx: 0.97,
        sy: 0.95,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: eventGradient(color),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -14,
                bottom: -26,
                child: Transform.rotate(
                  angle: -0.21,
                  child: Icon(
                    tripIcon(tag),
                    size: 190,
                    color: const Color(0x29FFFFFF),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 22,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(19),
                          ),
                          child: Icon(tripIcon(tag), size: 28, color: color),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x33FFFFFF),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            count,
                            style: inter(
                              13,
                              20,
                              weight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      tag.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sora(
                        18,
                        24,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    MacFigure(total.show(), 36, color: Colors.white),
                    if (tag.limitMinor != null) ...[
                      const SizedBox(height: 10),
                      UiBar(
                        value: total.ratioOf(Money.fromMinor(tag.limitMinor!)),
                        color: Colors.white,
                        height: 9,
                        background: const Color(0x47FFFFFF),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: Text(dates ?? '', style: white)),
                        if (left != null) Text(left, style: white),
                      ],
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
}

class _Finished extends ConsumerWidget {
  const _Finished({
    required this.tag,
    required this.total,
    required this.dates,
  });

  final TagRow tag;
  final Money total;
  final String? dates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final color = Color(tag.colorValue);
    return Builder(
      builder: (card) => Squash(
        onTap: () => MacosNav.of(context).grow(
          card,
          tint(color, 16),
          () => ref.read(openEventProvider.notifier).set(tag.id),
        ),
        label: [tag.name, total.show(), ?dates].join(', '),
        focusRadius: 24,
        sx: 0.96,
        sy: 0.93,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: tint(color, 16),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UiIconBox(
                tripIcon(tag),
                color,
                size: 48,
                radius: 17,
                solid: true,
              ),
              const Spacer(),
              Text(
                tag.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
              ),
              MacFigure(total.show(), 24),
              Text(
                dates ?? 'No expenses',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(13, 20, color: ui.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
