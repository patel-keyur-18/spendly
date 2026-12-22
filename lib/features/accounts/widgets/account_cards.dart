import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/db/database.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../account_look.dart';

typedef AccountCardData = ({AccountRow account, Money balance, Money spent});

/// Accounts as a stack of bank cards. Flick the top one away for the next, or
/// use the arrows; tap it to open the account.
class AccountCards extends StatefulWidget {
  const AccountCards({super.key, required this.cards, required this.onOpen});

  final List<AccountCardData> cards;
  final ValueChanged<AccountRow> onOpen;

  @override
  State<AccountCards> createState() => _AccountCardsState();
}

class _AccountCardsState extends State<AccountCards>
    with SingleTickerProviderStateMixin {
  /// How far down and how small each place in the stack sits.
  static const _places = [
    (0.0, 1.0, 1.0),
    (16.0, 0.93, 1.0),
    (31.0, 0.86, 1.0),
    (31.0, 0.8, 0.0),
  ];

  /// 0 = at rest, 1 = the top card has left and the rest have moved up.
  late final _leave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  int _top = 0;
  double _drag = 0;
  double _side = 1;
  bool _held = false;

  int get _n => widget.cards.length;

  @override
  void didUpdateWidget(AccountCards old) {
    super.didUpdateWidget(old);
    if (_top >= _n) _top = 0;
  }

  @override
  void dispose() {
    _leave.dispose();
    super.dispose();
  }

  Future<void> _next(double side) async {
    if (_n < 2 || _leave.isAnimating) return;
    setState(() {
      _held = false;
      _side = side;
    });
    if (!context.calm) {
      await _leave.forward(from: 0).orCancel.catchError((_) {});
    }
    if (!mounted) return;
    setState(() {
      _top = (_top + 1) % _n;
      _drag = 0;
    });
    _leave.value = 0;
  }

  Future<void> _previous() async {
    if (_n < 2 || _leave.isAnimating) return;
    setState(() {
      _top = (_top - 1 + _n) % _n;
      _side = -1;
      _drag = 0;
    });
    if (context.calm) return;
    await _leave.reverse(from: 1).orCancel.catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 200,
        child: AnimatedBuilder(
          animation: _leave,
          builder: (context, _) => Stack(
            clipBehavior: Clip.none,
            children: [
              for (var p = math.min(_n, _places.length) - 1; p > 0; p--)
                _under(p),
              _topCard(),
            ],
          ),
        ),
      ),
      if (_n > 1) ...[
        const SizedBox(height: 38),
        Row(
          children: [
            UiIconButton(
              icon: Icons.arrow_back_rounded,
              label: 'Previous account',
              onTap: _previous,
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '${_top + 1} of $_n',
                  textAlign: TextAlign.center,
                  style: inter(13, 18, color: context.ui.dim),
                ),
              ),
            ),
            UiIconButton(
              icon: Icons.arrow_forward_rounded,
              label: 'Next account',
              onTap: () => _next(1),
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
    ],
  );

  Widget _under(int place) {
    final t = Curves.easeOutCubic.transform(_leave.value);
    final (y0, s0, o0) = _places[place];
    final (y1, s1, o1) = _places[place - 1];
    double mix(double a, double b) => a + (b - a) * t;
    return Positioned.fill(
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: Opacity(
            opacity: mix(o0, o1),
            child: Transform.translate(
              offset: Offset(0, mix(y0, y1)),
              child: Transform.scale(
                scale: mix(s0, s1),
                child: _Card(widget.cards[(_top + place) % _n]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topCard() {
    final width = MediaQuery.sizeOf(context).width;
    final t = Curves.easeInCubic.transform(_leave.value);
    final dx = _drag + (_side * width * 1.18 - _drag) * t;
    final card = widget.cards[_top];
    return Positioned.fill(
      child: Opacity(
        opacity: 1 - t,
        child: AnimatedContainer(
          // A fresh one per card, so the next card doesn't fly in from where
          // the last one left.
          key: ValueKey(_top),
          // Follows the finger exactly, and springs home when let go.
          duration: _held || _leave.isAnimating || context.calm
              ? Duration.zero
              : const Duration(milliseconds: 420),
          curve: SpringCurve.settle,
          transformAlignment: Alignment.center,
          transform: Matrix4.translationValues(dx, 0, 0)
            ..rotateZ(dx / width * 0.33),
          child: GestureDetector(
            onHorizontalDragStart: _n < 2
                ? null
                : (_) => setState(() => _held = true),
            onHorizontalDragUpdate: _n < 2
                ? null
                : (d) => setState(() => _drag += d.delta.dx),
            onHorizontalDragEnd: _n < 2
                ? null
                : (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (_drag.abs() > 80 || v.abs() > 700) {
                      _next(_drag == 0 ? v.sign : _drag.sign);
                    } else {
                      setState(() {
                        _held = false;
                        _drag = 0;
                      });
                    }
                  },
            onHorizontalDragCancel: () => setState(() {
              _held = false;
              _drag = 0;
            }),
            child: Squash(
              sx: 0.98,
              sy: 0.96,
              onTap: () => widget.onOpen(card.account),
              label:
                  '${card.account.name}, ${_balanceLabel(card)} '
                  '${_balance(card)}, ${card.spent.show()} spent this month',
              child: _Card(card),
            ),
          ),
        ),
      ),
    );
  }
}

/// A liability still in debt reads "You owe ₹X" rather than a bare negative
/// balance; once paid off it's a normal balance again.
bool _owes(AccountCardData c) => c.account.isLiability && c.balance.minor < 0;

String _balanceLabel(AccountCardData c) => _owes(c) ? 'You owe' : 'Balance';

String _balance(AccountCardData c) =>
    (_owes(c) ? c.balance.abs() : c.balance).show();

class _Card extends StatelessWidget {
  const _Card(this.card);

  final AccountCardData card;

  @override
  Widget build(BuildContext context) {
    final a = card.account;
    var color = accountColor(a);
    // White text needs a deep enough card; custom colours can be pale.
    if (color.computeLuminance() > 0.26) {
      color = Color.lerp(color, Colors.black, 0.32)!;
    }
    final white = inter(14, 20, color: Colors.white);
    final mark = a.isDefault
        ? 'Default'
        : a.isFrequent
        ? 'Pinned'
        : '';
    return Container(
      width: double.infinity,
      height: 200,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        gradient: AngleGradient(
          135,
          colors: [color, Color.lerp(UiPalette.pink, color, 0.72)!],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          cssShadow(const Offset(0, 10), 24, const Color(0x2E141428)),
        ],
      ),
      // A card has one size, so its text only grows as far as it fits.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: MediaQuery.sizeOf(context).width - uiGutter * 2 - 44,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        a.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: inter(
                          16,
                          22,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    AccountIcon(a, size: 28, color: Colors.white),
                  ],
                ),
                const SizedBox(height: 24),
                Text(_balanceLabel(card), style: white),
                UiFigure(
                  _balance(card),
                  style: sora(34, 44, color: Colors.white),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${card.spent.show()} spent this month',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: white,
                      ),
                    ),
                    Text(mark, style: white),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
