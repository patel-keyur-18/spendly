import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/ui/ui.dart';
import 'event_edit_screen.dart';
import 'tag_look.dart';
import 'tag_repository.dart';

/// Archived events: hidden from the event list and from Add expense, but never
/// lost. Tap one to bring it back or delete it for good.
class ArchivedEventsScreen extends ConsumerWidget {
  const ArchivedEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const title = 'Archived events';
    return ref
        .watch(allTagsProvider)
        .when(
          loading: () => const UiStatePage(title: title, child: UiLoading()),
          error: (e, _) => UiStatePage(
            title: title,
            child: UiError(
              message: "Couldn't load events.",
              onRetry: () => ref.invalidate(allTagsProvider),
            ),
          ),
          data: (tags) {
            final archived = [
              for (final TagRow t in tags)
                if (t.isArchived) t,
            ];
            if (archived.isEmpty) {
              return const UiStatePage(
                title: title,
                child: UiEmpty(
                  icon: Icons.inventory_2_rounded,
                  message: 'No archived events.',
                ),
              );
            }
            return UiPage(
              title: title,
              children: [
                for (final (i, t) in archived.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Rise(
                      index: i,
                      child: UiCard(
                        radius: 24,
                        padding: const EdgeInsets.fromLTRB(12, 4, 14, 4),
                        label: '${t.name}, archived',
                        onTap: () => showTagEditSheet(context, existing: t),
                        child: UiRow(
                          leading: UiIconBox(
                            tripIcon(t),
                            Color(t.colorValue),
                            size: 46,
                            radius: 16,
                          ),
                          title: t.name,
                          subtitle: tripDates(t) ?? 'No dates',
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            size: 22,
                            color: context.ui.dim,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
  }
}
