import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_repository.dart';
import '../categories/category_repository.dart';
import '../ledger/account_balance_provider.dart';
import 'plan_look.dart';
import 'plan_math.dart';
import 'plan_past_screen.dart';
import 'plan_providers.dart';
import 'plan_repository.dart';
import 'plan_setup.dart';

/// A loan's interest and EMI: set once, then it runs itself.
class LoanSetupScreen extends ConsumerStatefulWidget {
  const LoanSetupScreen({super.key, required this.account, this.plan});

  final AccountRow account;
  final AccountPlanRow? plan;

  @override
  ConsumerState<LoanSetupScreen> createState() => _LoanSetupScreenState();
}

class _LoanSetupScreenState extends ConsumerState<LoanSetupScreen> {
  late final AccountPlanRow? _was = widget.plan;
  final _today = dayOf(DateTime.now());

  /// Null until corrected here; the account's own balance until then.
  int? _owedTyped;
  late int _bps = _was?.bpsOn(_today) ?? 850;
  late InterestMode _mode = _was?.interestMode ?? InterestMode.floating;
  late int _day = _was?.interestDay ?? 5;
  int _years = 5;

  /// The bank's own EMI, when it was typed rather than worked out.
  late int? _emiTyped = _was?.paymentMinor;
  late bool _autoPay = _was?.autoPay ?? true;
  late bool _spending = _was?.countAsSpending ?? true;
  late int? _from = _was?.payFromAccountId;
  late int? _category = _was?.spendingCategoryId;

  /// Nothing has been charged yet, so the first interest can still be on any
  /// day from today.
  bool _fresh = true;

  /// With today as the day: whether it begins next month instead.
  late bool _later =
      _was?.nextInterestDate != null &&
      _was!.nextInterestDate!.isAfter(firstOnDay(_today, _was.interestDay));

  /// A new loan that began before today: its earlier months come next.
  bool _earlier = false;
  bool _saving = false;
  bool _done = false;

  int _owed(int balance) => _owedTyped ?? (balance < 0 ? -balance : 0);

  Future<void> _editOwed(int owed) async {
    final amount = await showUiAmountSheet(
      context,
      initial: Money.fromMinor(owed),
      title: 'You owe today',
      action: 'Use this',
    );
    if (amount != null) setState(() => _owedTyped = amount.minor);
  }

  Future<void> _editEmi(int emi) async {
    final amount = await showUiAmountSheet(
      context,
      initial: Money.fromMinor(emi),
      title: "Your bank's EMI",
      action: 'Use this',
    );
    if (amount != null && amount.minor > 0) {
      setState(() => _emiTyped = amount.minor);
    }
  }

