import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_look.dart';
import '../accounts/account_repository.dart';
import '../ledger/account_balance_provider.dart';
import '../ledger/ledger_repository.dart'
    show growthTotalsByAccountRangeProvider;
import 'plan_look.dart';
import 'plan_math.dart';
import 'plan_past_screen.dart';
import 'plan_providers.dart';
import 'plan_repository.dart';
import 'plan_setup.dart';

/// How an investment grows: a known interest rate, or a value the user
/// updates.
class InvestSetupScreen extends ConsumerStatefulWidget {
  const InvestSetupScreen({super.key, required this.account, this.plan});

  final AccountRow account;
  final AccountPlanRow? plan;

  @override
  ConsumerState<InvestSetupScreen> createState() => _InvestSetupScreenState();
}

class _InvestSetupScreenState extends ConsumerState<InvestSetupScreen> {
  late final AccountPlanRow? _was = widget.plan;
  final _today = dayOf(DateTime.now());

  /// Null until corrected here.
  int? _valueTyped;
  int? _putInTyped;
  late PlanKind _kind = _was?.kind ?? _guess();
  late int _bps = _was != null && _was.rates.isNotEmpty
      ? _was.bpsOn(_today)
      : 710;
  late int _every = _was?.everyMonths ?? 12;
  late DateTime _credit =
      _was?.nextInterestDate ?? nextCredit(_today, every: _every, day: 31);
  bool _monthEnd = true;

  /// Whether interest counts from the start of the current period rather than
  /// from this month (a new plan), or a changed rate does (an existing one).
  late bool _fromStart = _was == null;
  late int? _deposit = _was?.autoPay == true ? _was!.paymentMinor : null;
  late int _depositDay = _was?.paymentDay ?? 5;
  late int? _from = _was?.payFromAccountId;
  late bool _remind = _was?.remindToUpdate ?? true;
  late int? _estimate = _was?.estimateBps;

  /// A new one that began before today: its earlier months come next.
  bool _earlier = false;
  bool _saving = false;
  bool _done = false;

  /// Shares and pension funds have a price; the rest usually pay interest.
  PlanKind _guess() {
    final name = '${widget.account.name} ${widget.account.customTypeName}'
        .toLowerCase();
    return RegExp(
          r'\b(nps|shares?|stocks?|mutual|funds?|equity|sip|elss|gold|demat|'
          r'crypto)\b',
        ).hasMatch(name)
        ? PlanKind.market
        : PlanKind.steady;
  }

  /// First month of the period [_credit] closes.
  DateTime get _periodStart =>
      DateTime(_credit.year, _credit.month - _every + 1);

  /// The first month whose interest hasn't been added yet.
  DateTime get _countFrom {
    final was = _was?.interestFrom;
    if (was != null) return was;
    return _fromStart ? _periodStart : monthOf(_today);
  }

  bool get _rateChanged =>
      _was != null && _was.rates.isNotEmpty && _bps != _was.bpsOn(_today);

  List<RateFrom> get _rates {
    if (_was == null || _was.rates.isEmpty) {
      return [(from: _countFrom, bps: _bps)];
    }
    if (!_rateChanged) return _was.rateList;
    return withRate(
      _was.rateList,
      _fromStart ? _countFrom : monthOf(_today),
      _bps,
    );
  }

  Future<void> _pickCredit() async {
    final picked = await showDatePicker(
      context: context,
      helpText: 'Next interest day',
      initialDate: _credit,
      firstDate: _today.add(const Duration(days: 1)),
      lastDate: DateTime(_today.year + 1, _today.month, _today.day),
    );
    if (picked == null) return;
    setState(() {
      _credit = picked;
      _monthEnd = picked.day == DateTime(picked.year, picked.month + 1, 0).day;
    });
  }

  Future<void> _editAmount(
    String title,
    int current,
    ValueChanged<int> then,
  ) async {
    final amount = await showUiAmountSheet(
      context,
      initial: Money.fromMinor(current),
      title: title,
      action: 'Use this',
    );
    if (amount != null) setState(() => then(amount.minor));
  }

