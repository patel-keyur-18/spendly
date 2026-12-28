import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/ui.dart';
import '../../../features/security/app_lock_provider.dart';
import '../../../features/security/lock_screen.dart' show FingerButton;
import '../macos_window.dart';

/// Shown in place of the app when App lock is on and it hasn't been unlocked
/// since it was opened. Asks straight away; both buttons ask again. The Mac's
/// own prompt is what takes the password instead of a finger.
class MacosLockScreen extends ConsumerStatefulWidget {
  const MacosLockScreen({super.key});

  @override
  ConsumerState<MacosLockScreen> createState() => _MacosLockScreenState();
}

class _MacosLockScreenState extends ConsumerState<MacosLockScreen> {
  bool _asking = false, _open = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  Future<void> _ask() async {
    if (_asking || _open) return;
    _asking = true;
    final ok = await ref.read(appLockServiceProvider).authenticate();
    if (!mounted) return;
    setState(() {
      _asking = false;
      _open = ok;
    });
    if (!ok) return;
    // Long enough to see the tick land.
    if (!context.calm) await Future<void>.delayed(UiCta.doneHold);
    if (mounted) ref.read(appUnlockedProvider.notifier).set(true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: MacosNight(
      child: Chain(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const Rise(child: SpendlyLogo(size: 76, radius: 24)),
                const SizedBox(height: 18),
                Rise(
                  index: 1,
                  child: Text(
                    'Spendly is locked',
                    style: sora(30, 40, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 62),
                Rise(
                  index: 2,
                  child: FingerButton(open: _open, onTap: _ask, size: 148),
                ),
                const SizedBox(height: 52),
                Rise(
                  index: 3,
                  child: Text(
                    'Use Touch ID',
                    style: inter(
                      16,
                      20,
                      weight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                Rise(
                  index: 4,
                  child: Squash(
                    onTap: _ask,
                    label: 'Use your Mac password',
                    focusRadius: 14,
                    child: SizedBox(
                      height: 44,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            'Use your Mac password',
                            style: inter(
                              14,
                              20,
                              color: const Color(0xFFC9C4E4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Deep plum with a glow from below, used while locked and at first launch.
class MacosNight extends StatelessWidget {
  const MacosNight({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF17122B), Color(0xFF2A2160)],
      ),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.56, 1.16),
          radius: 0.9,
          colors: [Color(0xFF4B2470), Color(0x004B2470)],
          stops: [0, 0.7],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 52,
            child: MacosDragArea(),
          ),
          child,
        ],
      ),
    ),
  );
}
