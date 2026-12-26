import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../expenses/expense_repository.dart';
import '../expenses/quick_add_screen.dart' show openQuickAddScreen;
import '../expenses/widgets/expense_tile.dart';
import '../home/dashboard_providers.dart' show categoriesByIdProvider;
import '../ledger/account_balance_provider.dart';
import '../ledger/income_screen.dart' show showIncomeEditSheet;
import '../ledger/ledger_repository.dart';
import '../ledger/transfer_screen.dart' show showTransferEditSheet;
import '../plans/plan_entry.dart';
import '../plans/plan_repository.dart';
import '../plans/plan_setup.dart';
import 'account_look.dart';
import 'account_repository.dart';
import 'accounts_screen.dart' show showAccountEditSheet;
import 'widgets/account_wallet.dart' show accountGradient;
import 'widgets/coming_in.dart';

const _pageSize = 100;

/// Every expense paid from one account, plus every ledger entry (income,
/// transfer) touching it, unioned into one timeline — the one screen in the
/// app where `Expenses` and `LedgerEntries` are ever combined (Phase 6; see
/// the "separate ledger table" decision in
/// `docs/superpowers/specs/2026-08-23-ux-and-ledger-design.md`). Reached by
/// tapping an account in [AccountsScreen]; editing is a button here, since
/// "see the account" is the more common intent behind a tap.
class AccountDetailScreen extends ConsumerStatefulWidget {
  const AccountDetailScreen({
    super.key,
    required this.account,
    this.byYear = false,
  });
  final AccountRow account;

  /// Opens on the whole year rather than this month.
  final bool byYear;

  @override
  ConsumerState<AccountDetailScreen> createState() =>
      _AccountDetailScreenState();
}

class _AccountDetailScreenState extends ConsumerState<AccountDetailScreen> {
  int _limit = _pageSize;
  ((DateTime, DateTime), List<ExpenseRow>)? _loaded;
  List<LedgerEntryRow> _entries = const [];
  late bool _byYear = widget.byYear;
  int _year = DateTime.now().year;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  (DateTime, DateTime) get _range {
    final now = DateTime.now();
    if (!_byYear) return monthBounds(now);
    return _year == now.year
        ? yearToDateBounds(now)
        : (DateTime(_year), DateTime(_year + 1));
  }

  void _onScroll() {
    final pos = _scrollController.position;
    if (pos.pixels < pos.maxScrollExtent - 400) return;
    // staleness-ok: reads the same page build() already watches, for pagination bookkeeping.
    final loaded = ref
        .read(_accountExpensesProvider((widget.account.id, _limit, _range)))
        .asData
        ?.value
        .length;
    if (loaded != null && loaded >= _limit) {
      setState(() => _limit += _pageSize);
    }
  }

