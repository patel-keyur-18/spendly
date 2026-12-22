import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/ui.dart';
import 'avatar.dart';
import 'avatar_picker_screen.dart';
import 'profile_provider.dart';

/// Edit profile (FR-52): name, phone and email, with the photo at the top
/// opening the photo picker.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  bool _seeded = false;
  bool _saving = false;
  bool _done = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _seed(Profile profile) {
    if (_seeded) return;
    _seeded = true;
    _name.text = profile.name;
    _email.text = profile.email;
    _phone.text = profile.phone;
  }

  Future<void> _save() async {
    // A blank name sends the app back to the welcome screen, so ask instead.
    if (_name.text.trim().isEmpty) {
      showUiToast(context, 'Enter your name');
      return;
    }
    setState(() => _saving = true);
    final current = ref.read(profileProvider).value ?? const Profile();
    await ref
        .read(profileProvider.notifier)
        .save(
          current.copyWith(
            name: _name.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
          ),
        );
    if (!mounted) return;
    setState(() => _done = true);
    if (!context.calm) await Future<void>.delayed(UiCta.doneHold);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    const title = 'Edit profile';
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
    return UiFillPage(
      title: title,
      white: true,
      gutter: 22,
      children: [
        Rise(
          child: Squash(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AvatarPickerScreen()),
            ),
            label: 'Change photo',
            sx: 0.97,
            sy: 0.93,
            child: Container(
              constraints: const BoxConstraints(minHeight: 190),
              decoration: BoxDecoration(
                gradient: AngleGradient(
                  135,
                  colors: [
                    tint(UiPalette.primary, 28),
                    tint(UiPalette.pink, 28),
                  ],
                ),
                borderRadius: BorderRadius.circular(36),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  UiAvatar(
                    profile: profile,
                    size: 92,
                    radius: 34,
                    fontSize: 37,
                    background: ui.card,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Change photo',
                    style: inter(
                      14,
                      20,
                      weight: FontWeight.w600,
                      color: ui.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Rise(
          index: 1,
          child: _Line(
            label: 'Name',
            controller: _name,
            hint: 'Your name',
            capitalization: TextCapitalization.words,
          ),
        ),
        Rise(
          index: 2,
          child: _Line(
            label: 'Phone',
            controller: _phone,
            hint: 'Not added',
            keyboardType: TextInputType.phone,
          ),
        ),
        Rise(
          index: 3,
          child: _Line(
            label: 'Email',
            controller: _email,
            hint: 'Not added',
            keyboardType: TextInputType.emailAddress,
          ),
        ),
        // Read-only: multi-currency is v2, see PROGRESS.md.
        const Rise(
          index: 4,
          child: _Line(label: 'Currency', value: 'Indian rupee'),
        ),
        const Spacer(),
        const SizedBox(height: 20),
        UiCta(
          label: 'Save changes',
          done: _done,
          onTap: _saving ? null : _save,
        ),
      ],
    );
  }
}

/// Label on the left, what's typed on the right, a hairline underneath.
class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    this.controller,
    this.value,
    this.hint,
    this.keyboardType,
    this.capitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController? controller;
  final String? value;
  final String? hint;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final style = inter(17, 24, weight: FontWeight.w600, color: ui.text);
    return Container(
      constraints: const BoxConstraints(minHeight: 70),
      decoration: BoxDecoration(
        border: controller == null
            ? null
            : Border(bottom: BorderSide(color: ui.line)),
      ),
      child: MergeSemantics(
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 92),
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text(label, style: inter(14, 20, color: ui.dim)),
              ),
            ),
            Expanded(
              child: controller == null
                  ? Text(value!, style: style)
                  : TextField(
                      controller: controller,
                      keyboardType: keyboardType,
                      textCapitalization: capitalization,
                      style: style,
                      decoration: uiInput(
                        context,
                        hint: hint,
                      ).copyWith(hintStyle: style.copyWith(color: ui.dim)),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
