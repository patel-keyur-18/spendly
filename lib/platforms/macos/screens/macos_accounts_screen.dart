import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/accounts/account_look.dart';
import '../../../features/accounts/account_repository.dart';
import '../../../features/accounts/widgets/account_wallet.dart'
    show accountGradient;
import '../../../features/ledger/account_balance_provider.dart';
import '../widgets/macos_account_panel.dart';
import '../widgets/macos_page.dart';

/// Every account as a card in a wallet, grouped by kind, with the one picked
/// open beside it.
class MacosAccountsScreen extends ConsumerStatefulWidget {
  const MacosAccountsScreen({super.key});

  @override
  ConsumerState<MacosAccountsScreen> createState() =>
      _MacosAccountsScreenState();
}

class _MacosAccountsScreenState extends ConsumerState<MacosAccountsScreen> {
  /// Null follows the first card.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(activeAccountsProvider);
    final accounts = async.value ?? const <AccountRow>[];
    final sections = accountSections(accounts);
    final picked =
        accounts.where((a) => a.id == _picked).firstOrNull ??
        sections.firstOrNull?.accounts.first;
    return MacPage(
      title: 'Accounts',
      fills: true,
      trailing: accounts.isEmpty
          ? null
          : MacAside(
              accounts.length == 1
                  ? '1 account'
                  : '${accounts.length} accounts',
            ),
      builder: (context, room) {
        if (!async.hasValue) return const UiLoading();
        if (picked == null) {
          return const MacEmpty(
            icon: Icons.account_balance_wallet_rounded,
            message:
                'No accounts yet. Add your bank, cash or cards on your '
                'iPhone, then sync.',
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Six of these are room for the ring around the picked card.
            Transform.translate(
              offset: const Offset(-6, 0),
              child: SizedBox(
                width: room.width >= macWide ? 328 : 292,
                child: _Wallet(
                  sections: sections,
                  picked: picked.id,
                  onPick: (id) => setState(() => _picked = id),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(30),
                ),
                // Each account opens afresh, from its top.
                child: Chain(
                  key: ValueKey(picked.id),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: MacAccountPanel(account: picked),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Wallet extends ConsumerWidget {
  const _Wallet({
    required this.sections,
    required this.picked,
    required this.onPick,
  });

  final List<AccountSection> sections;
  final int picked;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final balances = ref.watch(accountBalancesProvider);
    final totals = ref.watch(haveAndOweProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Rise(
                  child: _Total('You have', totals.have, UiPalette.greenFill),
                ),
              ),
              if (totals.owe.minor > 0) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Rise(
                    index: 1,
                    child: _Total('You owe', totals.owe, UiPalette.pink),
                  ),
                ),
              ],
            ],
          ),
          for (final (i, (:title, :accounts)) in sections.indexed)
            Rise(
              key: ValueKey(title),
              index: i + 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(5, 9, 5, 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: sora(
                              14,
                              24,
                              weight: FontWeight.w600,
                              color: ui.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _sum(accounts, balances),
                          style: inter(13, 18, color: ui.dim),
                        ),
                      ],
                    ),
                  ),
                  _Stack(
                    accounts: accounts,
                    balances: balances,
                    picked: picked,
                    onPick: onPick,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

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
}

class _Total extends StatelessWidget {
  const _Total(this.label, this.amount, this.color);

  final String label;
  final Money amount;
  final Color color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: tint(color, 16),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: inter(13, 20, color: context.ui.text)),
          MacFigure(amount.show(), 20),
        ],
      ),
    ),
  );
}

/// One section's cards, each tucked a little under the next.
class _Stack extends StatelessWidget {
  const _Stack({
    required this.accounts,
    required this.balances,
    required this.picked,
    required this.onPick,
  });

  final List<AccountRow> accounts;
  final Map<int, Money> balances;
  final int picked;
  final ValueChanged<int> onPick;

  static const _height = 47.0, _step = 39.0;

  @override
  Widget build(BuildContext context) {
    Widget card(int i) => Positioned(
      key: ValueKey(accounts[i].id),
      left: 0,
      right: 0,
      top: i * _step,
      height: _height,
      child: _Card(
        account: accounts[i],
        balance: balances[accounts[i].id] ?? Money.zero,
        tucked: i > 0,
        picked: accounts[i].id == picked,
        onTap: () => onPick(accounts[i].id),
      ),
    );
    final on = accounts.indexWhere((a) => a.id == picked);
    return SizedBox(
      height: _height + (accounts.length - 1) * _step,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < accounts.length; i++)
            if (i != on) card(i),
          // On top of its neighbours, so its ring shows all the way round.
          if (on >= 0) card(on),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.account,
    required this.balance,
    required this.tucked,
    required this.picked,
    required this.onTap,
  });

  final AccountRow account;
  final Money balance;
  final bool tucked;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = account;
    final owes = a.isLiability && balance.minor < 0;
    final amount = (owes ? balance.abs() : balance).show();
    return Squash(
      onTap: onTap,
      label: '${a.name}, ${owes ? 'you owe ' : ''}$amount',
      selected: picked,
      focusRadius: 20,
      lifts: false,
      sx: 0.98,
      sy: 0.95,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (picked)
            Positioned(
              left: -5,
              right: -5,
              top: -5,
              bottom: -5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.ui.bg,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: UiPalette.primary, width: 2.5),
                ),
              ),
            ),
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                gradient: accountGradient(a),
                borderRadius: BorderRadius.circular(20),
              ),
              foregroundDecoration: tucked && !picked ? const _TopEdge() : null,
              child: Row(
                children: [
                  AccountIcon(a, size: 21, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      a.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(
                        14,
                        20,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(amount, style: sora(16, 22, color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A faint light along a card's top edge, which sets it off from the one it
/// lies on.
class _TopEdge extends Decoration {
  const _TopEdge();

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _TopEdgePainter();
}

class _TopEdgePainter extends BoxPainter {
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final r = offset & configuration.size!;
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(r.left, r.top, r.width, 14))
      ..drawRRect(
        RRect.fromRectAndRadius(r.deflate(1), const Radius.circular(19)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x33FFFFFF), Color(0x00FFFFFF)],
          ).createShader(Rect.fromLTWH(r.left, r.top, r.width, 14)),
      )
      ..restore();
  }
}
