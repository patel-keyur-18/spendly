import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../expenses/expense_repository.dart' show monthBounds;
import '../ledger/account_balance_provider.dart';
import '../ledger/ledger_repository.dart';
import '../ledger/transfer_screen.dart' show showTransferEditSheet;
import '../plans/loan_screen.dart' show payLoan;
import '../plans/plan_look.dart';
import '../plans/plan_repository.dart';
import 'account_look.dart';
import 'account_page.dart';
import 'account_repository.dart';
import 'widgets/account_wallet.dart';

export 'account_page.dart' show openAccount;

/// Curated emoji set for a custom account type's icon (schema v20) — themed
/// for what an account IS (a loan, a goal, a fund), not what it's spent on
/// like Categories' set is. No emoji-keyboard dependency, same reasoning as
/// `category_edit_screen.dart`'s own list.
const _accountIconChoices = [
  '🏦',
  '💳',
  '💰',
  '🪙',
  '📈',
  '📉',
  '🏠',
  '🚗',
  '🎓',
  '🛡️',
  '💼',
  '👴',
  '🎯',
  '🔑',
  '📦',
  '🌱',
  '♻️',
  '🧾',
  '💸',
  '🏆',
  '🎁',
  '👶',
  '🐷',
  '⚡',
  '🏥',
  '✈️',
  '📱',
  '🌍',
  '🔒',
  '🏢',
];

/// Section-heading label per type — fixed per built-in type, or a single
/// shared "Custom" bucket for every custom-type account regardless of its
/// own individual name (see [accountTypeLabel] for that).
String _typeLabel(AccountType t) => switch (t) {
  AccountType.cash => 'Cash',
  AccountType.bank => 'Bank',
  AccountType.card => 'Card',
  AccountType.wallet => 'Wallet',
  AccountType.custom => 'Custom',
};

/// The label to show for one specific account — unlike [_typeLabel], this
/// reads the account's own [AccountRow.customTypeName] for a custom account
/// instead of collapsing every custom account to the same "Custom" text, so
/// individual accounts don't lose that detail just because they share a
/// section heading.
String accountTypeLabel(AccountRow account) {
  if (account.type != AccountType.custom) return _typeLabel(account.type);
  final name = account.customTypeName;
  return name != null && name.isNotEmpty ? name : 'Custom';
}

