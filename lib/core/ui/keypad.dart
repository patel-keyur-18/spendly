import 'package:flutter/material.dart';

import '../money/money.dart';
import 'controls.dart';
import 'motion.dart';
import 'surfaces.dart';
import 'ui_theme.dart';

/// Apply a keypad key to the current amount string. Pure so it's unit-testable.
/// Keys: '0'-'9', '.', 'del'. Blocks a 3rd decimal (money is 2 places).
String applyAmountKey(String amount, String key) {
  if (key == 'del') {
    return amount.length > 1 ? amount.substring(0, amount.length - 1) : '0';
  }
  if (key == '.') {
    return amount.contains('.') ? amount : '$amount.';
  }
  final dot = amount.indexOf('.');
  if (dot >= 0 && amount.length - dot > 2) return amount; // already 2 decimals
  return amount == '0' ? key : amount + key;
}

/// The number pad. [raised] keys look like real buttons and sink when
/// pressed; flat ones only show while touched.
class UiKeypad extends StatelessWidget {
  const UiKeypad({
    super.key,
    required this.onKey,
    this.raised = false,
    this.keyHeight = 54,
  });

  final ValueChanged<String> onKey;
  final bool raised;
  final double keyHeight;

  static const _keys = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['.', '0', 'del'],
  ];

  @override
  Widget build(BuildContext context) {
    final gap = raised ? 8.0 : 4.0;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < _keys.length; r++) ...[
            if (r > 0) SizedBox(height: gap),
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: _Key(
                      value: _keys[r][i],
                      raised: raised,
                      height: keyHeight,
                      onTap: () => onKey(_keys[r][i]),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Key extends StatefulWidget {
  const _Key({
    required this.value,
    required this.raised,
    required this.height,
    required this.onTap,
  });

  final String value;
  final bool raised;
  final double height;
  final VoidCallback onTap;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final v = widget.value;
    return Squash(
      onTap: widget.onTap,
      label: switch (v) {
        'del' => 'Delete',
        '.' => 'Decimal point',
        _ => 'Digit $v',
      },
      sx: widget.raised ? 0.98 : 0.92,
      sy: widget.raised ? 0.93 : 0.8,
      dy: widget.raised ? 4 : 0,
      onPressedChanged: (d) => setState(() => _down = d),
      child: AnimatedContainer(
        duration: Duration(milliseconds: _down ? 60 : 200),
        height: widget.height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.raised
              ? ui.card
              : _down
              ? ui.fill
              : ui.fill.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(widget.raised ? 20 : 18),
          boxShadow: widget.raised
              ? [BoxShadow(color: ui.line, offset: Offset(0, _down ? 0 : 4))]
              : null,
        ),
        child: v == 'del'
            ? Icon(Icons.backspace_rounded, size: 22, color: ui.text)
            : Text(
                v,
                style: sora(
                  widget.raised ? 25 : 24,
                  30,
                  weight: FontWeight.w500,
                  color: ui.text,
                ),
              ),
      ),
    );
  }
}

/// Groups the whole part of a typed amount: "4507.5" → "4,507.5", keeping
/// exactly what has been typed after the point.
String groupTyped(String amount) {
  final dot = amount.indexOf('.');
  final whole = dot < 0 ? amount : amount.substring(0, dot);
  final rest = dot < 0 ? '' : amount.substring(dot);
  if (whole.length <= 3) return amount;
  final last = whole.substring(whole.length - 3);
  var head = whole.substring(0, whole.length - 3);
  final parts = <String>[];
  while (head.length > 2) {
    parts.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  parts.insert(0, head);
  return '${parts.join(',')},$last$rest';
}

/// The big amount being typed. Pops a little on every key and shrinks to fit
/// long figures.
class UiAmount extends StatelessWidget {
  const UiAmount(
    this.amount, {
    super.key,
    this.symbol = '₹',
    this.size = 46,
    this.lineHeight = 60,
    this.color,
  });

  final String amount;
  final String symbol;
  final double size;
  final double lineHeight;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Pop(
        trigger: amount,
        amount: 1.05,
        child: Text(
          '$symbol${groupTyped(amount)}',
          maxLines: 1,
          style: sora(size, lineHeight, color: color ?? context.ui.text),
        ),
      ),
    ),
  );
}

/// Sheet for typing one amount. Resolves to the amount, or null if dismissed.
Future<Money?> showUiAmountSheet(
  BuildContext context, {
  Money? initial,
  required String title,
  required String action,
}) => showUiSheet<Money>(
  context,
  title: title,
  builder: (_) => _AmountSheet(initial: initial, action: action),
);

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({this.initial, required this.action});

  final Money? initial;
  final String action;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late String _amount = seedAmount(widget.initial);

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        UiAmount(_amount),
        const SizedBox(height: 8),
        UiKeypad(
          onKey: (k) => setState(() => _amount = applyAmountKey(_amount, k)),
        ),
        const SizedBox(height: 12),
        UiCta(
          label: widget.action,
          onTap: () => Navigator.of(context).pop(Money.parse(_amount)),
        ),
      ],
    ),
  );
}

/// The keypad string an existing amount starts from: no trailing ".00".
String seedAmount(Money? m) {
  if (m == null || m.minor <= 0) return '0';
  return m.minor % 100 == 0
      ? (m.minor ~/ 100).toString()
      : m.major.toStringAsFixed(2);
}
