import 'package:flutter/material.dart';

import 'motion.dart';
import 'surfaces.dart';
import 'ui_theme.dart';

/// A form whose answer stays in view: the fields scroll, and [footer] sits on
/// a white card pinned to the bottom.
class UiFooterPage extends StatelessWidget {
  const UiFooterPage({
    super.key,
    required this.title,
    required this.children,
    required this.footer,
    this.actions = const [],
    this.close = false,
  });

  final String title;
  final List<Widget> actions;
  final bool close;
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final pad = MediaQuery.paddingOf(context);
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: Chain(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(uiGutter, pad.top, uiGutter, 20),
                children: [
                  UiTopBar(title: title, actions: actions, close: close),
                  ...inLine(children),
                ],
              ),
            ),
            // Makes room for the field being typed in.
            if (!typing)
              FromBelow(
                after: 120,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    uiGutter,
                    14,
                    uiGutter,
                    18 + pad.bottom,
                  ),
                  decoration: BoxDecoration(
                    color: ui.card,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                    boxShadow: [
                      cssShadow(
                        const Offset(0, -8),
                        30,
                        const Color(0x17141428),
                      ),
                    ],
                  ),
                  child: footer,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A white card holding rows of settings.
class UiSettingsCard extends StatelessWidget {
  const UiSettingsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => UiCard(
    radius: 26,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    child: UiDivided(children: children),
  );
}
