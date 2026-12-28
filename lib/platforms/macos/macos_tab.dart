import 'package:flutter/material.dart';

/// The ten places the sidebar goes to, in its order. A line sits after
/// [insights], and [sync] and [settings] stay at the bottom.
enum MacosTab {
  home('Home', Icons.home_rounded),
  transactions('Transactions', Icons.receipt_long_rounded),
  insights('Insights', Icons.insights_rounded),
  budgets('Budgets', Icons.donut_large_rounded),
  goals('Goals', Icons.flag_rounded),
  categories('Categories', Icons.sell_rounded),
  events('Events', Icons.local_activity_rounded),
  accounts('Accounts', Icons.account_balance_wallet_rounded),
  sync('Sync from iPhone', Icons.sync_rounded),
  settings('Settings', Icons.settings_rounded);

  const MacosTab(this.label, this.icon);
  final String label;
  final IconData icon;

  bool get atBottom => index >= sync.index;
}
