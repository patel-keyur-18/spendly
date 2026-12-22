import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../expenses/expense_repository.dart' show monthBounds;
import '../ledger/account_balance_provider.dart';
import '../ledger/income_screen.dart' show showIncomeEditSheet;
import '../ledger/transfer_screen.dart' show showTransferEditSheet;
import 'account_detail_screen.dart';
import 'account_look.dart';
import 'account_repository.dart';
import 'widgets/account_cards.dart';

/// Curated emoji set for a custom account type's icon (schema v20) — themed
/// for what an account IS (a loan, a goal, a fund), not what it's spent on
/// like Categories' set is. No emoji-keyboard dependency, same reasoning as
/// `category_edit_sheet.dart`'s own list.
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

void openAccount(BuildContext context, AccountRow account) =>
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AccountDetailScreen(account: account)),
    );

/// Accounts: where money is held or spent from (schema v12). A stack of cards
/// to flick through, then every account as a tile. The default and pinned
/// marks are set from the account's own edit form.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const title = 'Accounts';
    final actions = [
      UiIconButton(
        icon: Icons.add_rounded,
        label: 'Add an account',
        onTap: () => showAccountEditSheet(context),
      ),
    ];
    return ref
        .watch(allAccountsProvider)
        .when(
          loading: () => UiStatePage(
            title: title,
            actions: actions,
            child: const UiLoading(),
          ),
          error: (e, _) => UiStatePage(
            title: title,
            actions: actions,
            child: UiError(
              message: "Couldn't load accounts.",
              onRetry: () => ref.invalidate(allAccountsProvider),
            ),
          ),
          data: (accounts) {
            // Grouped by type, the order the list has always had.
            final active = [
              for (final type in AccountType.values)
                for (final a in accounts)
                  if (a.type == type && !a.isArchived) a,
            ];
            final archived = [
              for (final a in accounts)
                if (a.isArchived) a,
            ];
            // The default account leads the stack.
            active.sort(
              (a, b) => (b.isDefault ? 1 : 0) - (a.isDefault ? 1 : 0),
            );
            final archivedLink = archived.isEmpty
                ? null
                : UiTextButton(
                    label: archived.length == 1
                        ? '1 archived account'
                        : '${archived.length} archived accounts',
                    height: 56,
                    onTap: () => _showArchived(context, archived),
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
            return _list(context, ref, title, actions, active, archivedLink);
          },
        );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    String title,
    List<Widget> actions,
    List<AccountRow> active,
    Widget? archivedLink,
  ) {
    final ui = context.ui;
    final spent =
        ref
            .watch(accountTotalsByRangeProvider(monthBounds(DateTime.now())))
            .value ??
        const <int, Money>{};
    final balances = ref.watch(accountBalancesProvider);
    final cards = [
      for (final a in active)
        (
          account: a,
          balance: balances[a.id] ?? Money.zero,
          spent: spent[a.id] ?? Money.zero,
        ),
    ];
    return UiPage(
      title: title,
      actions: actions,
      children: [
        Transform.translate(
          offset: const Offset(0, -4),
          child: Column(
            children: [
              Text(
                'Balance across accounts',
                style: inter(13, 20, color: ui.dim),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: RollingText(
                  ref.watch(totalBalanceProvider).show(),
                  style: sora(38, 48, color: ui.text),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        AccountCards(cards: cards, onOpen: (a) => openAccount(context, a)),
        for (var r = 0; r < cards.length; r += 2) ...[
          if (r > 0) const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Rise(index: r + 1, child: _AccountTile(cards[r])),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: r + 1 < cards.length
                    ? Rise(index: r + 2, child: _AccountTile(cards[r + 1]))
                    : const SizedBox(),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _shortcut(
                context,
                Icons.savings_rounded,
                'Add income',
                () => showIncomeEditSheet(context),
              ),
            ),
            // Nothing to move money between with only one account.
            if (active.length > 1) ...[
              const SizedBox(width: 12),
              Expanded(
                child: _shortcut(
                  context,
                  Icons.swap_horiz_rounded,
                  'Transfer',
                  () => showTransferEditSheet(context),
                ),
              ),
            ],
          ],
        ),
        ?archivedLink,
      ],
    );
  }

  Widget _shortcut(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final ui = context.ui;
    return UiButton(
      label: label,
      icon: icon,
      iconColor: ui.primaryText,
      background: ui.card,
      radius: 20,
      raised: true,
      onTap: onTap,
    );
  }

  void _showArchived(BuildContext context, List<AccountRow> archived) =>
      showUiSheet<void>(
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

class _AccountTile extends StatelessWidget {
  const _AccountTile(this.card);

  final AccountCardData card;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final a = card.account;
    final color = accountColor(a);
    final (IconData, String)? mark = a.isDefault
        ? (Icons.star_rounded, 'Default account')
        : a.isFrequent
        ? (Icons.push_pin_rounded, 'Frequently used')
        : null;
    final spent = '${card.spent.show()} spent';
    return Squash(
      onTap: () => openAccount(context, a),
      sx: 0.95,
      sy: 0.91,
      label:
          '${a.name}, ${accountTypeLabel(a)}, ${card.balance.show()}, $spent '
          'this month${mark == null ? '' : ', ${mark.$2}'}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 164),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tint(color, 15),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AccountBox(a, size: 46, radius: 16, solid: true),
                const Spacer(),
                if (mark != null)
                  Icon(mark.$1, size: 20, color: ui.icon(color)),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              a.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
            ),
            UiFigure(card.balance.show(), style: sora(22, 32, color: ui.text)),
            Text(
              spent,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: inter(13, 20, color: ui.text),
            ),
          ],
        ),
      ),
    );
  }
}

