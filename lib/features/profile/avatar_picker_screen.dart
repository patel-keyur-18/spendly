import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/ui/ui.dart';
import '../expenses/quick_add_screen.dart' show showPhotoSourceSheet;
import 'avatar.dart';
import 'profile_provider.dart';

/// Photo picker (FR-53, FR-54): a real photo, or initials on one of five
/// colours.
class AvatarPickerScreen extends ConsumerStatefulWidget {
  const AvatarPickerScreen({super.key});

  @override
  ConsumerState<AvatarPickerScreen> createState() => _AvatarPickerScreenState();
}

class _AvatarPickerScreenState extends ConsumerState<AvatarPickerScreen> {
  Uint8List? _photoBytes;
  int? _colorIndex;
  bool _seeded = false;
  bool _saving = false;
  bool _done = false;

  void _seed(Profile profile) {
    if (_seeded) return;
    _seeded = true;
    _photoBytes = profile.photoBytes;
    _colorIndex = profile.avatarColorIndex;
  }

  Future<void> _pickPhoto() async {
    final source = await showPhotoSourceSheet(context, title: 'Your photo');
    if (source == null) return;

    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    final bytes = await File(picked.path).readAsBytes();

    setState(() {
      _photoBytes = bytes;
      _colorIndex = null;
    });
  }

  void _pickColor(int index) {
    setState(() {
      _colorIndex = index;
      _photoBytes = null;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final current = ref.read(profileProvider).value ?? const Profile();
    await ref
        .read(profileProvider.notifier)
        .save(
          current.copyWith(
            photoBytes: _photoBytes,
            clearPhotoBytes: _photoBytes == null,
            avatarColorIndex: _colorIndex,
            clearAvatarColorIndex: _colorIndex == null,
          ),
        );
    if (!mounted) return;
    setState(() => _done = true);
    if (!context.calm) await Future<void>.delayed(UiCta.doneHold);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    const title = 'Your photo';
    final async = ref.watch(profileProvider);
    final profile = async.value;
    if (profile == null) {
      return UiStatePage(
        title: title,
        white: true,
        child: async.hasError
            ? UiError(
                message: "Couldn't load your profile.",
                onRetry: () => ref.invalidate(profileProvider),
              )
            : const UiLoading(),
      );
    }
    _seed(profile);
    final ui = context.ui;
    final preview = profile.copyWith(
      photoBytes: _photoBytes,
      clearPhotoBytes: _photoBytes == null,
      avatarColorIndex: _colorIndex,
      clearAvatarColorIndex: _colorIndex == null,
    );
    return UiFillPage(
      title: title,
      white: true,
      gutter: 22,
      children: [
        const SizedBox(height: 18),
        Center(
          child: Pop(
            trigger: (_colorIndex, _photoBytes),
            child: UiAvatar(profile: preview, size: 148, radius: 54),
          ),
        ),
        const SizedBox(height: 26),
        UiButton(
          label: _photoBytes == null ? 'Choose a photo' : 'Choose another',
          icon: Icons.photo_camera_rounded,
          iconColor: ui.primaryText,
          onTap: _pickPhoto,
        ),
        const UiSection('Or your initials on a colour', inset: 0, size: 15),
        Row(
          children: [
            for (var i = 0; i < avatarColors.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _ColourTile(
                  color: avatarColors[i],
                  index: i,
                  selected: _photoBytes == null && (_colorIndex ?? 0) == i,
                  onTap: () => _pickColor(i),
                ),
              ),
            ],
          ],
        ),
        const Spacer(),
        const SizedBox(height: 20),
        UiCta(label: 'Save photo', done: _done, onTap: _saving ? null : _save),
      ],
    );
  }
}

class _ColourTile extends StatelessWidget {
  const _ColourTile({
    required this.color,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  static const _names = ['Pink', 'Amber', 'Teal', 'Indigo', 'Red'];

  @override
  Widget build(BuildContext context) => Squash(
    onTap: onTap,
    selected: selected,
    label: _names[index],
    sx: 0.88,
    sy: 0.82,
    child: AnimatedContainer(
      duration: context.calm
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(selected ? 30 : 20),
      ),
      child: Icon(
        Icons.check_rounded,
        size: 26,
        color: selected ? onSolid(color) : Colors.transparent,
      ),
    ),
  );
}
