import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_detail_screen.dart';
import '../accounts/account_look.dart';
import '../accounts/account_repository.dart';
import '../ledger/account_balance_provider.dart';
import 'entry_sheet.dart';
import 'invest_screen.dart' show InvestPage, SplitBar;
import 'loan_screen.dart' show payLoan;
import 'plan_history.dart';
import 'plan_look.dart';
import 'plan_math.dart';
import 'plan_providers.dart';
import 'plan_repository.dart';
import 'plan_setup.dart';

/// An LIC policy, or a deposit with a set amount at the end: what has been
/// paid in, what is still to pay, and what comes back when.
class PayoutScreen extends ConsumerWidget {
  const PayoutScreen({super.key, required this.account, required this.plan});

  final AccountRow account;
  final AccountPlanRow plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final id = this.account.id;
    final account = ref.watch(accountsByIdProvider)[id] ?? this.account;
    final balance = ref.watch(accountBalancesProvider)[id]?.minor ?? 0;
    final rows = ref.watch(accountRowsProvider(id));
    final today = dayOf(DateTime.now());

    final each = plan.paymentMinor ?? 0;
    final next = plan.nextPaymentDate;
    final left = paymentsLeft(plan);
    final total = balance + left * each;
    final back = plan.maturesMinor ?? 0;
    final on = plan.maturesOn ?? today;
    final paidOut = isPaidOut(plan, balance);
    final ready = !paidOut && !on.isAfter(today);
    final extra = back - total;
    final white = inter(14, 20, color: Colors.white);

    return InvestPage(
      account: account,
      plan: plan,
      setupLabel: 'What you pay and get back',
      header: [
        Text(paidOut ? 'In it now' : 'Paid in so far', style: white),
        AccountBalance(accountId: id, text: rupees(balance).show(), size: 44),
        if (!paidOut && left > 0) ...[
          const SizedBox(height: 16),
          SplitBar(putIn: balance, earned: left * each, rest: glassOnColor),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(
                  left == 1 ? '1 payment left' : '$left payments left',
                  style: white,
                ),
              ),
              Text(
                '${rupees(left * each).show()} to go',
                style: inter(
                  14,
                  20,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ] else if (!paidOut) ...[
          const SizedBox(height: 6),
          Text('Everything is paid in', style: white),
        ],
      ],
      children: [
        Rise(
          child: paidOut
              ? PayoutResult(plan: plan, rows: rows, accountId: id)
              : UiCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        ready ? 'Your money is due back' : 'You get back',
                        style: inter(13, 18, color: ui.dim),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: RollingText(
                          rupees(back).show(),
                          style: sora(30, 40, color: ui.text),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ready
                            ? 'It was due on ${fullDay(on)}'
                            : 'On ${fullDay(on)}, ${untilDay(today, on)}',
                        style: inter(14, 20, color: ui.text),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: tint(
                            extra < 0
                                ? const Color(0xFFF43F5E)
                                : UiPalette.greenFill,
                            14,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          backAgainst(back, total),
                          style: inter(14, 20, color: ui.text),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        if (!paidOut && next != null) ...[
          const SizedBox(height: 12),
          Rise(
            index: 1,
            child: UiCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: UiRow(
                leading: UiIconBox(
                  Icons.calendar_month_rounded,
                  accountColor(account),
                ),
                title: next.isBefore(today)
                    ? 'Payment waiting'
                    : 'Next payment',
                subtitle: next.isBefore(today)
                    ? 'Was due ${dayLabel(next)}'
                    : '${daysUntil(next, today)}, ${dayLabel(next)}',
                subtitleColor: next.isBefore(today) ? ui.red : null,
                amount: rupees(each).show(),
                detail: plan.autoPay ? 'paid for you' : null,
              ),
            ),
          ),
        ],
        if (!paidOut) ...[
          const SizedBox(height: 12),
          if (ready)
            UiCta(
              label: 'I got the money',
              onTap: () => _receive(context, account, plan),
            )
          else if (next != null)
            UiCta(
              label: 'Pay now',
              onTap: () => payLoan(context, ref, account, plan),
            ),
          if (!ready)
            UiTextButton(
              label: 'It came back early',
              color: ui.dim,
              onTap: () => _receive(context, account, plan),
            ),
        ],
        if (rows != null)
          PlanHistory(
            accountId: id,
            rows: rows,
            onAll: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    AccountDetailScreen(account: account, byYear: true),
              ),
            ),
          ),
      ],
    );
  }
}

/// "in 8 years 5 months", or in days once it is less than a month away.
String untilDay(DateTime today, DateTime on) {
  final months =
      (on.year - today.year) * 12 +
      on.month -
      today.month -
      (on.day < today.day ? 1 : 0);
  return months <= 0
      ? daysUntil(on, today).replaceFirst('In', 'in').toLowerCase()
      : 'in ${monthsLabel(months)}';
}

