import 'package:flutter/material.dart';

import '../../core/db/database.dart';
import '../../core/ui/ui.dart';

/// Colour of an account wherever it appears: fixed per built-in type, or the
/// one chosen for a custom type.
Color accountColor(AccountRow a) => switch (a.type) {
  AccountType.bank => UiPalette.primaryDeep,
  AccountType.cash => const Color(0xFF0F766E),
  AccountType.wallet => const Color(0xFFB45309),
  AccountType.card => const Color(0xFFBE185D),
  AccountType.custom =>
    a.customTypeColorValue == null
        ? UiPalette.primary
        : Color(a.customTypeColorValue!),
};

/// [accountColor] deep enough for white text on top.
Color accountCardColor(AccountRow a) {
  final color = accountColor(a);
  return color.computeLuminance() > 0.26
      ? Color.lerp(color, Colors.black, 0.32)!
      : color;
}

/// The three groups accounts are shown in.
enum AccountGroup {
  everyday('Everyday'),
  investments('Investments'),
  owed('You owe');

  const AccountGroup(this.label);
  final String label;

  static AccountGroup of(AccountRow a) => a.isLiability
      ? owed
      : a.isInvestment
      ? investments
      : everyday;
}

/// Null for a custom account, which carries its own emoji-backed icon.
IconData? _typeIcon(AccountType t) => switch (t) {
  AccountType.cash => Icons.payments_rounded,
  AccountType.bank => Icons.account_balance_rounded,
  AccountType.card => Icons.credit_card_rounded,
  AccountType.wallet => Icons.account_balance_wallet_rounded,
  AccountType.custom => null,
};

/// An account's icon alone.
class AccountIcon extends StatelessWidget {
  const AccountIcon(this.account, {super.key, required this.size, this.color});

  final AccountRow account;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final icon = _typeIcon(account.type);
    if (icon != null) return Icon(icon, size: size, color: color);
    final own = account.customTypeIcon;
    return own == null
        ? Icon(Icons.category_rounded, size: size, color: color)
        : CategoryIcon(own, size: size, color: color);
  }
}

/// An account's icon in its box.
class AccountBox extends StatelessWidget {
  const AccountBox(
    this.account, {
    super.key,
    this.size = 44,
    this.radius = 14,
    this.solid = false,
  });

  final AccountRow account;
  final double size;
  final double radius;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final color = accountColor(account);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: solid ? color : tint(color),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: AccountIcon(
        account,
        size: (size * 0.5).roundToDouble(),
        color: solid ? onSolid(color) : context.ui.icon(color),
      ),
    );
  }
}