/// Accounts: everything held and everything owed (schema v12), under a heading
/// for each type. Each section is a wallet of cards that all show their name
/// and balance at once; a long one folds behind "Show more".
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  /// The card pulled out; the first one until something is tapped.
  int? _open;
  bool _touched = false;

  /// Sections opened out to show every card.
  final _all = <String>{};

  /// How many cards a folded section shows. One more than that isn't worth a
  /// button, so it only folds from two more.
  static const _shown = 4;

  @override
  Widget build(BuildContext context) {
    const title = 'Accounts';
    final all = ref.watch(allAccountsProvider);
    final active = [
      for (final a in all.value ?? const <AccountRow>[])
        if (!a.isArchived) a,
    ];
    final actions = [
      // Nothing to move money between with only one account.
      if (active.length > 1)
        UiIconButton(
          icon: Icons.swap_horiz_rounded,
          label: 'Transfer money',
          onTap: () => showTransferEditSheet(context),
        ),
      UiIconButton(
        icon: Icons.add_rounded,
        label: 'Add an account',
        onTap: () => showAccountEditSheet(context),
      ),
    ];
    return all.when(
      loading: () =>
          UiStatePage(title: title, actions: actions, child: const UiLoading()),
      error: (e, _) => UiStatePage(
        title: title,
        actions: actions,
        child: UiError(
          message: "Couldn't load accounts.",
          onRetry: () => ref.invalidate(allAccountsProvider),
        ),
      ),
      data: (accounts) {
        final archived = [
          for (final a in accounts)
            if (a.isArchived) a,
        ];
        final archivedLink = archived.isEmpty
            ? null
            : UiTextButton(
                label: archived.length == 1
                    ? '1 archived account'
                    : '${archived.length} archived accounts',
                height: 56,
                onTap: () => _showArchived(archived),
              );
        if (active.isEmpty) {
          return UiStatePage(
            title: title,
            actions: actions,
            child: Column(
              children: [
                Expanded(
                  child: UiEmpty(
                    icon: Icons.account_balance_wallet_rounded,
                    message:
                        'No accounts yet. Add your cash, bank, card or '
                        'wallet to see what is in each.',
                    action: 'Add an account',
                    onAction: () => showAccountEditSheet(context),
                  ),
                ),
                ?archivedLink,
              ],
            ),
          );
        }
        return UiPage(
          title: title,
          actions: actions,
          children: [..._groups(active), ?archivedLink],
        );
      },
    );
  }

  List<Widget> _groups(List<AccountRow> active) {
    final ui = context.ui;
    final balances = ref.watch(accountBalancesProvider);
    final totals = ref.watch(haveAndOweProvider);
    final sections = accountSections(active);
    final open = _touched ? _open : sections.first.accounts.first.id;

    return [
      Row(
        children: [
          Expanded(
            child: Rise(
              child: _Total(
                'You have',
                totals.have.show(),
                tint(UiPalette.greenFill, 16),
              ),
            ),
          ),
          if (totals.owe.minor > 0) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Rise(
                index: 1,
                child: _Total(
                  'You owe',
                  totals.owe.show(),
                  tint(UiPalette.pink, 15),
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 4),
      for (final (i, (:title, :accounts)) in sections.indexed)
        Rise(
          key: ValueKey(title),
          index: i * 2 + 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: sora(
                            16,
                            22,
                            weight: FontWeight.w600,
                            color: ui.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _sum(accounts, balances),
                        style: sora(
                          15,
                          22,
                          weight: FontWeight.w600,
                          color: ui.dim,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AccountWallet(
                cards: [
                  for (final a
                      in _folds(title, accounts)
                          ? accounts.take(_shown)
                          : accounts)
                    _card(
                      a,
                      AccountGroup.of(a),
                      balances[a.id] ?? Money.zero,
                      active,
                    ),
                ],
                open: open,
                onToggle: (id) => setState(() {
                  _touched = true;
                  _open = id == open ? null : id;
                }),
                onOpen: (card, data) =>
                    openAccount(context, data.account, card: card),
              ),
              if (accounts.length > _shown + 1)
                UiTextButton(
                  label: _folds(title, accounts)
                      ? 'Show ${accounts.length - _shown} more'
                      : 'Show fewer',
                  height: 48,
                  onTap: () => setState(() {
                    if (!_all.remove(title)) _all.add(title);
                  }),
                ),
            ],
          ),
        ),
    ];
  }

  bool _folds(String title, List<AccountRow> accounts) =>
      accounts.length > _shown + 1 && !_all.contains(title);

  /// What a section comes to. A debt says so, since cards can be either.
  String _sum(List<AccountRow> accounts, Map<int, Money> balances) {
    final sum = accounts.fold(
      Money.zero,
      (s, a) => s + (balances[a.id] ?? Money.zero),
    );
    return sum.minor < 0 && accounts.any((a) => a.isLiability)
        ? '${sum.abs().show()} owed'
        : sum.show();
  }

  WalletCard _card(
    AccountRow a,
    AccountGroup group,
    Money balance,
    List<AccountRow> active,
  ) {
    final spent =
        ref
            .watch(accountTotalsByRangeProvider(monthBounds(DateTime.now())))
            .value?[a.id] ??
        Money.zero;
    final growth =
        ref.watch(growthTotalsByAccountRangeProvider(allTimeRange())).value ??
        const <int, Money>{};
    final valued = ref.watch(lastValuedProvider).value ?? const {};
    final plan = ref.watch(plansByAccountProvider)[a.id];
    final kind = [
      accountTypeLabel(a),
      if (a.isDefault) 'default' else if (a.isFrequent) 'used often',
    ].join(', ');
    return (
      account: a,
      balance: balance,
      lines: plan == null
          ? (
              kind,
              group == AccountGroup.investments && spent.minor == 0
                  ? 'Open it to set how it grows'
                  : '${spent.show()} spent this month',
            )
          : planLines(
              plan,
              balance: balance,
              growth: growth[a.id] ?? Money.zero,
              lastValued: valued[a.id],
            ),
      action:
          active.length < 2 ||
              (group == AccountGroup.owed && balance.minor >= 0)
          ? null
          : switch (group) {
              AccountGroup.everyday => (
                label: 'Transfer',
                icon: Icons.swap_horiz_rounded,
                onTap: () =>
                    showTransferEditSheet(context, defaultFromAccountId: a.id),
              ),
              AccountGroup.investments => (
                label: 'Add money',
                icon: Icons.add_rounded,
                onTap: () =>
                    showTransferEditSheet(context, defaultToAccountId: a.id),
              ),
              AccountGroup.owed => (
                label: 'Pay',
                icon: Icons.payments_rounded,
                onTap: () => plan == null
                    ? showTransferEditSheet(context, defaultToAccountId: a.id)
                    : payLoan(context, ref, a, plan),
              ),
            },
    );
  }

  void _showArchived(List<AccountRow> archived) => showUiSheet<void>(
    context,
    title: 'Archived accounts',
    builder: (sheet) => ListView(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      children: [
        for (final a in archived)
          UiOption(
            leading: AccountBox(a, radius: 15),
            title: a.name,
            subtitle: accountTypeLabel(a),
            onTap: () {
              Navigator.of(sheet).pop();
              openAccount(context, a);
            },
          ),
      ],
    ),
  );
}

class _Total extends StatelessWidget {
  const _Total(this.label, this.amount, this.color);

  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: inter(13, 20, weight: FontWeight.w500, color: ui.text),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: RollingText(amount, style: sora(22, 30, color: ui.text)),
          ),
        ],
      ),
    );
  }
}

