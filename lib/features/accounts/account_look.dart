import 'package:flutter/material.dart';

import '../../core/db/database.dart';
import '../../core/ui/ui.dart';

/// Colour of an account wherever it appears: the one picked for it, or its
/// type's.
Color accountColor(AccountRow a) => a.colorValue == null
    ? accountTypeColor(a.type, a.customTypeColorValue)
    : Color(a.colorValue!);

/// Fixed per built-in type, or the one a custom type was given.
Color accountTypeColor(AccountType type, int? custom) => switch (type) {
  AccountType.bank => UiPalette.primaryDeep,
  AccountType.cash => const Color(0xFF0F766E),
  AccountType.wallet => const Color(0xFFB45309),
  AccountType.card => const Color(0xFFBE185D),
  AccountType.custom =>
    custom == null ? UiPalette.primary : Color(custom),
};

/// [accountColor] deep enough for white text on top.
Color accountCardColor(AccountRow a) {
  final color = accountColor(a);
  return color.computeLuminance() > 0.26
      ? Color.lerp(color, Colors.black, 0.32)!
      : color;
}

/// What an account is for: money to spend, money that grows, or money owed.
/// Decides what its card and page offer; [accountSections] decides where it is
/// listed.
enum AccountGroup {
  everyday,
  investments,
  owed;

  static AccountGroup of(AccountRow a) => a.isLiability
      ? owed
      : a.isInvestment
      ? investments
      : everyday;
}

/// One heading on the accounts page and what is under it.
typedef AccountSection = ({String title, List<AccountRow> accounts});

/// Accounts by what they are: banks, cash, cards and wallets, then each kind
/// the user named, investments and loans. The default account comes first in
/// its section, then the ones used often.
///
/// A credit card is owed too, but people look for it among their cards.
List<AccountSection> accountSections(Iterable<AccountRow> accounts) {
  const fixed = [
    'Bank accounts',
    'Cash',
    'Cards',
    'Wallets',
    'Other',
    'Investments',
    'Loans',
  ];
  final byTitle = <String, List<AccountRow>>{};
  final own = <String, String>{};
  for (final a in accounts) {
    final name = a.customTypeName?.trim() ?? '';
    final title = a.type == AccountType.card
        ? 'Cards'
        : a.isLiability
        ? 'Loans'
        : a.isInvestment
        ? 'Investments'
        : switch (a.type) {
            AccountType.bank => 'Bank accounts',
            AccountType.cash => 'Cash',
            AccountType.wallet => 'Wallets',
            AccountType.card => 'Cards',
            // "gold" and "Gold" are one kind.
            AccountType.custom =>
              name.isEmpty
                  ? 'Other'
                  : fixed
                            .where((f) => f.toLowerCase() == name.toLowerCase())
                            .firstOrNull ??
                        own.putIfAbsent(name.toLowerCase(), () => name),
          };
    byTitle.putIfAbsent(title, () => []).add(a);
  }
  int rank(AccountRow a) => a.isDefault
      ? 0
      : a.isFrequent
      ? 1
      : 2;
  return [
    for (final title in [...fixed.take(4), ...own.values, ...fixed.skip(4)])
      if (byTitle[title] case final list?)
        (
          title: title,
          // Stable: ties keep the order they came in.
          accounts: [
            for (var r = 0; r < 3; r++)
              for (final a in list)
                if (rank(a) == r) a,
          ],
        ),
  ];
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
