import 'package:flutter/material.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/ui/ui.dart';
import '../home/dashboard_providers.dart' show CategorySlice;
import '../home/widgets/category_tiles.dart' show showAllSlices;
import '../profile/profile_provider.dart';
import 'report_export.dart';
import 'report_model.dart';

/// "40%" with an arrow, on a coloured header: how the period compares with
/// the one before it. Renders nothing when there is nothing to compare with.
class ChangeChip extends StatelessWidget {
  const ChangeChip({super.key, required this.data, required this.against});

  final ReportData data;

  /// What it's compared with, for the spoken label: "November".
  final String against;

  @override
  Widget build(BuildContext context) {
    final change = data.changePct;
    if (change == null) return const SizedBox.shrink();
    final pct = change.abs().round();
    return Semantics(
      label:
          '$pct percent ${data.changeUp ? 'more' : 'less'} than $against, '
          'which was ${data.previousTotal.show()}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: glassOnColor,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              data.changeUp
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded,
              size: 18,
              color: Colors.white,
            ),
            const SizedBox(width: 5),
            Text(
              '$pct%',
              style: inter(
                13,
                20,
                weight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Categories as bars, biggest first; more than six fold into "More".
class CategoryBars extends StatelessWidget {
  const CategoryBars({super.key, required this.slices, this.onTap});

  final List<CategorySlice> slices;
  final ValueChanged<CategoryRow>? onTap;

  static const _max = 6;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final shown = slices.take(_max).toList();
    final top = slices.isEmpty ? 1.0 : slices.first.$3;
    return UiCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Column(
        children: [
          FlowTiles(
            gap: 0,
            rows: const [(count: 1, height: 64)],
            words: 20,
            tiles: [
              for (final (category, total, fraction) in shown)
                (
                  id: category.id,
                  child: Squash(
                    sx: 0.98,
                    sy: 0.94,
                    onTap: onTap == null ? null : () => onTap!(category),
                    label:
                        '${category.name}, ${total.show()}, '
                        '${(fraction * 100).round()} percent',
                    // Solid, so one row can pass over another.
                    child: Container(
                      color: ui.card,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Row(
                        children: [
                          UiIconBox.category(
                            category.icon,
                            category.color,
                            size: 42,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        category.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: inter(
                                          14,
                                          20,
                                          weight: FontWeight.w600,
                                          color: ui.text,
                                        ),
                                      ),
                                    ),
                                    RollingText(
                                      total.show(),
                                      fromZero: false,
                                      style: sora(14, 20, color: ui.text),
                                    ),
                                    SizedBox(
                                      width: 40,
                                      child: Text(
                                        '${(fraction * 100).round()}%',
                                        textAlign: TextAlign.end,
                                        maxLines: 1,
                                        style: inter(13, 18, color: ui.dim),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                UiBar(
                                  value: top <= 0 ? 0 : fraction / top,
                                  color: category.color,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (slices.length > _max)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 9),
              child: UiMore(
                label: 'More categories',
                width: double.infinity,
                onTap: (anchor) => showAllSlices(context, anchor, slices),
              ),
            ),
        ],
      ),
    );
  }
}

/// Export Excel / Export PDF buttons that generate then hand off to the OS
/// share sheet (FR-21, FR-22). Email is one of the share targets.
class ExportRow extends StatefulWidget {
  const ExportRow({
    super.key,
    required this.data,
    required this.byId,
    required this.title,
    this.profile,
    this.tagById = const {},
    this.accountById = const {},
    this.expenseIdsWithReceipt = const {},
  });

  final ReportData data;
  final Map<int, CategoryRow> byId;
  final String title;
  final Profile? profile;
  final Map<int, TagRow> tagById;
  final Map<int, AccountRow> accountById;
  final Set<int> expenseIdsWithReceipt;

  @override
  State<ExportRow> createState() => _ExportRowState();
}

enum _ExportState { idle, busy, done }

class _ExportRowState extends State<ExportRow> {
  _ExportState _excel = _ExportState.idle;
  _ExportState _pdf = _ExportState.idle;

  bool get _busy => _excel == _ExportState.busy || _pdf == _ExportState.busy;

  void _set(bool pdf, _ExportState s) =>
      setState(() => pdf ? _pdf = s : _excel = s);

  Future<void> _export({required bool pdf}) async {
    if (_busy) return;
    _set(pdf, _ExportState.busy);
    try {
      final safe = widget.title.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');
      if (pdf) {
        final bytes = await buildPdf(
          widget.data,
          widget.byId,
          title: widget.title,
          profile: widget.profile,
        );
        await shareReportFile(bytes: bytes, filename: '$safe.pdf');
      } else {
        final bytes = buildXlsx(
          widget.data,
          widget.byId,
          title: widget.title,
          profile: widget.profile,
          tagById: widget.tagById,
          accountById: widget.accountById,
          expenseIdsWithReceipt: widget.expenseIdsWithReceipt,
        );
        await shareReportFile(bytes: bytes, filename: '$safe.xlsx');
      }
      if (mounted) _set(pdf, _ExportState.done);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
    } catch (e) {
      // Above everything: on a trip this row sits in a sheet, which would
      // hide a snack bar.
      if (mounted) showUiToast(context, 'Export failed: $e');
    } finally {
      if (mounted) _set(pdf, _ExportState.idle);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Expanded(
          child: _ExportButton(
            label: 'Export Excel',
            icon: Icons.table_view_rounded,
            color: context.ui.green,
            state: _excel,
            onTap: _busy ? null : () => _export(pdf: false),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ExportButton(
            label: 'Export PDF',
            icon: Icons.picture_as_pdf_rounded,
            color: context.ui.red,
            state: _pdf,
            onTap: _busy ? null : () => _export(pdf: true),
          ),
        ),
      ],
    ),
  );
}

class _ExportButton extends StatelessWidget {
  const _ExportButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.state,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final _ExportState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final Widget child = switch (state) {
      _ExportState.busy => const SizedBox.square(
        key: ValueKey('busy'),
        dimension: 22,
        child: CircularProgressIndicator(strokeWidth: 3),
      ),
      _ExportState.done => Icon(
        Icons.check_rounded,
        key: const ValueKey('done'),
        size: 26,
        color: ui.green,
      ),
      _ExportState.idle => Row(
        key: const ValueKey('idle'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 9),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
            ),
          ),
        ],
      ),
    };
    return Squash(
      onTap: onTap,
      label: label,
      sy: 0.87,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ui.card,
          borderRadius: BorderRadius.circular(20),
          boxShadow: ui.cardShadow,
          border: ui.cardBorder,
        ),
        child: AnimatedSwitcher(
          duration: context.calm
              ? Duration.zero
              : const Duration(milliseconds: 350),
          switchInCurve: SpringCurve.settle,
          transitionBuilder: (child, a) =>
              ScaleTransition(scale: a, child: child),
          child: child,
        ),
      ),
    );
  }
}