/// Create (no [existing]) or edit an account: name, type, opening balance,
/// archive toggle. Resolves to the created/edited account's id and whether
/// this call archived it (null if dismissed without saving) — the id lets a
/// caller like Quick Add's account picker auto-select a freshly created
/// account, same as the event picker already does for an event;
/// `archived` lets the account detail screen tell "saved, stay here" apart
/// from "archived, nothing left to show".
Future<({int id, bool archived})?> showAccountEditSheet(
  BuildContext context, {
  AccountRow? existing,
}) {
  return showUiSheet<({int id, bool archived})>(
    context,
    title: existing == null ? 'Add account' : 'Edit account',
    builder: (_) => _AccountEditSheet(existing: existing),
  );
}

class _AccountEditSheet extends ConsumerStatefulWidget {
  const _AccountEditSheet({this.existing});
  final AccountRow? existing;

  @override
  ConsumerState<_AccountEditSheet> createState() => _AccountEditSheetState();
}

class _AccountEditSheetState extends ConsumerState<_AccountEditSheet> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  // Always the magnitude, regardless of sign — a liability's stored balance
  // is negative, but the field itself is where you type "10,00,000", not
  // "-10,00,000".
  late final _openingBalance = TextEditingController(
    text: widget.existing == null
        ? ''
        : seedAmount(widget.existing!.openingBalance.abs()),
  );
  late AccountType _type = widget.existing?.type ?? AccountType.cash;
  late bool _includeInNetWorth = widget.existing?.includeInNetWorth ?? true;
  late AccountGroup _group = widget.existing == null
      ? AccountGroup.everyday
      : AccountGroup.of(widget.existing!);
  bool get _isLiability => _group == AccountGroup.owed;
  late final _customTypeName = TextEditingController(
    text: widget.existing?.customTypeName ?? '',
  );
  late String _customTypeIcon =
      widget.existing?.customTypeIcon ?? _accountIconChoices.first;
  late int _customTypeColorValue =
      widget.existing?.customTypeColorValue ?? UiPalette.primary.toARGB32();

  /// Picked for this account. Null follows its type.
  late int? _colorValue = widget.existing?.colorValue;
  int get _color =>
      _colorValue ?? accountTypeColor(_type, _customTypeColorValue).toARGB32();

  late bool _isDefault = widget.existing?.isDefault ?? false;
  late bool _isFrequent = widget.existing?.isFrequent ?? false;
  bool _typePicked = false;
  bool _saving = false;
  bool _done = false;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _name.dispose();
    _openingBalance.dispose();
    _customTypeName.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showUiToast(context, 'Enter an account name');
      return;
    }
    final isCustom = _type == AccountType.custom;
    final customName = isCustom ? _customTypeName.text.trim() : null;
    if (isCustom && (customName == null || customName.isEmpty)) {
      showUiToast(context, 'Enter a name for this custom type');
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(accountRepositoryProvider);
    // The field is always a magnitude; nature decides the stored sign, so
    // toggling it re-signs the balance on save regardless of what was typed.
    final magnitude = Money.parse(_openingBalance.text).abs();
    final balance = _isLiability ? magnitude * -1 : magnitude;
    final customIcon = isCustom ? _customTypeIcon : null;
    final customColor = isCustom ? _color : null;
    final int id;
    if (_isEdit) {
      id = widget.existing!.id;
      await repo.update(
        id,
        name: name,
        type: _type,
        openingBalance: balance,
        includeInNetWorth: _includeInNetWorth,
        isLiability: _isLiability,
        isInvestment: _group == AccountGroup.investments,
        updateCustomType: true,
        customTypeName: customName,
        customTypeIcon: customIcon,
        customTypeColorValue: customColor,
        colorValue: Value(_colorValue),
      );
      if (_isDefault && !widget.existing!.isDefault) await repo.setDefault(id);
      if (_isFrequent != widget.existing!.isFrequent) {
        await repo.setFrequent(id, _isFrequent);
      }
    } else {
      id = await repo.create(
        name: name,
        type: _type,
        openingBalance: balance,
        includeInNetWorth: _includeInNetWorth,
        isLiability: _isLiability,
        isInvestment: _group == AccountGroup.investments,
        customTypeName: customName,
        customTypeIcon: customIcon,
        customTypeColorValue: customColor,
        colorValue: _colorValue,
      );
    }
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick(context, (id: id, archived: false));
  }

  /// A new investment or loan starts as its own kind of account, since none
  /// of the everyday types fit. Anything already chosen is left alone.
  void _pickGroup(AccountGroup group) {
    _group = group;
    if (_isEdit || _typePicked) return;
    final (name, icon) = switch (group) {
      AccountGroup.everyday => (null, null),
      AccountGroup.investments => ('Investment', '📈'),
      AccountGroup.owed => ('Loan', '🏦'),
    };
    _type = name == null ? AccountType.cash : AccountType.custom;
    if (name == null) return;
    _customTypeName.text = name;
    _customTypeIcon = icon!;
    _customTypeColorValue = group == AccountGroup.owed
        ? 0xFF9F1239
        : 0xFF7C3AED;
  }

  Future<void> _archive(bool archived) async {
    final id = widget.existing!.id;
    await ref.read(accountRepositoryProvider).setArchived(id, archived);
    if (!mounted) return;
    Navigator.of(context).pop((id: id, archived: archived));
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final hasPlan = ref
        .watch(plansByAccountProvider)
        .containsKey(widget.existing?.id);
    final usedBy = <int, String>{
      for (final a in ref.watch(activeAccountsProvider).value ?? const [])
        if (a.id != widget.existing?.id && a.colorValue != null)
          a.colorValue!: a.name,
    };
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiField(
            controller: _name,
            label: 'Name',
            hint: 'HDFC Bank, Cash',
            autofocus: !_isEdit,
            capitalization: TextCapitalization.words,
          ),
          // A loan or an investment that grows by itself can't become
          // something else underneath its own plan.
          if (!hasPlan) ...[
            const UiFormLabel('What is it?'),
            UiSegment(
              labels: const ['Everyday', 'Investment', 'I owe it'],
              index: _group.index,
              onChanged: (i) =>
                  setState(() => _pickGroup(AccountGroup.values[i])),
            ),
          ],
          const UiFormLabel('Type'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in AccountType.values)
                UiChip(
                  label: _typeLabel(t),
                  flat: true,
                  isToggle: true,
                  selected: _type == t,
                  onTap: () => setState(() {
                    _type = t;
                    _typePicked = true;
                  }),
                ),
            ],
          ),
          if (_type == AccountType.custom) ...[
            const SizedBox(height: 14),
            UiField(
              controller: _customTypeName,
              label: 'Type name',
              hint: 'Loan, Gold, Investment',
              capitalization: TextCapitalization.words,
            ),
            const UiFormLabel('Icon'),
            IconPicker(
              choices: _accountIconChoices,
              value: _customTypeIcon,
              color: Color(_color),
              onChanged: (v) => setState(() => _customTypeIcon = v),
            ),
          ],
          const UiFormLabel('Colour'),
          ColourPicker(
            value: _color,
            usedBy: usedBy,
            onChanged: (v) => setState(() => _colorValue = v),
          ),
          const SizedBox(height: 14),
          UiField(
            controller: _openingBalance,
            label: switch (_group) {
              AccountGroup.everyday => 'Opening balance',
              // Once it exists this is only where it began; what it is worth
              // today is changed on its own page.
              AccountGroup.investments =>
                _isEdit ? 'Started with' : 'Worth now',
              AccountGroup.owed =>
                _isEdit ? 'Owed at the start' : 'Amount owed',
            },
            prefix: '₹',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 6),
          UiSwitchRow(
            title: 'Count in total balance',
            subtitle: 'Includes it in the balance on Home',
            value: _includeInNetWorth,
            onChanged: (v) => setState(() => _includeInNetWorth = v),
          ),
          if (_isEdit && !widget.existing!.isArchived) ...[
            UiSwitchRow(
              title: 'Default account',
              subtitle: widget.existing!.isDefault
                  ? 'To change it, make another account the default'
                  : 'Picked for you when you add an expense',
              value: _isDefault,
              // There is always exactly one default, so it is moved, never
              // switched off.
              onChanged: widget.existing!.isDefault
                  ? null
                  : (v) => setState(() => _isDefault = v),
            ),
            UiSwitchRow(
              title: 'Frequently used',
              subtitle: 'Shown first when you pick an account',
              value: _isFrequent,
              onChanged: (v) => setState(() => _isFrequent = v),
            ),
          ],
          const SizedBox(height: 14),
          UiCta(
            label: _isEdit ? 'Save account' : 'Add account',
            done: _done,
            onTap: _saving ? null : _save,
          ),
          if (_isEdit)
            UiTextButton(
              label: widget.existing!.isArchived
                  ? 'Bring this account back'
                  : 'Archive this account',
              color: ui.dim,
              onTap: () => _archive(!widget.existing!.isArchived),
            ),
        ],
      ),
    );
  }
}
