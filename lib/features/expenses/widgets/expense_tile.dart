import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../accounts/account_repository.dart';
import '../expense_repository.dart';
import '../quick_add_screen.dart';
import '../receipt_repository.dart';

/// "Today"/"Yesterday"/calendar-date label for a day, used both for
/// [ExpenseTile]'s per-row timestamp and day-group headers.
String relativeDayLabel(DateTime d) {
  final now = DateTime.now();
  final day = DateTime(d.year, d.month, d.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return DateFormat.MMMd().format(d);
}

/// Day heading for a list: "Today", "Yesterday", then "Sunday, 20 Dec".
String dayHeading(DateTime d) {
  final label = relativeDayLabel(d);
  if (label == 'Today' || label == 'Yesterday') return label;
  final now = DateTime.now();
  return DateFormat(
    d.year == now.year ? 'EEEE, d MMM' : 'EEEE, d MMM y',
  ).format(d);
}

/// "today", "yesterday", "20 Dec" — a day inside a sentence or subtitle.
String dayInline(DateTime d) {
  final label = relativeDayLabel(d);
  if (label == 'Today' || label == 'Yesterday') return label.toLowerCase();
  return DateFormat(
    d.year == DateTime.now().year ? 'd MMM' : 'd MMM y',
  ).format(d);
}

/// Day-group header above a bucket of expenses, with that day's total on the
/// right. Shared by every day-grouped list.
class DayGroupHeader extends StatelessWidget {
  const DayGroupHeader(
    this.day, {
    required this.total,
    this.showTotal = true,
    this.first = false,
    super.key,
  });

  final DateTime day;

  final Money total;

  /// Off for a day with no spending in it, such as one holding only income.
  final bool showTotal;

  /// Nothing above it: later ones already get space from the row before.
  final bool first;

  @override
  Widget build(BuildContext context) => UiSection(
    dayHeading(day),
    size: 15,
    top: first ? 8 : 0,
    trailing: !showTotal
        ? null
        : Text(
            total.show(),
            style: sora(13, 18, weight: FontWeight.w600, color: context.ui.dim),
          ),
  );
}

enum ExpenseTileStyle {
  /// Its own white card.
  card,

  /// A white card with the icon on solid colour.
  solidCard,

  /// Its own card, washed in the category's colour.
  tinted,

  /// A bare row, for stacking inside one card.
  plain,
}

/// One expense row: category icon, title, context, amount. Tap to edit, swipe
/// or long-press to delete (with a 5-second undo either way), long-press to
/// add the same expense again. Shared by every list of expenses in the app.
class ExpenseTile extends ConsumerWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    required this.category,
    this.style = ExpenseTileStyle.card,
    this.showDay = false,
    this.signed = false,
    this.paidInto = false,
    this.asDebt = false,
    this.under,
  });

  final ExpenseRow expense;
  final CategoryRow? category;
  final ExpenseTileStyle style;

  /// Subtitle says which day, not which account — for lists without day
  /// headings.
  final bool showDay;

  /// Among income and transfers: a minus sign, and "Expense" underneath.
  final bool signed;

  /// Seen from the account it pays into (an EMI on a loan's page), with where
  /// it came from. [asDebt] shows it coming off what is owed.
  final bool paidInto;
  final bool asDebt;

  /// Replaces the line underneath.
  final String? under;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final hasNote = expense.note?.isNotEmpty == true;
    final name = category?.name ?? 'Expense';
    final title = hasNote ? expense.note! : name;
    final account = ref.watch(accountsByIdProvider)[expense.accountId]?.name;
    final time = DateFormat.jm().format(expense.date);
    final day = dayInline(expense.date);
    final where = account ?? time;
    final subtitle = under != null
        ? under!
        : paidInto
        ? (account == null ? 'Payment' : 'From $account')
        : signed
        ? 'Expense'
        : switch ((showDay, hasNote)) {
            // The icon already says which category, so a dated row is just
            // its day; Home and search results spell it out.
            (true, true)
                when style == ExpenseTileStyle.tinted ||
                    style == ExpenseTileStyle.card =>
              '$name, $day',
            (true, _) => toBeginningOfSentenceCase(day),
            (false, true) => '$name, $where',
            (false, false) => where,
          };
    final color = category?.color ?? ui.dim;
    final tinted = style == ExpenseTileStyle.tinted;

    // Existence only, never the bytes — this list can be 100 rows deep, and
    // loading every photo just to show a mark would be the exact cost the
    // receipt table was split out from `expenses` to avoid.
    final hasReceipt =
        ref.watch(expenseIdsWithReceiptProvider).value?.contains(expense.id) ??
        false;

    final row = UiRow(
      leading: UiIconBox.category(
        category?.icon ?? '💸',
        color,
        size: tinted ? 48 : 44,
        radius: tinted ? 17 : 15,
        solid: tinted || style == ExpenseTileStyle.solidCard,
      ),
      title: title,
      subtitle: subtitle,
      subtitleColor: tinted ? ui.text : null,
      titleTrailing: hasReceipt
          ? Icon(
              Icons.receipt_long_rounded,
              size: 14,
              color: ui.dim,
              semanticLabel: 'Receipt attached',
            )
          : null,
      amount: paidInto
          ? '${asDebt ? '−' : '+'}${expense.amount.show()}'
          : signed
          ? '−${expense.amount.show()}'
          : expense.amount.show(),
      amountColor: paidInto ? ui.green : null,
      // What was actually paid abroad. Only rendered when there is one.
      detail: expense.isForeign
          ? expense.fxAmount!
                .formatAs(expense.fxCurrency!)
                .replaceFirst(RegExp(r'\.00$'), '')
          : null,
    );

    final radius = tinted ? 24.0 : 22.0;
    final body = switch (style) {
      ExpenseTileStyle.plain => row,
      ExpenseTileStyle.card || ExpenseTileStyle.solidCard => Container(
        padding: const EdgeInsets.fromLTRB(10, 0, 16, 0),
        decoration: BoxDecoration(
          color: ui.card,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: ui.cardShadow,
          border: ui.cardBorder,
        ),
        child: row,
      ),
      ExpenseTileStyle.tinted => Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
        decoration: BoxDecoration(
          color: Color.alphaBlend(tint(color, 13), ui.bg),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: row,
      ),
    };

    return Dismissible(
      key: ValueKey(expense.id),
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
      // No confirm dialog: the swipe is already deliberate, and a dialog on
      // every delete taxes the common case to guard the rare one. Undo
      // inverts that — one tap on the frequent path, and the mistake is
      // actually recoverable instead of merely warned about.
      onDismissed: (_) => _deleteWithUndo(context, ref, title),
      child: Squash(
        sx: 0.97,
        sy: 0.93,
        onTap: () => openQuickAddScreen(context, editing: expense),
        longPressHint: 'Show actions for this expense',
        onLongPress: () {
          HapticFeedback.selectionClick();
          _showActions(context, ref, title);
        },
        child: body,
      ),
    );
  }

  /// Deletes now, offers 5 seconds to take it back. Shared by the swipe and
  /// the actions sheet so there is exactly one delete path, and it is always
  /// the undoable one.
  void _deleteWithUndo(BuildContext context, WidgetRef ref, String title) {
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(expenseRepositoryProvider);
    repo.delete(expense.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "$title"'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => repo.restore(expense),
          ),
        ),
      );
  }

  /// Long-press menu. Exists for discoverability — a long-press that jumped
  /// straight into a copy worked, but nothing on screen ever taught that the
  /// gesture was there. Listing the actions makes the gesture self-teaching
  /// the first time it's found by accident.
  ///
  /// It also gives Delete a path that isn't a swipe, which matters for anyone
  /// who can't reliably perform a drag gesture.
  void _showActions(BuildContext context, WidgetRef ref, String title) {
    final when = DateFormat('d MMM y, h:mm a').format(expense.date);
    showUiSheet<void>(
      context,
      title: title,
      builder: (sheetContext) {
        void close() => Navigator.of(sheetContext).pop();
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  '${expense.amount.show()}, $when',
                  style: inter(14, 20, color: sheetContext.ui.dim),
                ),
              ),
              UiOption(
                icon: Icons.copy_rounded,
                title: 'Add again',
                subtitle: 'Same amount and category, dated today',
                onTap: () {
                  close();
                  openQuickAddScreen(context, duplicateOf: expense);
                },
              ),
              UiOption(
                icon: Icons.edit_rounded,
                title: 'Edit',
                onTap: () {
                  close();
                  openQuickAddScreen(context, editing: expense);
                },
              ),
              UiOption(
                icon: Icons.delete_rounded,
                title: 'Delete',
                danger: true,
                onTap: () {
                  close();
                  _deleteWithUndo(context, ref, title);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
