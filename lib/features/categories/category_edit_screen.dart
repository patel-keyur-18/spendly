import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/ui/ui.dart';
import 'category_repository.dart';

/// Every icon a category can have, as the emoji that is stored for it (FR-10).
const _iconChoices = [
  '🏋️',
  '🍔',
  '☕',
  '🛒',
  '🚕',
  '✈️',
  '🏠',
  '🎬',
  '💊',
  '🧾',
  '📦',
  '🍺',
  '🎁',
  '⛽',
  '📱',
  '💡',
  '👕',
  '🏥',
  '🎓',
  '🐶',
  '💇',
  '🎮',
  '📚',
  '🚌',
  '💳',
  '💰',
  '🍎',
  '🌮',
  '🎧',
  '🛍️',
  '🏦',
  '🛡️',
  '📺',
  '🌐',
  '💧',
  '🅿️',
  '🚗',
  '📈',
  '💼',
  '🎗️',
  '👶',
  '🐾',
  '🧺',
  '🖥️',
  '🎂',
  '🧳',
  '🍕',
  '🧧',
  '🔧',
  '🧴',
];

/// Opens the add or edit screen for a category.
///
/// With [card], the tile that was tapped, it grows out of that.
Future<void> openCategoryEdit(
  BuildContext context, {
  CategoryRow? existing,
  BuildContext? card,
}) => card == null
    ? Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CategoryEditScreen(existing: existing),
        ),
      )
    : pushGrowing<void>(
        card,
        page: (_) => CategoryEditScreen(existing: existing),
        color: tint(
          existing == null ? UiPalette.primary : Color(existing.colorValue),
          16,
        ),
        radius: 30,
      );

/// Add or edit a category. [existing] null = create mode. Save/archive/
/// unarchive go through [CategoryRepository]; archive never deletes (FR-11).
class CategoryEditScreen extends ConsumerStatefulWidget {
  const CategoryEditScreen({super.key, this.existing});

  final CategoryRow? existing;

  @override
  ConsumerState<CategoryEditScreen> createState() => _CategoryEditScreenState();
}

