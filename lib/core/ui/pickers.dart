import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import '../theme/tokens.dart';
import 'category_icons.dart';
import 'confirm.dart';
import 'controls.dart';
import 'motion.dart';
import 'surfaces.dart';
import 'ui_theme.dart';

/// The first [max] of [all], with [selected] taking the last place when it
/// would otherwise be hidden behind "More".
List<T> foldAround<T>(List<T> all, T selected, {required int max}) {
  final shown = all.take(max).toList();
  if (!shown.contains(selected)) {
    if (shown.length < max) {
      shown.add(selected);
    } else {
      shown[shown.length - 1] = selected;
    }
  }
  return shown;
}

/// Two rows of five, the tenth place being "More".
const _shown = 9;

/// The colours offered before "More", spread around the wheel. The popup has
/// the whole palette plus a custom one.
const _firstColours = [
  Color(0xFF6366F1),
  Color(0xFFA855F7),
  Color(0xFFEC4899),
  Color(0xFFEF4444),
  Color(0xFFF97316),
  Color(0xFFF59E0B),
  Color(0xFF22C55E),
  Color(0xFF14B8A6),
  Color(0xFF0EA5E9),
];

const _colourNames = {
  0xFF3B82F6: 'Blue',
  0xFF6366F1: 'Indigo',
  0xFF8B5CF6: 'Violet',
  0xFFA855F7: 'Purple',
  0xFFD946EF: 'Fuchsia',
  0xFFEC4899: 'Pink',
  0xFFF43F5E: 'Rose',
  0xFFEF4444: 'Red',
  0xFFF97316: 'Orange',
  0xFFF59E0B: 'Amber',
  0xFFEAB308: 'Yellow',
  0xFF84CC16: 'Lime',
  0xFF22C55E: 'Green',
  0xFF10B981: 'Emerald',
  0xFF14B8A6: 'Teal',
  0xFF06B6D4: 'Cyan',
  0xFF0EA5E9: 'Sky',
  0xFF64748B: 'Slate',
};

String colourName(int value) => _colourNames[value] ?? 'Custom colour';

Widget _fives(
  List<Widget> tiles, {
  required double row,
  required double gap,
  int across = 5,
}) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var r = 0; r < tiles.length; r += across) ...[
      if (r > 0) SizedBox(height: row),
      Row(
        children: [
          for (var i = r; i < r + across; i++) ...[
            if (i > r) SizedBox(width: gap),
            Expanded(
              child: Center(
                child: i < tiles.length ? tiles[i] : const SizedBox(),
              ),
            ),
          ],
        ],
      ),
    ],
  ],
);

/// Colour choice in two rows; "More" opens every colour and a custom one.
class ColourPicker extends StatelessWidget {
  const ColourPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.usedBy = const {},
    this.first = _firstColours,
  });

  /// The colours offered before "More". Six or fewer make a single row.
  final List<Color> first;

  final int value;
  final ValueChanged<int> onChanged;

  /// Colour → who already has it. Marked with a dot in the full list, and
  /// named underneath when chosen, so two categories don't end up looking
  /// alike by accident.
  final Map<int, String> usedBy;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final row = first.length <= 6;
    final shown = foldAround(first, Color(value), max: row ? 6 : _shown);
    final owner = usedBy[value];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fives(row: 6, gap: row ? 0 : 8, across: row ? 7 : 5, [
          for (final c in shown)
            _Swatch(
              color: c,
              selected: c.toARGB32() == value,
              onTap: () => onChanged(c.toARGB32()),
            ),
          UiMore(
            label: 'More colours',
            width: 52,
            onTap: (anchor) => _openAll(context, anchor),
          ),
        ]),
        if (owner != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Already used by $owner',
              style: inter(13, 18, color: ui.dim),
            ),
          ),
      ],
    );
  }

  Future<void> _openAll(BuildContext context, BuildContext anchor) async {
    const custom = -1;
    final isPreset = AppColors.swatchPalette.any((c) => c.toARGB32() == value);
    final picked = await showUiPopup<int>(
      context,
      anchor: anchor,
      title: 'Choose a colour',
      bottom: 187,
      builder: (popup) => _fives(row: 8, gap: 8, [
        for (final c in AppColors.swatchPalette)
          _Swatch(
            color: c,
            selected: c.toARGB32() == value,
            owner: usedBy[c.toARGB32()],
            onTap: () => Navigator.of(popup).pop(c.toARGB32()),
          ),
        if (!isPreset)
          _Swatch(
            color: Color(value),
            selected: true,
            onTap: () => Navigator.of(popup).pop(value),
          ),
        Squash(
          onTap: () => Navigator.of(popup).pop(custom),
          label: 'Custom colour',
          sx: 0.84,
          sy: 0.78,
          child: SizedBox.square(
            dimension: 52,
            child: Center(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: popup.ui.popupFill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.palette_rounded,
                  size: 22,
                  color: popup.ui.primaryText,
                ),
              ),
            ),
          ),
        ),
      ]),
    );
    if (picked == null) return;
    if (picked != custom) return onChanged(picked);
    if (context.mounted) await _custom(context);
  }

  Future<void> _custom(BuildContext context) async {
    var picked = Color(value);
    final result = await showUiDialog<Color>(
      context,
      builder: (dialog) => UiDialogCard(
        icon: Icons.palette_rounded,
        title: 'Custom colour',
        actions: [
          UiDialogButton(
            label: 'Cancel',
            onTap: () => Navigator.of(dialog).pop(),
          ),
          UiDialogButton(
            label: 'Select',
            color: UiPalette.primaryDeep,
            onTap: () => Navigator.of(dialog).pop(picked),
          ),
        ],
        child: ColorPicker(
          pickerColor: Color(value),
          onColorChanged: (c) => picked = c,
          enableAlpha: false,
          labelTypes: const [ColorLabelType.hex],
          pickerAreaHeightPercent: 0.7,
          pickerAreaBorderRadius: BorderRadius.circular(20),
        ),
      ),
    );
    if (result != null) onChanged(result.toARGB32());
  }
}

