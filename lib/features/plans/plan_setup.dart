import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_look.dart';
import '../accounts/account_picker_sheet.dart';
import '../accounts/account_repository.dart';
import '../accounts/accounts_screen.dart' show showAccountEditSheet;
import 'invest_setup_screen.dart';
import 'loan_setup_screen.dart';
import 'plan_look.dart';
import 'plan_repository.dart';

/// Opens the form that fits the account: a loan's interest and EMI, or how an
/// investment grows.
Future<void> openPlanSetup(
  BuildContext context,
  AccountRow account, {
  AccountPlanRow? plan,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => account.isLiability
        ? LoanSetupScreen(account: account, plan: plan)
        : InvestSetupScreen(account: account, plan: plan),
  ),
);

/// On the page of a loan or investment that has nothing set up yet.
class PlanInvite extends StatelessWidget {
  const PlanInvite({super.key, required this.account});

  final AccountRow account;

  @override
  Widget build(BuildContext context) {
    final owed = account.isLiability;
    return UiCard(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      onTap: () => openPlanSetup(context, account),
      label: owed ? 'Track interest and EMI' : 'Choose how it grows',
      child: UiRow(
        leading: UiIconBox(
          owed ? Icons.percent_rounded : Icons.trending_up_rounded,
          accountColor(account),
          radius: 15,
          solid: true,
        ),
        title: owed ? 'Track interest and EMI' : 'Choose how it grows',
        subtitle: owed
            ? 'Added by itself every month'
            : 'Interest, market price or a fixed amount back',
        trailing: Icon(Icons.chevron_right_rounded, color: context.ui.dim),
      ),
    );
  }
}

/// The first card of both forms: whose plan this is and what is in it.
class PlanAmountCard extends StatelessWidget {
  const PlanAmountCard({
    super.key,
    required this.account,
    required this.label,
    required this.amount,
    required this.onTap,
  });

  final AccountRow account;
  final String label;
  final Money amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiCard(
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      onTap: onTap,
      label: '$label, ${amount.show()}. Tap to change',
      child: Row(
        children: [
          AccountBox(account, radius: 15, solid: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: inter(13, 18, color: ui.dim)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    amount.show(),
                    style: sora(26, 34, color: ui.text),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(Icons.edit_rounded, size: 20, color: ui.dim),
        ],
      ),
    );
  }
}

/// A figure with a minus and a plus. Tapping the figure types it exactly.
class PlanStepper extends StatelessWidget {
  const PlanStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onStep,
    this.onType,
    this.wide = false,
  });

  final String label;
  final String value;

  /// -1 or 1.
  final ValueChanged<int> onStep;
  final VoidCallback? onType;

  /// Full width, with the label between the buttons.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final caption = Text(
      label,
      textAlign: TextAlign.center,
      style: inter(13, 18, color: ui.dim),
    );
    final figure = Squash(
      onTap: onType,
      label: '$label, $value',
      hint: onType == null ? null : 'Type it exactly',
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: wide ? 32 : 44),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Pop(
              trigger: value,
              child: Text(
                value,
                maxLines: 1,
                style: wide
                    ? sora(24, 32, color: ui.text)
                    : sora(18, 26, color: ui.text),
              ),
            ),
          ),
        ),
      ),
    );
    Widget button(IconData icon, String verb, int by) => UiIconButton(
      icon: icon,
      label: '$label, $verb',
      background: ui.fill,
      iconSize: 20,
      onTap: () => onStep(by),
    );
    return UiCard(
      radius: 24,
      padding: EdgeInsets.all(wide ? 12 : 10),
      child: Column(
        children: [
          if (!wide) ...[caption, const SizedBox(height: 4)],
          Row(
            children: [
              button(Icons.remove_rounded, 'lower', -1),
              Expanded(
                child: wide ? Column(children: [caption, figure]) : figure,
              ),
              button(Icons.add_rounded, 'higher', 1),
            ],
          ),
        ],
      ),
    );
  }
}

/// Types a yearly rate. Resolves to basis points.
Future<int?> askRate(BuildContext context, int bps) async {
  final text = await showDialogField(
    context,
    icon: Icons.percent_rounded,
    title: 'Interest a year',
    initial: rateLabel(bps).replaceAll('%', ''),
    suffix: '%',
  );
  if (text == null) return null;
  final value = double.tryParse(text.replaceAll(',', '.'));
  if (value == null || value < 0 || value > 100) return null;
  return (value * 100).round();
}

