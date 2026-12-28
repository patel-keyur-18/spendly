import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/ui.dart';
import '../macos_sync.dart';
import '../macos_window.dart';
import 'macos_lock_screen.dart' show MacosNight;
import 'macos_sync_screen.dart' show SyncProblem, syncSteps;

/// The first launch, before anything has been brought over: what this is, and
/// how to get the first copy.
class MacosFirstScreen extends ConsumerWidget {
  const MacosFirstScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final step = ref.watch(syncProvider);
    return Scaffold(
      body: Chain(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: MacosNight(
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(64, 72, 48, 72),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Rise(child: SpendlyLogo(size: 72, radius: 23)),
                        const Spacer(),
                        Rise(
                          index: 1,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your money, on a bigger screen',
                                style: sora(46, 56, color: Colors.white),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'A copy of the Spendly on your iPhone, to '
                                'look through whenever you like. Nothing can '
                                'be changed here.',
                                style: inter(
                                  17,
                                  26,
                                  color: const Color(0xFFC9C4E4),
                                ),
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
            Expanded(
              child: Stack(
                children: [
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 52,
                    child: MacosDragArea(),
                  ),
                  Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 64),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Rise(
                              child: Text(
                                'Bring it over',
                                style: sora(24, 32, color: ui.text),
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (final (i, s) in syncSteps.indexed)
                              Rise(
                                index: i + 1,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      UiIconBox(
                                        s.icon,
                                        const [
                                          UiPalette.primary,
                                          UiPalette.pink,
                                          Color(0xFF14B8A6),
                                        ][i],
                                        size: 52,
                                        radius: 18,
                                        solid: true,
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s.title,
                                              style: inter(
                                                16,
                                                24,
                                                weight: FontWeight.w600,
                                                color: ui.text,
                                              ),
                                            ),
                                            Text(
                                              s.text,
                                              style: inter(
                                                14,
                                                20,
                                                color: ui.dim,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(height: 22),
                            Rise(
                              index: 5,
                              child: UiCta(
                                label: step is SyncBusy
                                    ? step.what
                                    : 'Choose file',
                                onTap: step is SyncBusy
                                    ? null
                                    : ref.read(syncProvider.notifier).choose,
                              ),
                            ),
                            if (step case SyncIdle(:final problem?)) ...[
                              const SizedBox(height: 14),
                              SyncProblem(problem),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
