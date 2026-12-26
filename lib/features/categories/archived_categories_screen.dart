import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/ui/ui.dart';
import 'category_edit_screen.dart';
import 'category_repository.dart';

/// Archived categories (FR-11): hidden from Add expense, brought back in one
/// tap, or permanently removable from the edit screen a row opens.
class ArchivedCategoriesScreen extends ConsumerWidget {
  const ArchivedCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const title = 'Archived categories';
    final async = ref.watch(allCategoriesProvider);
    final all = async.value;
    if (all == null) {
      return UiStatePage(
        title: title,
        child: async.hasError
            ? UiError(
                message: "Couldn't load categories.",
                onRetry: () => ref.invalidate(allCategoriesProvider),
              )
            : const UiLoading(),
      );
    }
    final archived = <CategoryRow>[
      for (final c in all)
        if (c.isArchived) c,
    ];
    if (archived.isEmpty) {
      return const UiStatePage(
        title: title,
        child: UiEmpty(
          icon: Icons.inventory_2_rounded,
          message: 'No archived categories.',
        ),
      );
    }
    return UiPage(
      title: title,
      children: [
        UiLiveRows(
          leaves: true,
          rows: [
            for (final (i, c) in archived.indexed)
              Padding(
                key: ValueKey(c.id),
                padding: const EdgeInsets.only(bottom: 10),
                child: Rise(
                  index: i,
                  child: UiCard(
                    radius: 24,
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Squash(
                            sx: 0.97,
                            sy: 0.93,
                            onTap: () => openCategoryEdit(context, existing: c),
                            child: UiRow(
                              leading: UiIconBox.category(
                                c.icon,
                                c.color,
                                size: 46,
                                radius: 16,
                              ),
                              title: c.name,
                              subtitle: 'Hidden from Add expense',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        UiButton(
                          label: 'Bring back',
                          semanticLabel: 'Bring back ${c.name}',
                          height: 44,
                          radius: 15,
                          color: context.ui.primaryText,
                          onTap: () => ref
                              .read(categoryRepositoryProvider)
                              .unarchive(c.id),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
