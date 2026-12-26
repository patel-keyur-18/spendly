import 'package:flutter/material.dart';

import '../../core/money/currencies.dart';
import '../../core/ui/ui.dart';

/// How many of [travelCurrencies]' curated leading entries count as
/// "Popular" when the search box is empty. The list itself is already
/// ordered by likely destination popularity — see currencies.dart.
const _popularCount = 8;

/// Currencies whose name or code contains [query] (case-insensitive,
/// whitespace-trimmed). An empty query matches everything, in original
/// (curated) order. Pulled out as a free function — same reasoning as
/// `tripForDate` in quick_add_screen.dart — so the matching rule is
/// unit-testable without a widget harness.
List<CurrencyOption> filterCurrencies(List<CurrencyOption> all, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return all;
  return all
      .where(
        (c) =>
            c.name.toLowerCase().contains(q) ||
            c.code.toLowerCase().contains(q),
      )
      .toList();
}

/// Splits [currencies] into a "Popular" section (the leading
/// [_popularCount] entries, curated order preserved) and an "A–Z" section
/// (everything else, sorted by name). Only meaningful for the unfiltered
/// list — [CurrencyPickerScreen] skips sectioning once the user is
/// searching, since a search result is already a small, relevant set.
(List<CurrencyOption> popular, List<CurrencyOption> alphabetical)
sectionCurrencies(List<CurrencyOption> currencies) {
  final popular = currencies.take(_popularCount).toList();
  final rest = currencies.skip(_popularCount).toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return (popular, rest);
}

/// Full-screen currency picker (push, not a bottom sheet) — search box at
/// the top, autofocused. Replaces the old `showModalBottomSheet` picker,
/// which had no height cap and no way to search: on a 30-entry list that
/// meant an unbounded, overflowing sheet with no way to jump to one currency.
///
/// Resolves to the picked ISO 4217 code, or null if dismissed without
/// picking.
class CurrencyPickerScreen extends StatefulWidget {
  const CurrencyPickerScreen({super.key, this.selected});

  /// Currently selected currency code, checkmarked in the list.
  final String? selected;

  @override
  State<CurrencyPickerScreen> createState() => _CurrencyPickerScreenState();
}

class _CurrencyPickerScreenState extends State<CurrencyPickerScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final filtered = filterCurrencies(travelCurrencies, _query);
    final List<Widget> rows;
    if (filtered.isEmpty) {
      rows = const [
        UiEmpty(
          icon: Icons.search_off_rounded,
          message: 'No currencies found.',
        ),
      ];
    } else if (_query.trim().isEmpty) {
      // Unfiltered: a short curated "Popular" group, then the rest A–Z.
      final (popular, alphabetical) = sectionCurrencies(filtered);
      rows = [
        const UiSection('Popular', size: 15),
        _group(popular),
        const UiSection('A to Z', size: 15),
        _group(alphabetical),
      ];
    } else {
      // Already a small, relevant set — sectioning it would just add noise.
      rows = [const SizedBox(height: 14), _group(filtered)];
    }

    return Scaffold(
      body: Chain(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: uiGutter),
                child: Column(
                  children: [
                    const UiTopBar(title: 'Currency'),
                    Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: ui.card,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: ui.cardShadow,
                        border: ui.cardBorder,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, size: 22, color: ui.dim),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              autofocus: true,
                              onChanged: (v) => setState(() => _query = v),
                              style: inter(16, 22, color: ui.text),
                              decoration: uiInput(
                                context,
                                hint: 'Search currency',
                              ),
                            ),
                          ),
                          if (_query.isNotEmpty)
                            Squash(
                              label: 'Clear search',
                              onTap: () => setState(() {
                                _controller.clear();
                                _query = '';
                              }),
                              child: SizedBox.square(
                                dimension: 44,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: ui.dim,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    uiGutter,
                    0,
                    uiGutter,
                    24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: inLine(rows, from: 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _group(List<CurrencyOption> currencies) => UiCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: UiDivided(children: [for (final c in currencies) _row(c)]),
  );

  Widget _row(CurrencyOption c) {
    final isSelected = c.code == widget.selected;
    return Squash(
      onTap: () => Navigator.of(context).pop(c.code),
      selected: isSelected,
      label: '${c.name}, ${c.code}',
      sx: 0.98,
      sy: 0.94,
      child: UiRow(
        minHeight: 58,
        leading: Text(c.flag, style: const TextStyle(fontSize: 24)),
        title: c.name,
        trailing: isSelected
            ? const Icon(
                Icons.check_circle_rounded,
                color: UiPalette.primary,
                size: 22,
              )
            : Text(
                c.code,
                style: inter(
                  13,
                  18,
                  weight: FontWeight.w600,
                  color: context.ui.dim,
                ),
              ),
      ),
    );
  }
}

/// Push the full-screen picker and await the chosen code (or null if
/// dismissed via back).
Future<String?> showCurrencyPickerScreen(
  BuildContext context, {
  String? selected,
}) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute(builder: (_) => CurrencyPickerScreen(selected: selected)),
  );
}