/// Create (no [existing]) or edit an account: name, type, opening balance,
/// archive toggle. Resolves to the created/edited account's id and whether
/// this call archived it (null if dismissed without saving) — the id lets a
/// caller like Quick Add's account picker auto-select a freshly created
/// account, same as the trip picker already does for [showTagEditSheet];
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
  late bool _isLiability = widget.existing?.isLiability ?? false;
  late final _customTypeName = TextEditingController(
    text: widget.existing?.customTypeName ?? '',
  );
  late String _customTypeIcon =
      widget.existing?.customTypeIcon ?? _accountIconChoices.first;
  late int _customTypeColorValue =
      widget.existing?.customTypeColorValue ?? UiPalette.primary.toARGB32();
  late bool _isDefault = widget.existing?.isDefault ?? false;
  late bool _isFrequent = widget.existing?.isFrequent ?? false;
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
    final customColor = isCustom ? _customTypeColorValue : null;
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
        updateCustomType: true,
        customTypeName: customName,
        customTypeIcon: customIcon,
        customTypeColorValue: customColor,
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
        customTypeName: customName,
        customTypeIcon: customIcon,
        customTypeColorValue: customColor,
      );
    }
    if (!mounted) return;
    setState(() => _done = true);
    if (!context.calm) await Future<void>.delayed(UiCta.doneHold);
    if (!mounted) return;
    Navigator.of(context).pop((id: id, archived: false));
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
                  onTap: () => setState(() => _type = t),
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
            const UiFormLabel('Colour'),
            ColourPicker(
              value: _customTypeColorValue,
              onChanged: (v) => setState(() => _customTypeColorValue = v),
            ),
            const UiFormLabel('Icon'),
            IconPicker(
              choices: _accountIconChoices,
              value: _customTypeIcon,
              color: Color(_customTypeColorValue),
              onChanged: (v) => setState(() => _customTypeIcon = v),
            ),
          ],
          const SizedBox(height: 14),
          UiField(
            controller: _openingBalance,
            label: _isLiability ? 'Amount owed' : 'Opening balance',
            prefix: '₹',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 6),
          UiSwitchRow(
            title: 'This is money I owe',
            subtitle: 'A loan or credit card debt',
            value: _isLiability,
            onChanged: (v) => setState(() => _isLiability = v),
          ),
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