  Future<void> _edit(AccountRow account) async {
    final result = await showAccountEditSheet(context, existing: account);
    // A plain save stays right here, reading updated values off the live
    // provider. Archiving leaves — there is nothing useful left to show for
    // an archived account.
    if (result != null && result.archived && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final range = _range;
    final id = widget.account.id;
    final expenseKey = (id, _limit, range);
    var expensesAsync = ref.watch(_accountExpensesProvider(expenseKey));
    // Keeps the list, and the place in it, while a longer page or another
    // period loads.
    if (expensesAsync.hasValue) {
      _loaded = (range, expensesAsync.value!);
    } else if (!expensesAsync.hasError && _loaded != null) {
      expensesAsync = AsyncData(_loaded!.$2);
    }
    // Another month or year loads behind the one still showing.
    final entries = ref.watch(_accountLedgerProvider((id, range)));
    if (entries.hasValue) _entries = entries.value!;
    final ledger = _entries;
    final byId = ref.watch(categoriesByIdProvider);
    final accountById = ref.watch(accountsByIdProvider);
    // Reads through the live provider so a save from the edit sheet reflects
    // immediately without leaving this screen — widget.account is just the
    // snapshot passed in at navigation time.
    final account = accountById[id] ?? widget.account;
    final asDebt = ref.watch(plansByAccountProvider)[id]?.kind == PlanKind.loan;

    final Widget? state = expensesAsync.when(
      loading: () => const SizedBox(height: 240, child: UiLoading()),
      error: (e, _) => UiError(
        message: "Couldn't load transactions.",
        onRetry: () => ref.invalidate(_accountExpensesProvider(expenseKey)),
      ),
      data: (expenses) => expenses.isEmpty && ledger.isEmpty
          ? UiEmpty(
              icon: Icons.receipt_long_rounded,
              message: !_byYear
                  ? 'No activity on this account this month.'
                  : _year == DateTime.now().year
                  ? 'No activity on this account this year.'
                  : 'No activity on this account in $_year.',
            )
          : null,
    );
    final days = state != null
        ? const <MapEntry<DateTime, List<Object>>>[]
        : _groupTimelineByDay(
            expensesAsync.value ?? const [],
            ledger,
          ).entries.toList();

    return UiLightStatusBar(
      child: Scaffold(
        body: Chain(
          turn: range,
          child: ListView.builder(
            controller: _scrollController,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.only(
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: 1 + (state == null ? days.length : 1),
            itemBuilder: (context, i) {
              if (i == 0) return _header(context, account, range, ledger);
              if (state != null) return Rise(index: 4, child: state);
              final day = days[i - 1];
              return Rise(
                // Another month or year brings its own days in.
                key: ValueKey((range, day.key)),
                index: i.clamp(1, 6) + 3,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: uiGutter),
                  child: Column(
                    children: [
                      UiSection(_heading(day.key), size: 15, top: 6),
                      UiCard(
                        radius: 24,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 2,
                        ),
                        child: UiDivided(
                          children: [
                            for (final item in day.value)
                              item is ExpenseRow
                                  ? ExpenseTile(
                                      key: ValueKey('e${item.id}'),
                                      expense: item,
                                      category: byId[item.categoryId],
                                      style: ExpenseTileStyle.plain,
                                      signed: true,
                                      paidInto: item.toAccountId == id,
                                      asDebt: asDebt,
                                    )
                                  : LedgerTile(
                                      key: ValueKey(
                                        'l${(item as LedgerEntryRow).id}',
                                      ),
                                      entry: item,
                                      thisAccountId: id,
                                      asDebt: asDebt,
                                      accountById: accountById,
                                    ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    AccountRow account,
    (DateTime, DateTime) range,
    List<LedgerEntryRow> ledger,
  ) {
    final ui = context.ui;
    final id = account.id;
    final balance = ref.watch(accountBalancesProvider)[id] ?? Money.zero;
    // A liability account still in debt reads "You owe ₹X" rather than a bare
    // negative "Balance" — paid off or overpaid, there's no debt left to call
    // out, so it falls back to a normal balance.
    final inDebt = account.isLiability && balance.minor < 0;
    final opening = account.openingBalance;
    final figures = _figures(account, range, ledger);
    final canTransfer =
        (ref.watch(activeAccountsProvider).value ?? const []).length > 1;
    final white = inter(14, 20, color: Colors.white);

    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: 120,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: account.type == AccountType.bank
                  ? const AngleGradient(
                      150,
                      colors: [
                        UiPalette.primaryDeep,
                        UiPalette.primary,
                        Color(0xFFA855C9),
                      ],
                      stops: [0, 0.6, 1.2],
                    )
                  : accountGradient(account, angle: 150),
            ),
          ),
        ),
        Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                uiGutter,
                MediaQuery.paddingOf(context).top,
                uiGutter,
                0,
              ),
              child: Column(
                children: [
                  UiTopBar(
                    title: account.name,
                    onColor: true,
                    actions: [
                      UiIconButton(
                        icon: Icons.edit_rounded,
                        label: 'Edit account',
                        background: glassOnColor,
                        color: Colors.white,
                        onTap: () => _edit(account),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(inDebt ? 'You owe' : 'Balance', style: white),
                  AccountBalance(
                    accountId: id,
                    text: (inDebt ? balance.abs() : balance).show(),
                  ),
                  if (account.isArchived)
                    Text('Archived', style: white)
                  else
                    ComingIn(
                      accountId: id,
                      fallback: Text(
                        opening.minor == 0
                            ? 'Opened empty'
                            : 'Opened with ${opening.show()}',
                        style: white,
                      ),
                    ),
                  const SizedBox(height: 20),
                  if (!account.isArchived) ...[
                    Row(
                      children: [
                        _action(
                          Icons.add_rounded,
                          'Expense',
                          () =>
                              openQuickAddScreen(context, initialAccountId: id),
                        ),
                        _action(
                          Icons.savings_rounded,
                          'Income',
                          () => showIncomeEditSheet(
                            context,
                            defaultAccountId: id,
                          ),
                        ),
                        if (canTransfer)
                          _action(
                            Icons.swap_horiz_rounded,
                            'Transfer',
                            () => showTransferEditSheet(
                              context,
                              defaultFromAccountId: id,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                  ],
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: ui.bg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(uiGutter, 18, uiGutter, 0),
              child: Column(
                children: inLine([
                  UiSegment(
                    labels: const ['This month', 'By year'],
                    index: _byYear ? 1 : 0,
                    onChanged: (i) => setState(() {
                      _byYear = i == 1;
                      _limit = _pageSize;
                    }),
                  ),
                  AnimatedSize(
                    duration: context.calm
                        ? Duration.zero
                        : const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _byYear
                        ? Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: _YearStep(
                              year: _year,
                              first: _firstYear(id),
                              onChanged: (y) => setState(() {
                                _year = y;
                                _limit = _pageSize;
                              }),
                            ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                  if (_canPlan(account)) ...[
                    const SizedBox(height: 12),
                    PlanInvite(account: account),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final (i, (label, amount, color))
                          in figures.indexed) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(child: _Figure(label, amount.show(), color)),
                      ],
                    ],
                  ),
                ]),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// The oldest year there is anything in; this year when there is nothing.
  int _firstYear(int id) {
    final first = ref.watch(accountFirstDateProvider(id)).value?.year;
    final now = DateTime.now().year;
    return first == null || first > now ? now : first;
  }

  /// The two totals for [range]: what was spent and came in, or for a loan or
  /// an investment what went into it and what it added by itself.
  List<(String, Money, Color)> _figures(
    AccountRow account,
    (DateTime, DateTime) range,
    List<LedgerEntryRow> ledger,
  ) {
    final ui = context.ui;
    final id = account.id;
    final income =
        ref.watch(incomeTotalsByAccountRangeProvider(range)).value?[id] ??
        Money.zero;
    final group = AccountGroup.of(account);
    if (group == AccountGroup.everyday || account.type == AccountType.card) {
      final spent =
          ref.watch(accountTotalsByRangeProvider(range)).value?[id] ??
          Money.zero;
      return [('Spent', spent, ui.text), ('Came in', income, ui.green)];
    }
    Money sum(bool Function(LedgerEntryRow) test) => Money.fromMinor(
      ledger.where(test).fold(0, (s, l) => s + l.amountMinor),
    );
    final paidIn =
        (ref.watch(paidIntoTotalsByAccountProvider(range)).value?[id] ??
            Money.zero) +
        income +
        sum(
          (l) => l.kind == LedgerEntryKind.transfer && l.counterAccountId == id,
        );
    if (group == AccountGroup.owed) {
      final interest = sum((l) => l.kind == LedgerEntryKind.interest);
      return [
        ('Paid', paidIn, ui.green),
        // Stored as what it does to the balance, so below zero.
        ('Interest', Money.fromMinor(-interest.minor), ui.red),
      ];
    }
    final earned = sum(
      (l) =>
          l.kind == LedgerEntryKind.interest ||
          l.kind == LedgerEntryKind.valuation,
    );
    return [
      ('Put in', paidIn, ui.text),
      (
        earned.minor < 0 ? 'Went down' : 'Earned',
        earned.abs(),
        earned.minor < 0 ? ui.red : ui.green,
      ),
    ];
  }

  /// A loan or an investment with nothing set up yet. A credit card is owed
  /// too, but has no EMI to follow.
  bool _canPlan(AccountRow a) =>
      !a.isArchived &&
      a.type != AccountType.card &&
      AccountGroup.of(a) != AccountGroup.everyday &&
      !ref.watch(plansByAccountProvider).containsKey(a.id);

  Widget _action(IconData icon, String label, VoidCallback onTap) => Expanded(
    child: Squash(
      onTap: onTap,
      label: label,
      sx: 0.9,
      sy: 0.86,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0x33FFFFFF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, size: 26, color: Colors.white),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            style: inter(14, 20, weight: FontWeight.w500, color: Colors.white),
          ),
        ],
      ),
    ),
  );
}

/// Steps through the years an account has anything in.
class _YearStep extends StatelessWidget {
  const _YearStep({
    required this.year,
    required this.first,
    required this.onChanged,
  });

  final int year;
  final int first;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    Widget button(IconData icon, String label, int by) {
      final to = year + by;
      final can = to >= first && to <= DateTime.now().year;
      return Semantics(
        enabled: can,
        child: Opacity(
          opacity: can ? 1 : 0.35,
          child: UiIconButton(
            icon: icon,
            label: label,
            background: ui.fill,
            onTap: () {
              if (can) onChanged(to);
            },
          ),
        ),
      );
    }

    return UiCard(
      radius: 24,
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          button(Icons.chevron_left_rounded, 'Year before', -1),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Center(
                child: SlideText(
                  '$year',
                  order: year,
                  style: sora(20, 28, color: ui.text),
                ),
              ),
            ),
          ),
          button(Icons.chevron_right_rounded, 'Year after', 1),
        ],
      ),
    );
  }
}

/// The big balance on an account's page, flying in from its card.
class AccountBalance extends StatelessWidget {
  const AccountBalance({
    super.key,
    required this.accountId,
    required this.text,
    this.size = 46,
  });

  final int accountId;
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Hero(
    tag: 'account-$accountId',
    // The plain figure while flying: a rolling one would start over.
    flightShuttleBuilder: (_, _, _, _, _) => Material(
      type: MaterialType.transparency,
      child: FittedBox(
        child: Text(
          text,
          maxLines: 1,
          style: sora(size, size * 1.3, color: Colors.white),
        ),
      ),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: RollingText(
          text,
          fromZero: false,
          style: sora(size, size * 1.3, color: Colors.white),
        ),
      ),
    ),
  );
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => UiCard(
    radius: 22,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: inter(13, 20, color: context.ui.dim)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: RollingText(
            value,
            fromZero: false,
            style: sora(20, 28, color: color),
          ),
        ),
      ],
    ),
  );
}

String _heading(DateTime day) {
  final label = relativeDayLabel(day);
  return label == 'Today' || label == 'Yesterday'
      ? label
      : DateFormat(
          day.year == DateTime.now().year ? 'd MMMM' : 'd MMMM y',
        ).format(day);
}

/// Merges expenses and ledger entries into day buckets, both already
/// date-desc from their own queries — a plain merge-sort by date, then
/// bucketed the same way `groupExpensesByDay` already does for expenses
/// alone.
Map<DateTime, List<Object>> _groupTimelineByDay(
  List<ExpenseRow> expenses,
  List<LedgerEntryRow> ledger,
) {
  final combined = <Object>[...expenses, ...ledger]
    ..sort((a, b) => _dateOf(b).compareTo(_dateOf(a)));
  final groups = <DateTime, List<Object>>{};
  for (final item in combined) {
    final d = _dateOf(item);
    final day = DateTime(d.year, d.month, d.day);
    groups.putIfAbsent(day, () => []).add(item);
  }
  return groups;
}

DateTime _dateOf(Object o) =>
    o is ExpenseRow ? o.date : (o as LedgerEntryRow).date;

/// Paginated expense list for one account, scoped to the current month or one
/// year per the screen's toggle.
final _accountExpensesProvider =
    StreamProvider.family<List<ExpenseRow>, (int, int, (DateTime, DateTime))>((
      ref,
      key,
    ) {
      final (accountId, limit, range) = key;
      return ref
          .watch(expenseRepositoryProvider)
          .watchInRange(
            range.$1,
            range.$2,
            limit: limit,
            accountIds: {accountId},
          );
    });

/// Every ledger entry touching one account within a range — unpaginated,
/// since income + transfers per account per month/year are naturally few
/// compared to expenses.
final _accountLedgerProvider =
    StreamProvider.family<List<LedgerEntryRow>, (int, (DateTime, DateTime))>((
      ref,
      key,
    ) {
      final (accountId, range) = key;
      return ref
          .watch(ledgerRepositoryProvider)
          .watchTouchingAccount(accountId, range.$1, range.$2);
    });