/// A rounded square that turns into a ringed, ticked circle when chosen.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
    this.owner,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final String? owner;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final name = colourName(color.toARGB32());
    return Squash(
      onTap: onTap,
      selected: selected,
      label: owner == null ? name : '$name, used by $owner',
      sx: 0.84,
      sy: 0.78,
      child: SizedBox.square(
        dimension: 52,
        child: Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (selected)
                for (final (reach, ring) in [(5.5, color), (3.0, ui.card)])
                  Positioned(
                    left: -reach,
                    top: -reach,
                    right: -reach,
                    bottom: -reach,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: ring,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              AnimatedContainer(
                duration: context.calm
                    ? Duration.zero
                    : const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(selected ? 22 : 16),
                ),
              ),
              Positioned.fill(
                child: Icon(
                  Icons.check_rounded,
                  size: 20,
                  color: selected ? onSolid(color) : Colors.transparent,
                ),
              ),
              if (owner != null && !selected)
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: ui.dim,
                      shape: BoxShape.circle,
                      border: Border.all(color: ui.card, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon choice in two rows; "More" opens all of them. Values are the stored
/// emoji (see `category_icons.dart`).
class IconPicker extends StatelessWidget {
  const IconPicker({
    super.key,
    this.dense = false,
    required this.choices,
    required this.value,
    required this.color,
    required this.onChanged,
  });

  /// Six to a row on white cards, instead of five on a grey fill.
  final bool dense;
  final List<String> choices;
  final String value;
  final Color color;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) =>
      _fives(row: 8, gap: 8, across: dense ? 6 : 5, [
        for (final e in foldAround(choices, value, max: dense ? 11 : _shown))
          _tile(
            context,
            e,
            () => onChanged(e),
            fill: dense ? context.ui.card : null,
          ),
        UiMore(
          label: 'More icons',
          width: double.infinity,
          height: dense ? 50 : 56,
          radius: dense ? 17 : 19,
          color: dense ? context.ui.card : null,
          onTap: (anchor) async {
            final picked = await showUiPopup<String>(
              context,
              anchor: anchor,
              title: 'Choose an icon',
              bottom: 176,
              height: 440,
              builder: (popup) => _fives(row: 8, gap: 8, [
                for (final e in choices)
                  _tile(
                    popup,
                    e,
                    () => Navigator.of(popup).pop(e),
                    fill: popup.ui.popupFill,
                  ),
              ]),
            );
            if (picked != null) onChanged(picked);
          },
        ),
      ]);

  Widget _tile(
    BuildContext context,
    String emoji,
    VoidCallback onTap, {
    Color? fill,
  }) {
    final selected = emoji == value;
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      selected: selected,
      label: nameForEmoji(emoji),
      sx: 0.88,
      sy: 0.8,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: dense ? 50 : 56,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : (fill ?? ui.fill),
          borderRadius: BorderRadius.circular(dense ? 17 : 19),
        ),
        child: CategoryIcon(
          emoji,
          size: 24,
          color: selected
              ? onSolid(color)
              : dense
              ? ui.text
              : ui.dim,
        ),
      ),
    );
  }
}

/// Small heading above a group inside a form.
class UiFormLabel extends StatelessWidget {
  const UiFormLabel(this.text, {super.key, this.top = 18});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 8),
    child: Text(
      text,
      style: sora(15, 22, weight: FontWeight.w600, color: context.ui.text),
    ),
  );
}

/// A setting in a form: name, what it does, and a switch.
class UiSwitchRow extends StatelessWidget {
  const UiSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: inter(15, 20, weight: FontWeight.w600, color: ui.text),
                ),
                if (subtitle != null)
                  Text(subtitle!, style: inter(13, 18, color: ui.dim)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          UiSwitch(
            value: value,
            onChanged: onChanged,
            label: subtitle == null ? title : '$title. $subtitle',
          ),
        ],
      ),
    );
  }
}