/// One number typed on a card.
Future<String?> showDialogField(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String initial,
  String? suffix,
}) async {
  final controller = TextEditingController(text: initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: initial.length);
  final text = await showUiDialog<String>(
    context,
    builder: (dialog) => UiDialogCard(
      icon: icon,
      title: title,
      actions: [
        UiDialogButton(
          label: 'Cancel',
          onTap: () => Navigator.of(dialog).pop(),
        ),
        UiDialogButton(
          label: 'Use it',
          color: UiPalette.primaryDeep,
          onTap: () => Navigator.of(dialog).pop(controller.text),
        ),
      ],
      child: UiField(
        controller: controller,
        autofocus: true,
        suffix: suffix,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
    ),
  );
  // The card is still sliding away with the field in it.
  Future<void>.delayed(const Duration(seconds: 1), controller.dispose);
  return text;
}

/// A choice between two ways things can work, with a tick on the chosen one.
class PlanChoice extends StatelessWidget {
  const PlanChoice({
    super.key,
    required this.selected,
    required this.top,
    required this.title,
    required this.text,
    required this.onTap,
    this.bottom,
  });

  final bool selected;
  final Widget top;
  final String title;
  final String text;
  final Widget? bottom;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final d = context.calm ? Duration.zero : const Duration(milliseconds: 300);
    return Squash(
      onTap: onTap,
      selected: selected,
      sy: 0.93,
      child: AnimatedContainer(
        duration: d,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ui.card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: ui.cardShadow,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: selected
              ? Border.all(color: UiPalette.primary, width: 2.5)
              : ui.cardBorder,
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                top,
                const SizedBox(height: 6),
                Text(
                  title,
                  style: sora(15, 20, weight: FontWeight.w600, color: ui.text),
                ),
                const SizedBox(height: 6),
                Text(text, style: inter(13, 18, color: ui.text)),
                if (bottom != null) ...[
                  const Spacer(),
                  const SizedBox(height: 6),
                  bottom!,
                ],
              ],
            ),
            Positioned(
              top: -2,
              right: -2,
              child: AnimatedScale(
                scale: selected ? 1 : 0,
                duration: context.calm
                    ? Duration.zero
                    : const Duration(milliseconds: 500),
                curve: SpringCurve.bounce,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: UiPalette.primary,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Days of the month in one row, with the rest behind "More". 31 stands for
/// the last day.
class DayStrip extends StatelessWidget {
  const DayStrip({super.key, required this.day, required this.onChanged});

  final int day;
  final ValueChanged<int> onChanged;

  static const _usual = [1, 5, 7, 10, 15, 25];

  @override
  Widget build(BuildContext context) {
    // A day from the popup takes the last place, so the choice stays in view.
    final shown = _usual.contains(day)
        ? _usual
        : [..._usual.take(_usual.length - 1), day];
    return Row(
      children: [
        for (final d in shown) ...[
          Expanded(
            flex: d == 31 ? 14 : 10,
            child: _Day(
              label: d == 31 ? 'Last' : '$d',
              name: d == 31 ? 'Last day of the month' : 'Day $d',
              selected: d == day,
              onTap: () => onChanged(d),
            ),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          flex: 15,
          child: Builder(
            builder: (anchor) => _Day(
              label: 'More',
              name: 'More days',
              link: true,
              onTap: () async {
                final picked = await showUiPopup<int>(
                  context,
                  anchor: anchor,
                  title: 'Any day of the month',
                  height: 380,
                  builder: (popup) => _AllDays(
                    day: day,
                    onPick: (d) => Navigator.of(popup).pop(d),
                  ),
                );
                if (picked != null) onChanged(picked);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _AllDays extends StatelessWidget {
  const _AllDays({required this.day, required this.onPick});

  final int day;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 7.0;
      final w = (box.maxWidth - gap * 5) / 6;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (var d = 1; d <= 28; d++)
            SizedBox(
              width: w,
              child: _Day(
                label: '$d',
                name: 'Day $d',
                quiet: true,
                selected: d == day,
                onTap: () => onPick(d),
              ),
            ),
          SizedBox(
            width: w * 2 + gap - 0.01,
            child: _Day(
              label: 'Last',
              name: 'Last day of the month',
              quiet: true,
              selected: day == 31,
              onTap: () => onPick(31),
            ),
          ),
        ],
      );
    },
  );
}

class _Day extends StatelessWidget {
  const _Day({
    required this.label,
    required this.name,
    required this.onTap,
    this.selected = false,
    this.link = false,
    this.quiet = false,
  });

  final String label;
  final String name;
  final VoidCallback onTap;
  final bool selected;
  final bool link;

  /// Inside the popup: a flat fill instead of a card.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      label: name,
      selected: link ? null : selected,
      sx: 0.88,
      sy: 0.84,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: selected
              ? ui.text
              : quiet
              ? ui.popupFill
              : ui.card,
          borderRadius: BorderRadius.circular(15),
          boxShadow: quiet || selected ? null : ui.cardShadow,
          border: quiet || selected ? null : ui.cardBorder,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: inter(
              14,
              20,
              weight: FontWeight.w600,
              color: selected
                  ? ui.bg
                  : link
                  ? ui.primaryText
                  : ui.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// A settings row that opens something, with its value on the right.
class PlanRow extends StatelessWidget {
  const PlanRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.value,
  });

  final String title;
  final String subtitle;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      sx: 0.98,
      sy: 0.95,
      label: '$title, ${value == null ? '' : '$value, '}$subtitle',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: inter(
                      15,
                      20,
                      weight: FontWeight.w600,
                      color: ui.text,
                    ),
                  ),
                  Text(subtitle, style: inter(13, 18, color: ui.dim)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (value != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value!, style: sora(15, 20, color: ui.text)),
                ),
              )
            else
              Icon(Icons.chevron_right_rounded, size: 22, color: ui.dim),
          ],
        ),
      ),
    );
  }
}

/// Picks where a payment comes from. Null when dismissed.
Future<int?> pickPayFrom(
  BuildContext context, {
  required List<AccountRow> accounts,
  required Map<int, Money> balances,
  required int? selected,
  String title = 'Pay from',
}) => showAccountPickerSheet(
  context,
  title: title,
  accounts: accounts,
  selected: selected,
  allowNone: false,
  balances: balances,
);

/// The pencil on both forms: the account itself rather than its plan.
class EditAccountButton extends StatelessWidget {
  const EditAccountButton({super.key, required this.account});

  final AccountRow account;

  @override
  Widget build(BuildContext context) => UiIconButton(
    icon: Icons.edit_rounded,
    label: 'Edit account',
    onTap: () async {
      final navigator = Navigator.of(context);
      final result = await showAccountEditSheet(context, existing: account);
      // Archived: neither this form nor the page under it has a purpose now.
      if (result != null && result.archived) {
        navigator
          ..pop()
          ..pop();
      }
    },
  );
}

/// "Stop tracking", asked first. True when it was removed.
Future<bool> confirmStopPlan(
  BuildContext context,
  WidgetRef ref,
  AccountRow account,
) async {
  final yes = await confirmUi(
    context,
    icon: Icons.pause_rounded,
    color: const Color(0xFFB45309),
    title: 'Stop for ${account.name}?',
    message:
        'Nothing more will be added by itself. Everything added so far stays '
        'as it is.',
    keep: 'Keep going',
    action: 'Stop',
  );
  if (yes) await ref.read(planRepositoryProvider).remove(account.id);
  return yes;
}

/// Corrects [account]'s balance to [value] today: quietly, by its opening
/// balance, while it has no history, and with a dated entry once it does.
Future<void> correctBalance(
  WidgetRef ref,
  AccountRow account,
  Money value,
) async {
  final plans = ref.read(planRepositoryProvider);
  final h = await plans.history(account.id);
  if (h.moves.isEmpty) {
    await ref
        .read(accountRepositoryProvider)
        .update(account.id, openingBalance: value);
  } else {
    await plans.setValue(account.id, value, DateTime.now());
  }
}

/// Falling bars, the shape of interest over the life of a loan.
class MiniBars extends StatelessWidget {
  const MiniBars(this.heights, {super.key});

  /// Percent of the full height.
  final List<int> heights;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 42,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, h) in heights.indexed) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Container(
              height: math.max(2, 42 * h / 100),
              decoration: BoxDecoration(
                color: UiPalette.primary,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
