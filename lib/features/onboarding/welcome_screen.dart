import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/ui.dart';
import '../profile/profile_provider.dart';

/// First-launch Welcome/Onboarding screen (FR-44–FR-50).
/// Name is mandatory, phone/email optional. Saving writes straight into the
/// same [profileProvider] Settings/Profile already uses; the app root
/// (`app.dart`) watches that provider and swaps to [HomeScreen] on its own
/// once `profile.name` is non-empty, so this screen never navigates itself.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  bool _seeded = false;
  bool _saving = false;
  bool _more = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  /// Seeds phone/email (not name — definitionally blank whenever this screen
  /// is reachable) in case an existing install already saved them via the
  /// Profile screen before ever entering a name.
  void _seed(Profile profile) {
    if (_seeded) return;
    _seeded = true;
    _phone.text = profile.phone;
    _email.text = profile.email;
    _more = profile.phone.isNotEmpty || profile.email.isNotEmpty;
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      showUiToast(context, 'Type a name to get started');
      return;
    }
    setState(() => _saving = true);
    await ref
        .read(profileProvider.notifier)
        .save(
          Profile(
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            email: _email.text.trim(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(profileProvider).whenData(_seed);
    final ui = context.ui;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final top = MediaQuery.paddingOf(context).top;

    return UiLightStatusBar(
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: UiGradients.hero),
          child: LayoutBuilder(
            // Anchored to the bottom, so with the keyboard up the form and
            // its button stay in view and the logo is what scrolls away.
            builder: (context, box) => SingleChildScrollView(
              reverse: true,
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: top + 20 > 74 ? top + 20 : 74),
                      const _Brand(),
                      const Spacer(),
                      const SizedBox(height: 24),
                      Container(
                        constraints: BoxConstraints(
                          minHeight: typing ? 0 : 446,
                        ),
                        padding: EdgeInsets.fromLTRB(
                          22,
                          26,
                          22,
                          22 + MediaQuery.paddingOf(context).bottom,
                        ),
                        decoration: BoxDecoration(
                          color: ui.card,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(38),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _form(context),
                            Column(
                              children: [
                                const SizedBox(height: 14),
                                Text(
                                  'Everything stays on your phone, and it '
                                  'works offline.',
                                  textAlign: TextAlign.center,
                                  style: inter(13, 18, color: ui.dim),
                                ),
                                const SizedBox(height: 14),
                                UiCta(
                                  label: 'Get started',
                                  onTap: _saving ? null : _save,
                                ),
                              ],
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
      ),
    );
  }

  Widget _form(BuildContext context) {
    final ui = context.ui;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'What should we call you?',
            style: sora(23, 32, color: ui.text),
          ),
        ),
        const SizedBox(height: 14),
        _box(
          _name,
          'Your name',
          height: 68,
          size: 22,
          capitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 10),
        if (!_more)
          Align(
            alignment: Alignment.centerLeft,
            child: Squash(
              onTap: () => setState(() => _more = true),
              label: 'Add phone or email',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 20, color: ui.primaryText),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Add phone or email',
                        style: inter(
                          14,
                          20,
                          weight: FontWeight.w600,
                          color: ui.primaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Rise(
            child: Row(
              children: [
                Expanded(
                  child: _box(
                    _phone,
                    'Phone',
                    height: 52,
                    size: 15,
                    keyboardType: TextInputType.phone,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _box(
                    _email,
                    'Email',
                    height: 52,
                    size: 15,
                    keyboardType: TextInputType.emailAddress,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _box(
    TextEditingController controller,
    String hint, {
    required double height,
    required double size,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    final ui = context.ui;
    final style = sora(
      size,
      size * 1.35,
      weight: FontWeight.w600,
      color: ui.text,
    );
    return Container(
      constraints: BoxConstraints(minHeight: height),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: ui.fill,
        borderRadius: BorderRadius.circular(22),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        style: style,
        decoration: uiInput(
          context,
          hint: hint,
        ).copyWith(hintStyle: style.copyWith(color: ui.dim)),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Rise(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              cssShadow(const Offset(0, 18), 40, const Color(0x59140A3C)),
            ],
          ),
          child: const SpendlyLogo(size: 120, radius: 40),
        ),
      ),
      const SizedBox(height: 22),
      Rise(
        index: 1,
        child: Text(
          'Spendly',
          style: sora(40, 50, color: Colors.white, tracking: -0.04),
        ),
      ),
      Rise(
        index: 2,
        child: Text(
          'Know where your money goes',
          textAlign: TextAlign.center,
          style: inter(17, 26, color: Colors.white),
        ),
      ),
    ],
  );
}
