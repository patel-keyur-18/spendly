import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_look.dart';
import '../accounts/account_repository.dart';
import '../ledger/account_balance_provider.dart';
import '../ledger/ledger_repository.dart';
import '../plans/plan_setup.dart' show pickPayFrom;

/// Records money that came back for [tag]. It is ordinary income, tied to the
/// event so its page can show what it really cost.
Future<void> showMoneyBackSheet(BuildContext context, TagRow tag) =>
    showUiSheet<void>(
      context,
      title: 'Money that came back',
      builder: (_) => _MoneyBackSheet(tag: tag),
    );

class _MoneyBackSheet extends ConsumerStatefulWidget {
  const _MoneyBackSheet({required this.tag});

  final TagRow tag;

  @override
  ConsumerState<_MoneyBackSheet> createState() => _MoneyBackSheetState();
}

class _MoneyBackSheetState extends ConsumerState<_MoneyBackSheet> {
  static const _from = [
    ('Insurance', 'Insurance paid back'),
    ('Refund', 'Refund'),
    ('A share', 'Shared cost'),
  ];
  int _what = 0;
  String _amount = '0';
  int? _account;
  bool _saving = false;
  bool _done = false;

  Future<void> _save() async {
    final amount = Money.parse(_amount);
    if (amount.minor <= 0) {
      showUiToast(context, 'Enter an amount');
      return;
    }
    setState(() => _saving = true);
    await ref
        .read(ledgerRepositoryProvider)
        .addIncome(
          amount: amount,
          date: DateTime.now(),
          accountId: _account,
          sourceLabel: _from[_what].$2,
          tagId: widget.tag.id,
        );
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick<void>(context);
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final accounts = (ref.watch(activeAccountsProvider).value ?? const [])
        .where((a) => !a.isLiability)
        .toList();
    final balances = ref.watch(accountBalancesProvider);
    _account ??=
        (accounts.where((a) => a.isDefault).firstOrNull ?? accounts.firstOrNull)
            ?.id;
    final account = accounts.where((a) => a.id == _account).firstOrNull;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiSegment(
            labels: [for (final f in _from) f.$1],
            index: _what,
            onChanged: (i) => setState(() => _what = i),
          ),
          Center(child: UiAmount(_amount)),
          UiKeypad(
            onKey: (k) => setState(() => _amount = applyAmountKey(_amount, k)),
          ),
          if (account != null)
            Squash(
              sx: 0.98,
              sy: 0.95,
              onTap: () async {
                final picked = await pickPayFrom(
                  context,
                  accounts: accounts,
                  balances: balances,
                  selected: _account,
                  title: 'Where did it go?',
                );
                if (picked != null) setState(() => _account = picked);
              },
              child: UiRow(
                leading: AccountBox(account, radius: 15),
                title: account.name,
                subtitle: 'Where it went',
                trailing: Icon(Icons.expand_more_rounded, color: ui.dim),
              ),
            ),
          const SizedBox(height: 8),
          UiCta(label: 'Add it', done: _done, onTap: _saving ? null : _save),
        ],
      ),
    );
  }
}
