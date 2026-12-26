import 'package:flutter/material.dart';

import '../../../core/db/database.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../account_look.dart';

/// One card in the wallet.
typedef WalletCard = ({
  AccountRow account,
  Money balance,

  /// Two quiet lines shown once the card is pulled out.
  (String, String) lines,

  /// The second button: what to do with this account besides opening it.
  /// Null when there is nothing (only one account to move money between).
  ({String label, IconData icon, VoidCallback onTap})? action,
});

/// One group's accounts as cards in a wallet: each overlaps the one above but
/// keeps its name and balance in view, and a tap pulls it out.
class AccountWallet extends StatelessWidget {
  const AccountWallet({
    super.key,
    required this.cards,
    required this.open,
    required this.onToggle,
    required this.onOpen,
  });

  final List<WalletCard> cards;

  /// Id of the account pulled out, which may be in another group.
  final int? open;
  final ValueChanged<int> onToggle;

  /// Given the card's own context, so its page can grow out of it.
  final void Function(BuildContext card, WalletCard data) onOpen;

  @override
  Widget build(BuildContext context) {
    // Names and amounts have to stay on one line, so the cards grow with the
    // text up to a point.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final head = 62.0 * scale;
    const tuck = 22.0, gap = 8.0;
    final full = head + 40 * scale + 14 + 44 + 16;

    final places = <(double top, double height)>[];
    var y = 0.0;
    for (final (i, c) in cards.indexed) {
      final last = i == cards.length - 1;
      final pulled = c.account.id == open;
      final height = pulled
          ? full
          : last
          ? head
          : head + tuck;
      places.add((y, height));
      y += last
          ? height
          : pulled
          ? height + gap
          : height - tuck;
    }
    final d = context.calm ? Duration.zero : const Duration(milliseconds: 620);
    return AnimatedContainer(
      duration: d,
      curve: SpringCurve.settle,
      height: y,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (i, c) in cards.indexed)
            AnimatedPositioned(
              key: ValueKey(c.account.id),
              duration: d,
              curve: SpringCurve.settle,
              top: places[i].$1,
              left: 0,
              right: 0,
              height: places[i].$2,
              child: _Card(
                data: c,
                head: head,
                pulled: c.account.id == open,
                onToggle: () => onToggle(c.account.id),
                onOpen: onOpen,
              ),
            ),
        ],
      ),
    );
  }
}

/// The colour a card is painted with, and what its page grows from.
Gradient accountGradient(AccountRow a, {double angle = 120}) {
  final color = accountCardColor(a);
  return AngleGradient(
    angle,
    colors: [color, Color.lerp(UiPalette.pink, color, 0.74)!],
  );
}

class _Card extends StatelessWidget {
  const _Card({
    required this.data,
    required this.head,
    required this.pulled,
    required this.onToggle,
    required this.onOpen,
  });

  final WalletCard data;
  final double head;
  final bool pulled;
  final VoidCallback onToggle;
  final void Function(BuildContext card, WalletCard data) onOpen;

  @override
  Widget build(BuildContext context) {
    final a = data.account;
    final owes = a.isLiability && data.balance.minor < 0;
    final balance = (owes ? data.balance.abs() : data.balance).show();
    final white = inter(14, 20, color: Colors.white);
    final action = data.action;
    final d = context.calm ? Duration.zero : const Duration(milliseconds: 260);
    return Stack(
      children: [
        Positioned.fill(
          child: Squash(
            onTap: onToggle,
            sx: 0.98,
            sy: 0.97,
            selected: pulled,
            label:
                '${a.name}, ${owes ? 'you owe ' : ''}$balance'
                '${pulled ? ', ${data.lines.$1}, ${data.lines.$2}' : ''}',
            hint: pulled ? 'Puts the card back' : 'Pulls the card out',
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: accountGradient(a),
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  cssShadow(const Offset(0, -3), 14, const Color(0x24141428)),
                ],
              ),
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minHeight: 0,
                maxHeight: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: head,
                        child: Row(
                          children: [
                            AccountIcon(a, size: 24, color: Colors.white),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      a.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: inter(
                                        15,
                                        20,
                                        weight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  if (a.isDefault || a.isFrequent) ...[
                                    const SizedBox(width: 6),
                                    Icon(
                                      a.isDefault
                                          ? Icons.star_rounded
                                          : Icons.push_pin_rounded,
                                      size: 15,
                                      color: const Color(0xB3FFFFFF),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width / 2.4,
                              ),
                              child: Hero(
                                tag: 'account-${a.id}',
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      balance,
                                      maxLines: 1,
                                      style: sora(18, 26, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedOpacity(
                        opacity: pulled ? 1 : 0,
                        // Gone before the card has closed far enough for them to meet.
                        duration: pulled ? d : d * 0.25,
                        curve: pulled ? const Interval(0.35, 1) : Curves.linear,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data.lines.$1, maxLines: 1, style: white),
                            Text(
                              data.lines.$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: white,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // On top of the card rather than inside it, so a screen reader can
        // reach each one by itself.
        Positioned(
          left: 20,
          right: 20,
          bottom: 16,
          child: IgnorePointer(
            ignoring: !pulled,
            child: ExcludeSemantics(
              excluding: !pulled,
              child: AnimatedOpacity(
                opacity: pulled ? 1 : 0,
                // Gone before the card has closed far enough for them to meet.
                duration: pulled ? d : d * 0.25,
                curve: pulled ? const Interval(0.35, 1) : Curves.linear,
                child: Row(
                  children: [
                    _Pill(
                      label: 'Open',
                      icon: Icons.chevron_right_rounded,
                      iconLast: true,
                      name: 'Open ${a.name}',
                      onTap: () => onOpen(context, data),
                    ),
                    if (action != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: _Pill(
                          label: action.label,
                          icon: action.icon,
                          name: '${action.label}, ${a.name}',
                          onTap: action.onTap,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.icon,
    required this.name,
    required this.onTap,
    this.iconLast = false,
  });

  final String label;
  final IconData icon;
  final String name;
  final VoidCallback onTap;
  final bool iconLast;

  @override
  Widget build(BuildContext context) {
    final glyph = Icon(icon, size: 18, color: Colors.white);
    return Squash(
      onTap: onTap,
      label: name,
      sy: 0.86,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0x33FFFFFF),
          borderRadius: BorderRadius.circular(15),
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!iconLast) ...[glyph, const SizedBox(width: 7)],
              Flexible(
                child: Text(
                  label,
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
              if (iconLast) ...[const SizedBox(width: 7), glyph],
            ],
          ),
        ),
      ),
    );
  }
}