/// What came back, and where it went.
class PayoutResult extends ConsumerWidget {
  const PayoutResult({
    super.key,
    required this.plan,
    required this.rows,
    required this.accountId,
  });

  final AccountPlanRow plan;
  final AccountRows? rows;
  final int accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final entries = rows?.entries ?? const <LedgerEntryRow>[];
    // Newest first, so the first one out is the one that closed it.
    final out = entries
        .where(
          (l) => l.kind == LedgerEntryKind.transfer && l.accountId == accountId,
        )
        .firstOrNull;
    final to = ref.watch(accountsByIdProvider)[out?.counterAccountId]?.name;
    final earned = growthOf(
      accountId,
      entries,
    ).fold<int>(0, (s, m) => s + m.delta);
    final got = out?.amountMinor ?? 0;
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('You got back', style: inter(13, 18, color: ui.dim)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RollingText(
              rupees(got).show(),
              style: sora(30, 40, color: ui.text),
            ),
          ),
          Text(
            [
              'On ${fullDay(plan.paidOutOn!)}',
              if (to != null) 'into $to',
            ].join(', '),
            style: inter(14, 20, color: ui.text),
          ),
          const SizedBox(height: 6),
          Text(
            backAgainst(got, got - earned, done: true),
            style: inter(
              14,
              20,
              weight: FontWeight.w600,
              color: earned < 0 ? ui.red : ui.green,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _receive(
  BuildContext context,
  AccountRow account,
  AccountPlanRow plan,
) => showUiSheet<void>(
  context,
  title: 'How much came back?',
  builder: (_) => _ReceiveSheet(account: account, plan: plan),
);

class _ReceiveSheet extends ConsumerStatefulWidget {
  const _ReceiveSheet({required this.account, required this.plan});

  final AccountRow account;
  final AccountPlanRow plan;

  @override
  ConsumerState<_ReceiveSheet> createState() => _ReceiveSheetState();
}

class _ReceiveSheetState extends ConsumerState<_ReceiveSheet> {
  final _today = dayOf(DateTime.now());
  late String _amount = seedAmount(rupees(widget.plan.maturesMinor ?? 0));
  late DateTime _date =
      widget.plan.maturesOn != null && widget.plan.maturesOn!.isBefore(_today)
      ? dayOf(widget.plan.maturesOn!)
      : _today;
  late int? _to = widget.plan.payFromAccountId;
  bool _saving = false;
  bool _done = false;

  Future<void> _save() async {
    final amount = Money.parse(_amount);
    if (amount.minor <= 0) {
      showUiToast(context, 'Enter how much came back');
      return;
    }
    if (_to == null) {
      showUiToast(context, 'Choose the account it went to');
      return;
    }
    setState(() => _saving = true);
    await ref
        .read(planRepositoryProvider)
        .payOut(widget.account.id, amount, _date, to: _to!);
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick<void>(context);
  }

  @override
  Widget build(BuildContext context) {
    final others = (ref.watch(activeAccountsProvider).value ?? const [])
        .where((a) => a.id != widget.account.id && !a.isLiability)
        .toList();
    if (others.every((a) => a.id != _to)) {
      _to = (others.where((a) => a.isDefault).firstOrNull ?? others.firstOrNull)
          ?.id;
    }
    final to = ref.watch(accountsByIdProvider)[_to];
    final balances = ref.watch(accountBalancesProvider);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UiAmount(_amount),
          const SizedBox(height: 8),
          DayChip(
            date: _date,
            first: DateTime(_today.year - 40),
            last: _today,
            onChanged: (d) => setState(() => _date = d),
          ),
          const SizedBox(height: 8),
          UiKeypad(
            onKey: (k) => setState(() => _amount = applyAmountKey(_amount, k)),
          ),
          const SizedBox(height: 8),
          Squash(
            sx: 0.98,
            sy: 0.95,
            onTap: () async {
              final picked = await pickPayFrom(
                context,
                accounts: others,
                balances: balances,
                selected: _to,
                title: 'Where did it go?',
              );
              if (picked != null) setState(() => _to = picked);
            },
            child: UiRow(
              leading: to == null ? null : AccountBox(to, radius: 15),
              title: to?.name ?? 'Choose an account',
              subtitle: 'Where it went',
              trailing: Icon(Icons.expand_more_rounded, color: context.ui.dim),
            ),
          ),
          const SizedBox(height: 8),
          UiCta(label: 'Save', done: _done, onTap: _saving ? null : _save),
        ],
      ),
    );
  }
}

/// How much more or less [back] is than the [paid] that went in.
String backAgainst(int back, int paid, {bool done = false}) {
  final more = back - paid;
  final what = done
      ? 'you put in'
      : 'the ${rupees(math.max(0, paid)).show()} you pay in';
  return more == 0
      ? 'The same as $what'
      : '${rupees(more.abs()).show()} ${more > 0 ? 'more' : 'less'} than $what';
}