  @override
  void initState() {
    super.initState();
    if (_was != null) _monthEnd = _was.interestDay == 31;
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final id = widget.account.id;
    final accounts = ref.watch(accountsByIdProvider);
    final account = accounts[id] ?? widget.account;
    final balances = ref.watch(accountBalancesProvider);
    final balance = balances[id]?.minor ?? 0;
    final growth =
        ref
            .watch(growthTotalsByAccountRangeProvider(allTimeRange()))
            .value?[id]
            ?.minor ??
        0;
    final rows = ref.watch(accountRowsProvider(id));
    final others = (ref.watch(activeAccountsProvider).value ?? const [])
        .where((a) => a.id != id && !a.isLiability)
        .toList();
    _from ??=
        (others.where((a) => a.isDefault).firstOrNull ?? others.firstOrNull)
            ?.id;
    final from = accounts[_from];

    final value = _valueTyped ?? balance;
    final putIn =
        _putInTyped ??
        (balance - growth - (_was?.earnedBeforeMinor ?? 0)).clamp(0, 1 << 60);
    final steady = _kind == PlanKind.steady;

    final expected = expectedInterest(
      // A corrected value is taken as having been there all along.
      opening: account.openingBalanceMinor + (value - balance),
      moves: movementsOf(
        id,
        rows?.expenses ?? const [],
        rows?.entries ?? const [],
      ),
      rates: _rates,
      from: _countFrom,
      now: _today,
      due: _credit,
      deposit: _deposit ?? 0,
    );
    final starts = monthOf(_periodStart).isBefore(monthOf(_today));

    return UiFooterPage(
      title: account.name,
      actions: [if (_was != null) EditAccountButton(account: account)],
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  steady
                      ? 'Next interest, ${dayLabel(_credit)}'
                      : 'You update the value',
                  style: inter(13, 18, color: ui.dim),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: steady
                      ? RollingText(
                          rupees(expected).show(),
                          fromZero: false,
                          style: sora(24, 32, color: ui.text),
                        )
                      : Text(
                          _remind
                              ? 'Next on ${dayLabel(nextOnDay(_today, 1))}'
                              : 'Whenever you like',
                          style: sora(24, 32, color: ui.text),
                        ),
                ),
              ],
            ),
          ),
          UiCta(
            label: _earlier ? 'Next, the earlier months' : 'Save',
            done: _done,
            onTap: _saving ? null : () => _save(value, balance, putIn, growth),
          ),
        ],
      ),
      children: [
        PlanAmountCard(
          account: account,
          label: steady ? 'In it today' : 'Worth today',
          amount: rupees(value),
          onTap: () => _editAmount(
            steady ? 'In it today' : 'Worth today',
            value,
            (v) => _valueTyped = v,
          ),
        ),
        const SizedBox(height: 12),
        UiSettingsCard(
          children: [
            PlanRow(
              title: 'You put in',
              subtitle: value == putIn
                  ? 'The rest shows as what it earned'
                  : '${rupees((value - putIn).abs()).show()} '
                        '${value >= putIn ? 'is what it earned' : 'is what it lost'}',
              value: rupees(putIn).show(),
              onTap: () => _editAmount(
                'How much did you put in?',
                putIn,
                (v) => _putInTyped = v,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        EarlierMonths(
          account: account,
          isNew: _was == null,
          value: _earlier,
          onChanged: (v) => setState(() => _earlier = v),
        ),
        const UiFormLabel('How does it grow?'),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: PlanChoice(
                  selected: steady,
                  top: Icon(
                    Icons.percent_rounded,
                    size: 26,
                    color: ui.primaryText,
                  ),
                  title: 'Steady interest',
                  text: 'PPF, fixed deposits, savings accounts',
                  onTap: () => setState(() => _kind = PlanKind.steady),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PlanChoice(
                  selected: !steady,
                  top: Icon(
                    Icons.show_chart_rounded,
                    size: 26,
                    color: ui.primaryText,
                  ),
                  title: 'Market price',
                  text: 'NPS, shares, mutual funds',
                  onTap: () => setState(() => _kind = PlanKind.market),
                ),
              ),
            ],
          ),
        ),
        if (steady) ...[
          const UiFormLabel('Interest'),
          PlanStepper(
            label: 'A year, on everything in it',
            value: rateLabel(_bps),
            wide: true,
            onStep: (by) =>
                setState(() => _bps = (_bps + by * 10).clamp(0, 5000)),
            onType: () async {
              final bps = await askRate(context, _bps);
              if (bps != null) setState(() => _bps = bps);
            },
          ),
          // Interest that lands once a year has to know which months a new
          // rate covers.
          if (_rateChanged && _countFrom.isBefore(monthOf(_today))) ...[
            const SizedBox(height: 12),
            UiSegment(
              labels: ['From this month', 'Since ${dayLabel(_countFrom)}'],
              index: _fromStart ? 1 : 0,
              onChanged: (i) => setState(() => _fromStart = i == 1),
            ),
          ],
          const UiFormLabel('Added to the balance'),
          UiSegment(
            labels: const ['Every month', '3 months', 'Once a year'],
            index: switch (_every) {
              1 => 0,
              3 => 1,
              _ => 2,
            },
            onChanged: (i) => setState(() {
              _every = const [1, 3, 12][i];
              _credit = nextCredit(_today, every: _every, day: 31);
              _monthEnd = true;
            }),
          ),
        ],
        const SizedBox(height: 12),
        UiSettingsCard(
          children: [
            if (steady) ...[
              PlanRow(
                title: 'On ${dayLabel(_credit)}',
                subtitle: 'Change the day',
                onTap: _pickCredit,
              ),
              if (_was?.interestFrom == null && starts)
                UiSwitchRow(
                  title: 'Count from ${dayLabel(_periodStart)}',
                  subtitle: 'Off if your bank already added it up to now',
                  value: _fromStart,
                  onChanged: (v) => setState(() => _fromStart = v),
                ),
            ] else ...[
              UiSwitchRow(
                title: 'Remind me to update the value',
                subtitle: 'On the 1st of every month',
                value: _remind,
                onChanged: (v) => setState(() => _remind = v),
              ),
              UiSwitchRow(
                title: 'Estimate in between',
                subtitle: _estimate == null
                    ? 'Shows a guess, never added to the balance'
                    : 'Shows ${rateLabel(_estimate!)} a year as a guess, never '
                          'added to the balance',
                value: _estimate != null,
                onChanged: (v) async {
                  if (!v) return setState(() => _estimate = null);
                  final bps = await askRate(context, 1000);
                  if (bps != null) setState(() => _estimate = bps);
                },
              ),
            ],
            PlanRow(
              title: 'Monthly deposit',
              subtitle: _deposit == null || from == null
                  ? 'Moves money in by itself'
                  : 'From ${from.name}, on ${_dayName(_depositDay)}',
              value: _deposit == null ? 'Off' : rupees(_deposit!).show(),
              onTap: () => _editDeposit(others, balances),
            ),
          ],
        ),
        if (steady)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: Text(
              'Money added by the ${countsByDay}th earns that month’s '
              'interest, as with a PPF.',
              style: inter(13, 18, color: ui.dim),
            ),
          ),
        if (_was != null)
          UiTextButton(
            label: 'Stop tracking growth',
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

  String _dayName(int d) {
    if (d == 31) return 'the last day';
    final end = d % 100 ~/ 10 == 1
        ? 'th'
        : switch (d % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return 'the $d$end';
  }

  Future<void> _editDeposit(
    List<AccountRow> others,
    Map<int, Money> balances,
  ) => showUiSheet<void>(
    context,
    title: 'Monthly deposit',
    builder: (sheet) {
      var amount = seedAmount(rupees(_deposit ?? 0));
      var day = _depositDay;
      var from = _from;
      return StatefulBuilder(
        builder: (context, set) {
          final account = others.where((a) => a.id == from).firstOrNull;
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: UiAmount(amount)),
                UiKeypad(
                  onKey: (k) => set(() => amount = applyAmountKey(amount, k)),
                ),
                const SizedBox(height: 10),
                DayStrip(day: day, onChanged: (d) => set(() => day = d)),
                Squash(
                  sx: 0.98,
                  sy: 0.95,
                  onTap: () async {
                    final picked = await pickPayFrom(
                      context,
                      accounts: others,
                      balances: balances,
                      selected: from,
                    );
                    if (picked != null) set(() => from = picked);
                  },
                  child: UiRow(
                    leading: account == null
                        ? null
                        : AccountBox(account, radius: 15),
                    title: account?.name ?? 'Choose an account',
                    subtitle: 'Where it comes from',
                    trailing: Icon(
                      Icons.expand_more_rounded,
                      color: context.ui.dim,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                UiCta(
                  label: 'Use this',
                  onTap: () {
                    final minor = Money.parse(amount).minor;
                    if (minor > 0 && from == null) {
                      showUiToast(context, 'Choose where it comes from');
                      return;
                    }
                    setState(() {
                      _deposit = minor <= 0 ? null : minor;
                      _depositDay = day;
                      _from = from;
                    });
                    Navigator.of(sheet).pop();
                  },
                ),
              ],
            ),
          );
        },
      );
    },
  );

  Future<void> _save(int value, int balance, int putIn, int growth) async {
    setState(() => _saving = true);
    if (value != balance) {
      await correctBalance(ref, widget.account, rupees(value));
    }
    // Correcting an account with history adds an entry, which counts as
    // growth from now on.
    final h = await ref.read(planRepositoryProvider).history(widget.account.id);
    final corrected = h.moves.isEmpty ? 0 : value - balance;
    final steady = _kind == PlanKind.steady;
    // The next deposit stays in the month it was due in.
    final wasDeposit = _was?.autoPay == true ? _was!.nextPaymentDate : null;
    await ref
        .read(planRepositoryProvider)
        .save(
          AccountPlansCompanion(
            accountId: Value(widget.account.id),
            kind: Value(_kind),
            rates: Value(steady ? formatRates(_rates) : ''),
            everyMonths: Value(_every),
            interestDay: Value(_monthEnd ? 31 : _credit.day),
            nextInterestDate: Value(steady ? _credit : null),
            interestFrom: Value(steady ? _countFrom : null),
            startDate: Value(_was?.startDate ?? _today),
            startBalanceMinor: Value(_was?.startBalanceMinor ?? value),
            paymentMinor: Value(_deposit),
            paymentDay: Value(_depositDay),
            nextPaymentDate: Value(
              _deposit == null
                  ? null
                  : wasDeposit != null
                  ? onDay(wasDeposit, _depositDay)
                  : nextOnDay(_today, _depositDay),
            ),
            payFromAccountId: Value(_from),
            autoPay: Value(_deposit != null),
            countAsSpending: const Value(false),
            earnedBeforeMinor: Value(value - putIn - growth - corrected),
            remindToUpdate: Value(!steady && _remind),
            estimateBps: Value(steady ? null : _estimate),
          ),
        );
    ref.invalidate(planCatchUpProvider);
    if (!mounted) return;
    if (_earlier) {
      await openPlanPast(context, widget.account, replace: true);
      return;
    }
    setState(() => _done = true);
    await closeAfterTick<void>(context);
  }
}
