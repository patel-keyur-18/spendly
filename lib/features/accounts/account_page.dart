import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/ui/ui.dart';
import '../plans/invest_screen.dart';
import '../plans/loan_screen.dart';
import '../plans/payout_screen.dart';
import '../plans/plan_repository.dart';
import 'account_detail_screen.dart';
import 'widgets/account_wallet.dart';

/// Whichever page suits the account: a loan with its road to zero, an
/// investment with its growth, or the plain history. Setting one up or
/// removing it switches the page in place.
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key, required this.account});

  final AccountRow account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(plansByAccountProvider)[account.id];
    return switch (plan?.kind) {
      null => AccountDetailScreen(account: account),
      PlanKind.loan => LoanScreen(account: account, plan: plan!),
      PlanKind.steady ||
      PlanKind.market => InvestScreen(account: account, plan: plan!),
      PlanKind.payout => PayoutScreen(account: account, plan: plan!),
    };
  }
}

/// Opens [account]'s page, growing out of [card] when it was tapped on one.
void openAccount(
  BuildContext context,
  AccountRow account, {
  BuildContext? card,
}) {
  Widget page(BuildContext _) => AccountPage(account: account);
  if (card == null) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: page));
  } else {
    pushGrowing<void>(card, page: page, gradient: accountGradient(account));
  }
}