  Future<void> _pickCategory(List<CategoryRow> all, int? selected) async {
    final picked = await showUiSheet<int>(
      context,
      title: 'Count it under',
      builder: (sheet) => ListView(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        children: [
          for (final c in all)
            UiOption(
              leading: UiIconBox.category(
                c.icon,
                Color(c.colorValue),
                radius: 15,
              ),
              title: c.name,
              selected: c.id == selected,
              onTap: () => Navigator.of(sheet).pop(c.id),
            ),
        ],
      ),
    );
    if (picked != null) setState(() => _category = picked);
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final id = widget.account.id;
    final account = ref.watch(accountsByIdProvider)[id] ?? widget.account;
    final balances = ref.watch(accountBalancesProvider);
    final balance = balances[id]?.minor ?? 0;
    final accounts = ref.watch(accountsByIdProvider);
    final categories =
        ref.watch(activeCategoriesProvider).value ?? const <CategoryRow>[];
    final others = (ref.watch(activeAccountsProvider).value ?? const [])
        .where((a) => a.id != id && !a.isLiability)
        .toList();
    final rows = ref.watch(accountRowsProvider(id));
    _fresh =
        _was == null ||
        (_was.periodsPosted == 0 &&
            rows != null &&
            rows.entries.every((l) => l.kind != LedgerEntryKind.interest));
    _from ??=
        (others.where((a) => a.isDefault).firstOrNull ?? others.firstOrNull)
            ?.id;

    final owed = _owed(balance);
    final emi = _emiTyped ?? emiFor(owed, _bps, _years * 12);
    final first = _nextInterest();
    List<LoanMonth> ahead(InterestMode mode) => projectLoan(
      owed: owed,
      bps: _bps,
      mode: mode,
      payment: emi,
      firstDue: first,
      day: _day,
      periodsPosted: _was?.periodsPosted ?? 0,
      yearBase: _was?.yearBaseMinor ?? 0,
    );
    final chosen = ahead(_mode);
    final never = neverEnds(owed: owed, bps: _bps, payment: emi);
    final category = loanCategory(categories, _category);
    final from = accounts[_from];

    Widget cost(InterestMode mode) {
      final months = ahead(mode);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UiFigure(
            months.isEmpty ? '–' : rupees(months.last.interestSoFar).show(),
            style: sora(14, 18, color: ui.text),
          ),
          Text(
            months.isEmpty ? 'never ends' : 'interest, ${months.length} months',
            style: inter(13, 18, color: ui.text),
          ),
        ],
      );
    }

    return UiFooterPage(
      title: account.name,
      actions: [if (_was != null) EditAccountButton(account: account)],
      footer: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Row(
              children: [
                Expanded(
                  child: Squash(
                    onTap: () => _editEmi(emi),
                    label: 'EMI ${rupees(emi).show()}',
                    hint: "Type your bank's own EMI",
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Every month from ${dayLabel(first)}',
                          style: inter(13, 18, color: ui.dim),
                        ),
                        Row(
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: RollingText(
                                  rupees(emi).show(),
                                  fromZero: false,
                                  style: sora(24, 32, color: ui.text),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.edit_rounded, size: 16, color: ui.dim),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.44,
                  ),
                  child: chosen.isEmpty && !never
                      ? const SizedBox()
                      : never
                      ? Text(
                          "Doesn't cover the interest",
                          textAlign: TextAlign.right,
                          style: inter(
                            13,
                            18,
                            weight: FontWeight.w600,
                            color: ui.red,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${rupees(chosen.first.interest).show()} interest',
                              textAlign: TextAlign.right,
                              style: inter(
                                13,
                                20,
                                weight: FontWeight.w600,
                                color: ui.red,
                              ),
                            ),
                            Text(
                              '${rupees(chosen.first.paid - chosen.first.interest).show()} off the loan',
                              textAlign: TextAlign.right,
                              style: inter(
                                13,
                                20,
                                weight: FontWeight.w600,
                                color: ui.green,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          UiCta(
            label: _earlier ? 'Next, the earlier months' : 'Save loan',
            done: _done,
            onTap: _saving
                ? null
                : () => _save(owed, balance, emi, first, category?.id),
          ),
        ],
      ),
      children: [
        PlanAmountCard(
          account: account,
          label: 'You owe today',
          amount: rupees(owed),
          onTap: () => _editOwed(owed),
        ),
        const SizedBox(height: 12),
        EarlierMonths(
          account: account,
          isNew: _was == null,
          value: _earlier,
          onChanged: (v) => setState(() => _earlier = v),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: PlanStepper(
                label: 'Interest a year',
                value: rateLabel(_bps),
                onStep: (by) =>
                    setState(() => _bps = (_bps + by * 10).clamp(0, 5000)),
                onType: () async {
                  final bps = await askRate(context, _bps);
                  if (bps != null) setState(() => _bps = bps);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PlanStepper(
                label: 'Paid off in',
                value: _emiTyped == null
                    ? monthsLabel(_years * 12)
                    : never
                    ? '–'
                    : _short(chosen.length),
                onStep: (by) => setState(() {
                  // From a typed EMI, carry on from the nearest whole year.
                  if (_emiTyped != null && chosen.isNotEmpty) {
                    _years = by > 0
                        ? chosen.length ~/ 12
                        : (chosen.length / 12).ceil();
                  }
                  _emiTyped = null;
                  _years = (_years + by).clamp(1, 30);
                }),
              ),
            ),
          ],
        ),
        const UiFormLabel('How is interest worked out?'),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: PlanChoice(
                  selected: _mode == InterestMode.floating,
                  top: const MiniBars([
                    100, 92, 84, 75, 66, 57, 47, 36, 25, 13, //
                  ]),
                  title: 'Floating',
                  text: 'On what is left that month. It shrinks as you pay.',
                  bottom: cost(InterestMode.floating),
                  onTap: () => setState(() => _mode = InterestMode.floating),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PlanChoice(
                  selected: _mode == InterestMode.fixedYear,
                  top: const MiniBars([
                    100, 100, 100, 74, 74, 74, 46, 46, 46, 18, //
                  ]),
                  title: 'Fixed for the year',
                  text:
                      'Set once a year on what is left, then the same every '
                      'month.',
                  bottom: cost(InterestMode.fixedYear),
                  onTap: () => setState(() => _mode = InterestMode.fixedYear),
                ),
              ),
            ],
          ),
        ),
        const UiFormLabel('Interest is added every month on'),
        DayStrip(
          day: _day,
          onChanged: (d) => setState(() {
            _day = d;
            _later = false;
          }),
        ),
        if (_startsToday) ...[
          const UiFormLabel('Starting'),
          UiSegment(
            labels: ['Today', dayLabel(onDay(_today, _day, 1))],
            index: _later ? 1 : 0,
            onChanged: (i) => setState(() => _later = i == 1),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            _startsToday && !_later
                ? _autoPay
                      ? 'Interest and the first EMI are added as soon as you '
                            'save.'
                      : 'Interest is added as soon as you save.'
                : 'Next interest on ${dayLabel(first)}.',
            style: inter(13, 18, color: ui.dim),
          ),
        ),
        const UiFormLabel('EMI'),
        UiSettingsCard(
          children: [
            UiSwitchRow(
              title: 'Pay it for me',
              subtitle: 'Recorded on the same day',
              value: _autoPay,
              onChanged: (v) => setState(() => _autoPay = v),
            ),
            PlanRow(
              title: 'Paid from',
              subtitle: from?.name ?? 'Choose an account',
              onTap: () async {
                final picked = await pickPayFrom(
                  context,
                  accounts: others,
                  balances: balances,
                  selected: _from,
                );
                if (picked != null) setState(() => _from = picked);
              },
            ),
            UiSwitchRow(
              title: 'Count it as spending',
              subtitle: _spending
                  ? 'In reports and budgets'
                  : 'Only moved between your accounts',
              value: _spending,
              onChanged: (v) => setState(() => _spending = v),
            ),
            if (_spending && category != null)
              PlanRow(
                title: 'Category',
                subtitle: category.name,
                onTap: () => _pickCategory(categories, category.id),
              ),
          ],
        ),
        if (_was != null)
          UiTextButton(
            label: 'Stop tracking interest',
            color: ui.dim,
            height: 56,
            onTap: () async {
              final navigator = Navigator.of(context);
              if (await confirmStopPlan(context, ref, account)) {
                navigator.pop();
              }
            },
          ),
      ],
    );
  }

  bool get _startsToday => _fresh && firstOnDay(_today, _day) == _today;

  /// Before anything was charged: the first such day from today, today
  /// included. After that, a changed day stays in the month the next entry was
  /// due in, so no month is ever charged twice or skipped.
  DateTime _nextInterest() {
    final was = _was?.nextInterestDate;
    if (!_fresh && was != null) {
      return _day == _was!.interestDay ? was : onDay(was, _day);
    }
    // One still waiting from before today is left where it is.
    if (was != null && _day == _was!.interestDay && was.isBefore(_today)) {
      return was;
    }
    return _startsToday && _later
        ? onDay(_today, _day, 1)
        : firstOnDay(_today, _day);
  }

  /// "5 yrs 1 mo", for the narrow stepper.
  String _short(int months) {
    final y = months ~/ 12, m = months % 12;
    return y == 0
        ? '$m mo'
        : m == 0
        ? monthsLabel(months)
        : '${y}y ${m}m';
  }

  Future<void> _save(
    int owed,
    int balance,
    int emi,
    DateTime first,
    int? category,
  ) async {
    if (owed <= 0) {
      showUiToast(context, 'Enter how much you owe');
      return;
    }
    if (!_spending && _from == null) {
      showUiToast(context, 'Choose the account it is paid from');
      return;
    }
    setState(() => _saving = true);
    if (_owedTyped != null && _owedTyped != -balance) {
      await correctBalance(ref, widget.account, rupees(-owed));
    }
    final rates = _was == null
        ? [(from: _today, bps: _bps)]
        : _bps == _was.bpsOn(_today)
        ? _was.rateList
        : withRate(_was.rateList, _today, _bps);
    // The EMI falls on the same day as interest, in the month it was already
    // due in: one paid ahead stays paid, and one still waiting still waits.
    final wasPayment = _was?.nextPaymentDate;
    var payment =
        wasPayment == null ||
            // Nothing has happened yet, so both begin together.
            (_fresh && wasPayment == _was!.nextInterestDate)
        ? first
        : onDay(wasPayment, _day);
    // Switching this on is for what comes next, not for catching up on months
    // that may well have been paid already.
    if (_autoPay && _was?.autoPay == false) {
      while (payment.isBefore(_today)) {
        payment = onDay(payment, _day, 1);
      }
    }
    await ref
        .read(planRepositoryProvider)
        .save(
          AccountPlansCompanion(
            accountId: Value(widget.account.id),
            kind: const Value(PlanKind.loan),
            interestMode: Value(_mode),
            rates: Value(formatRates(rates)),
            everyMonths: const Value(1),
            interestDay: Value(_day),
            nextInterestDate: Value(first),
            startDate: Value(_was?.startDate ?? _today),
            startBalanceMinor: Value(_was?.startBalanceMinor ?? owed),
            // A newly chosen way of working it out starts its own year.
            periodsPosted: _was != null && _mode != _was.interestMode
                ? const Value(0)
                : const Value.absent(),
            paymentMinor: Value(emi),
            paymentDay: Value(_day),
            nextPaymentDate: Value(payment),
            payFromAccountId: Value(_from),
            autoPay: Value(_autoPay),
            countAsSpending: Value(_spending),
            spendingCategoryId: Value(category),
          ),
        );
    // Anything already due, today's included, goes in before the page shows.
    await ref.read(planRepositoryProvider).catchUp(DateTime.now());
    if (!mounted) return;
    if (_earlier) {
      await openPlanPast(context, widget.account, replace: true);
      return;
    }
    setState(() => _done = true);
    await closeAfterTick<void>(context);
  }
}
