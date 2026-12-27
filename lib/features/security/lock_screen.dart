import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/ui.dart';
import 'app_lock_provider.dart';

/// Shown in place of the app whenever App Lock is on and the session hasn't
/// been unlocked yet (cold start — see `app.dart`). Prompts automatically on
/// first build; both buttons are the retry path for a cancelled or failed
/// attempt. The phone's own prompt is what offers the PIN fallback.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  bool _authenticating = false;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _attempt());
  }

  Future<void> _attempt() async {
    if (_authenticating || _open) return;
    setState(() => _authenticating = true);
    final ok = await ref.read(appLockServiceProvider).authenticate();
    if (!mounted) return;
    setState(() {
      _authenticating = false;
      _open = ok;
    });
    if (!ok) return;
    // Long enough to see the tick land.
    if (!context.calm) await Future<void>.delayed(UiCta.doneHold);
    if (mounted) ref.read(appUnlockedProvider.notifier).set(true);
  }

  @override
  Widget build(BuildContext context) => UiLightStatusBar(
    child: Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AngleGradient(
            160,
            colors: [Color(0xFF1B1533), Color(0xFF2A1F5C), Color(0xFF4F2A78)],
            stops: [0, 0.7, 1],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: box.maxHeight,
                  minWidth: box.maxWidth,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      SizedBox(height: box.maxHeight * 96 / 844),
                      const Rise(child: SpendlyLogo(size: 68, radius: 24)),
                      const SizedBox(height: 18),
                      Rise(
                        index: 1,
                        child: Text(
                          'Spendly is locked',
                          textAlign: TextAlign.center,
                          style: sora(26, 34, color: Colors.white),
                        ),
                      ),
                      SizedBox(height: box.maxHeight * 130 / 844),
                      FingerButton(open: _open, onTap: _attempt),
                      const Spacer(),
                      const SizedBox(height: 40),
                      Text(
                        'Touch to unlock',
                        style: inter(
                          16,
                          22,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      Squash(
                        onTap: _attempt,
                        label: 'Use phone PIN',
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.center,
                          child: Text(
                            'Use phone PIN',
                            style: inter(
                              14,
                              20,
                              color: const Color(0xFFC5BFE3),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: box.maxHeight * 60 / 844),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Fingerprint button with two rings spreading from it.
class FingerButton extends StatefulWidget {
  const FingerButton({
    super.key,
    required this.open,
    required this.onTap,
    this.size = 176,
  });

  final bool open;
  final VoidCallback onTap;
  final double size;

  @override
  State<FingerButton> createState() => FingerButtonState();
}

class FingerButtonState extends State<FingerButton>
    with SingleTickerProviderStateMixin {
  late final _rings = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.calm ? _rings.stop() : _rings.repeat();
  }

  @override
  void dispose() {
    _rings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final swap = context.calm
        ? Duration.zero
        : const Duration(milliseconds: 500);
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final delay in const [0.0, 0.5])
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _rings,
                  builder: (context, _) {
                    final t = Curves.easeOutCubic.transform(
                      (_rings.value + delay) % 1,
                    );
                    if (!_rings.isAnimating) return const SizedBox();
                    return Opacity(
                      opacity: 0.7 * (1 - t),
                      child: Transform.scale(
                        scale: 1 + 0.45 * t,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              widget.size * 64 / 176,
                            ),
                            border: Border.all(
                              color: const Color(0xFF8B84F6),
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          Squash(
            onTap: widget.onTap,
            label: 'Unlock',
            sx: 0.88,
            sy: 0.84,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                gradient: const AngleGradient(
                  135,
                  colors: [UiPalette.primary, UiPalette.pink],
                ),
                borderRadius: BorderRadius.circular(widget.size * 64 / 176),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedScale(
                    scale: widget.open ? 0.4 : 1,
                    duration: swap,
                    curve: SpringCurve.bounce,
                    child: AnimatedOpacity(
                      opacity: widget.open ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.fingerprint_rounded,
                        size: widget.size * 84 / 176,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  AnimatedScale(
                    scale: widget.open ? 1 : 0,
                    duration: swap,
                    curve: SpringCurve.bounce,
                    child: Icon(
                      Icons.check_rounded,
                      size: widget.size * 84 / 176,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