class _CategoryEditScreenState extends ConsumerState<CategoryEditScreen> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late String _icon = widget.existing?.icon ?? '🍔';
  late int _color = widget.existing?.colorValue ?? UiPalette.primary.toARGB32();
  late bool _shown = !(widget.existing?.isArchived ?? false);
  bool _saving = false;
  bool _done = false;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// The chosen colour, darkened enough for white text on top.
  Color get _header {
    final c = Color.alphaBlend(const Color(0x3D0A0818), Color(_color));
    return c.computeLuminance() > 0.35 ? Color.lerp(c, Colors.black, 0.28)! : c;
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final usedBy = <int, String>{
      for (final c in ref.watch(allCategoriesProvider).value ?? const [])
        if (c.id != widget.existing?.id) c.colorValue: c.name,
    };
    final color = Color(_color);
    return UiLightStatusBar(
      child: AnimatedContainer(
        duration: context.calm
            ? Duration.zero
            : const Duration(milliseconds: 400),
        color: _header,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Chain(
            child: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _preview(),
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.fromLTRB(
                                20,
                                22,
                                20,
                                14 + MediaQuery.paddingOf(context).bottom,
                              ),
                              decoration: BoxDecoration(
                                color: ui.card,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(34),
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: inLine([
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const UiFormLabel('Colour', top: 0),
                                      ColourPicker(
                                        value: _color,
                                        usedBy: usedBy,
                                        onChanged: (v) =>
                                            setState(() => _color = v),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const UiFormLabel('Icon', top: 0),
                                      IconPicker(
                                        choices: _iconChoices,
                                        value: _icon,
                                        color: color,
                                        onChanged: (v) =>
                                            setState(() => _icon = v),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (_isEdit) ...[
                                    UiSwitchRow(
                                      title: 'Show in quick add',
                                      subtitle:
                                          'Turn off to hide it from the grid',
                                      value: _shown,
                                      onChanged: (v) =>
                                          setState(() => _shown = v),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      UiCta(
                                        label: _isEdit
                                            ? 'Save category'
                                            : 'Add category',
                                        done: _done,
                                        onTap: _saving ? null : _save,
                                      ),
                                      if (_isEdit) ...[
                                        const SizedBox(height: 4),
                                        UiTextButton(
                                          label: widget.existing!.isArchived
                                              ? 'Bring this category back'
                                              : 'Archive this category',
                                          color: ui.dim,
                                          height: 46,
                                          onTap: _toggleArchived,
                                        ),
                                      ],
                                    ],
                                  ),
                                ]),
                              ),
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
        ),
      ),
    );
  }

  /// The category as it will look, with its name typed straight on.
  Widget _preview() => Padding(
    padding: const EdgeInsets.fromLTRB(uiGutter, 0, uiGutter, 34),
    child: Column(
      children: [
        UiTopBar(
          title: _isEdit ? 'Edit category' : 'New category',
          close: true,
          onColor: true,
          actions: [
            if (_isEdit)
              UiIconButton(
                icon: Icons.delete_rounded,
                label: 'Delete',
                background: const Color(0x38FFFFFF),
                color: Colors.white,
                onTap: _confirmDelete,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Pop(
          trigger: (_icon, _color),
          child: Container(
            width: 92,
            height: 92,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0x3DFFFFFF),
              borderRadius: BorderRadius.circular(32),
            ),
            child: CategoryIcon(_icon, size: 46, color: Colors.white),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          constraints: const BoxConstraints(maxWidth: 280),
          height: 10 + MediaQuery.textScalerOf(context).scale(38),
          alignment: Alignment.center,
          child: OverflowBox(
            maxHeight: double.infinity,
            child: TextField(
              controller: _name,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.words,
              cursorColor: Colors.white,
              style: sora(28, 38, color: Colors.white, tracking: 0),
              decoration: uiInput(context, hint: 'Name it').copyWith(
                hintStyle: sora(
                  28,
                  38,
                  color: const Color(0xB3FFFFFF),
                  tracking: 0,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _toggleArchived() async {
    final repo = ref.read(categoryRepositoryProvider);
    widget.existing!.isArchived
        ? await repo.unarchive(widget.existing!.id)
        : await repo.archive(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmDelete() async {
    final resolved = await showUiDialog<bool>(
      context,
      builder: (_) => _DeleteCategoryDialog(categoryId: widget.existing!.id),
    );
    if (resolved == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showUiToast(context, 'Enter a name');
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(categoryRepositoryProvider);
    if (_isEdit) {
      final id = widget.existing!.id;
      await repo.rename(id, name);
      await repo.setIcon(id, _icon);
      await repo.recolor(id, _color);
      // "Show in quick add" is what archiving means: hidden from new
      // expenses, everything already logged untouched.
      if (_shown == widget.existing!.isArchived) {
        _shown ? await repo.unarchive(id) : await repo.archive(id);
      }
    } else {
      await repo.create(name: name, icon: _icon, colorValue: _color);
    }
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick<void>(context);
  }
}

enum _DeletePhase { confirm, deleting, blocked }

/// Confirm-then-delete, morphing in place into a "can't delete" state when
/// the category is still referenced by an expense — one continuous dialog
/// instead of a confirm dialog followed by a separate SnackBar.
class _DeleteCategoryDialog extends ConsumerStatefulWidget {
  const _DeleteCategoryDialog({required this.categoryId});

  final int categoryId;

  @override
  ConsumerState<_DeleteCategoryDialog> createState() =>
      _DeleteCategoryDialogState();
}

class _DeleteCategoryDialogState extends ConsumerState<_DeleteCategoryDialog> {
  _DeletePhase _phase = _DeletePhase.confirm;
  int _blockedCount = 0;

  Future<void> _attemptDelete() async {
    setState(() => _phase = _DeletePhase.deleting);
    final blockedCount = await ref
        .read(categoryRepositoryProvider)
        .tryDelete(widget.categoryId);
    if (!mounted) return;
    if (blockedCount == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _phase = _DeletePhase.blocked;
        _blockedCount = blockedCount;
      });
    }
  }

  Future<void> _archiveInstead() async {
    await ref.read(categoryRepositoryProvider).archive(widget.categoryId);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == _DeletePhase.blocked) {
      return UiDialogCard(
        icon: Icons.archive_rounded,
        color: const Color(0xFFB45309),
        title: "This category is in use",
        message:
            '$_blockedCount ${_blockedCount == 1 ? 'expense uses' : 'expenses use'} '
            'it. Archive it instead to hide it when you add an expense.',
        actions: [
          UiDialogButton(
            label: 'Keep it',
            onTap: () => Navigator.of(context).pop(false),
          ),
          UiDialogButton(
            label: 'Archive',
            color: const Color(0xFFB45309),
            onTap: _archiveInstead,
          ),
        ],
      );
    }

    final deleting = _phase == _DeletePhase.deleting;
    return UiDialogCard(
      icon: Icons.delete_rounded,
      color: uiDeleteColor,
      title: 'Delete this category?',
      message: "This can't be undone.",
      actions: [
        UiDialogButton(
          label: 'Keep it',
          onTap: deleting ? null : () => Navigator.of(context).pop(false),
        ),
        UiDialogButton(
          label: 'Delete',
          color: uiDeleteColor,
          onTap: deleting ? null : _attemptDelete,
        ),
      ],
    );
  }
}
