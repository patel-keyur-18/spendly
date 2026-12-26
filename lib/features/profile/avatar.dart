import 'package:flutter/material.dart';

import '../../core/ui/ui.dart';
import 'profile_provider.dart';

/// The 5 preset avatar colours (FR-54). Index 0 is the default (FR-55). The
/// index is what's stored, so the order must not change.
const avatarColors = <Color>[
  UiPalette.pink, // default
  UiPalette.amberFill,
  Color(0xFF14B8A6),
  UiPalette.primary,
  Color(0xFFD946EF),
];

Color avatarColorAt(int? index) =>
    avatarColors[(index ?? 0).clamp(0, avatarColors.length - 1)];

/// Pure, never throws, never returns something unrenderable (FR-55) — even
/// for a blank, single-word, multi-word, or emoji-only name.
String initialsFor(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '';

  String firstGrapheme(String w) {
    final chars = w.characters;
    return chars.isEmpty ? '' : chars.first.toUpperCase();
  }

  if (words.length == 1) return firstGrapheme(words.first);
  return firstGrapheme(words.first) + firstGrapheme(words.last);
}

/// Shared avatar render: a photo if one's set, else initials on a soft tint —
/// the one path used by Home, Profile, Edit profile and the photo picker, so
/// there is never a blank/broken-image state anywhere (FR-55).
class UiAvatar extends StatelessWidget {
  const UiAvatar({
    super.key,
    required this.profile,
    required this.size,
    required this.radius,
    this.fontSize,
    this.background,
  });

  /// Null while the profile is still loading: an empty tint, never a spinner.
  final Profile? profile;
  final double size;
  final double radius;
  final double? fontSize;

  /// Solid backing for use on a coloured header.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final photo = profile?.photoBytes;
    final base = avatarColorAt(profile?.avatarColorIndex);
    final isDefault = base == avatarColors.first;
    final onLight = background != null && background!.computeLuminance() > 0.5;
    // Deep enough to read on the tint in light mode, pale in dark.
    final ink = isDefault
        ? (onLight ? UiPalette.light.avatarText : ui.avatarText)
        : ui.isDark && !onLight
        ? Color.lerp(base, Colors.white, 0.45)!
        : Color.lerp(base, Colors.black, 0.42)!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: size,
        child: ColoredBox(
          color: background ?? tint(base, 20),
          child: photo != null
              ? Image.memory(photo, fit: BoxFit.cover, gaplessPlayback: true)
              : Center(
                  child: MediaQuery.withNoTextScaling(
                    child: Text(
                      initialsFor(profile?.name ?? ''),
                      style: sora(
                        fontSize ?? (size * 0.4).roundToDouble(),
                        fontSize == null ? size * 0.5 : fontSize! * 1.25,
                        color: ink,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
