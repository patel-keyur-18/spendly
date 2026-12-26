import 'dart:io' show File;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/fx.dart';
import '../../core/money/fx_rate_service.dart' show homeCurrencyCode;
import '../../core/money/money.dart';
import '../../core/notify/notifications.dart';
import '../../core/ui/ui.dart';
import '../../core/widgets/repeat_picker.dart';
import '../budgets/budget_repository.dart';
import '../categories/category_repository.dart';
import '../home/dashboard_providers.dart';
import '../tags/event_edit_screen.dart';
import '../tags/tag_look.dart';
import '../tags/tag_repository.dart';
import '../accounts/account_picker_sheet.dart';
import '../accounts/account_repository.dart';
import '../accounts/accounts_screen.dart' show showAccountEditSheet;
import 'add_route.dart';
import 'expense_repository.dart';
import 'note_autocomplete.dart';
import 'receipt_repository.dart';
import 'recurring_schedule.dart';
import 'widgets/expense_tile.dart' show relativeDayLabel;

/// Fast expense entry (FR-2, FR-5): keypad + category grid, ≤3-tap save. The
/// amount sits on the brand gradient; everything you set about the expense is
/// on the sheet below it.
/// Reused for editing (FR-6, FR-15) when [editing] is supplied.
class QuickAddScreen extends ConsumerStatefulWidget {
  const QuickAddScreen({
    super.key,
    this.editing,
    this.duplicateOf,
    this.initialCategoryId,
    this.initialAccountId,
    this.initialRecurrence,
    this.initialAmount,
    this.initialNote,
  });

  final ExpenseRow? editing;

  /// Expense to copy the fields from, without editing it — "add again".
  /// Prefills like [editing] does, but saves as a brand-new expense dated
  /// today. Deliberately a separate field rather than a flag on [editing], so
  /// every edit-only code path (`_isEdit`, the update call, the FX freeze
  /// rule) keeps reading `editing` and stays untouched by a copy.
  final ExpenseRow? duplicateOf;

  /// Preselected category for a fresh entry (widget deep-link, FR-3). Ignored
  /// when [editing] is set (the edited expense's own category wins).
  final int? initialCategoryId;

  /// Account to start on instead of the default one, when adding from that
  /// account's own screen. Ignored when editing or copying.
  final int? initialAccountId;

  /// Repeat already set, when adding from the Recurring screen.
  final Recurrence? initialRecurrence;

  /// Amount and note already filled in, when adding what a savings goal was
  /// spent on. Ignored when editing or copying.
  final Money? initialAmount;
  final String? initialNote;

  @override
  ConsumerState<QuickAddScreen> createState() => _QuickAddScreenState();
}

/// What a freshly-opened Quick Add starts from: which expense supplies the
/// prefilled fields, and which date it opens on.
///
/// Pulled out as a free function so the edit-vs-copy split is testable without
/// a widget harness (same reason as [tripForDate]). The distinction matters
/// because only one of the two modes may write back to the source row — a copy
/// that took the edit path would overwrite the expense it was copied from.
({ExpenseRow? source, DateTime date}) quickAddPrefill({
  required ExpenseRow? editing,
  required ExpenseRow? duplicateOf,
  required DateTime now,
}) {
  return (
    source: editing ?? duplicateOf,
    // Only an edit inherits the original's date. "Add again" means again now.
    date: editing?.date ?? now,
  );
}

/// Choice made in the receipt preview sheet.
enum _ReceiptAction { replace, remove }

/// Categories shown in the quick-add grid once it folds the rest into a
/// "More" tile.
const _visibleWhenCapped = 7;

/// How far back an expense can be backdated.
const _backdateYears = 2;

/// [firstDate, lastDate] bounds for the backdate picker: up to
/// [_backdateYears] years before [now], never a future date. An expense that
/// is already older (or was given a later date) stretches them to its own
/// [selected] day, since the picker can't open outside its bounds.
(DateTime, DateTime) backdatePickerBounds(DateTime now, {DateTime? selected}) {
  final day = selected == null ? null : DateUtils.dateOnly(selected);
  final first = DateTime(now.year - _backdateYears, now.month, now.day);
  final last = DateTime(now.year, now.month, now.day);
  return (
    day != null && day.isBefore(first) ? day : first,
    day != null && day.isAfter(last) ? day : last,
  );
}

/// The active trip whose date range covers [date] (inclusive, date-only), or
/// null. Pure matching rule behind Quick Add's auto-tagging — pulled out as a
/// free function, same as [backdatePickerBounds] and [visibleCategoryTiles],
/// so it's unit-testable without a widget harness.
TagRow? tripForDate(List<TagRow> tags, DateTime date) =>
    tags.where((t) => TagRepository.covers(t, date)).firstOrNull;

/// First [visibleCount] categories, with [selectedId] swapped into the last
/// slot if it would otherwise be cut off.
List<CategoryRow> visibleCategoryTiles(
  List<CategoryRow> categories,
  int? selectedId, {
  int visibleCount = _visibleWhenCapped,
}) {
  final visible = categories.take(visibleCount).toList();
  if (selectedId != null && !visible.any((c) => c.id == selectedId)) {
    final selected = categories
        .where((c) => c.id == selectedId)
        .cast<CategoryRow?>()
        .firstOrNull;
    if (selected != null) visible[visible.length - 1] = selected;
  }
  return visible;
}

class _QuickAddScreenState extends ConsumerState<QuickAddScreen> {
  late String _amount;

  /// What [_amount] was when the screen opened. Only used to tell a retyped
  /// amount from an untouched one — see [_resolveAmounts].
  late String _initialAmount;
  int? _categoryId;
  int? _tagId;
  int? _accountId;
  late DateTime _selectedDate;
  bool _defaulted = false;

  /// Latest categories from the last build — read (not watched) in [_save]
  /// for the post-save confirmation's category name, since a fresh
  /// `ref.read` of the stream provider there could race a just-committed
  /// write (docs/architecture.md §8.1).
  List<CategoryRow> _categories = const [];

  /// True once the trip has been decided by the user rather than by
  /// auto-tagging — set on any explicit tag-picker action, including picking
  /// "No event". [_applyAutoTag] never overrides it, so a manual removal
  /// stays removed even if the date still falls inside a trip's range.
  late bool _tagManuallySet = widget.editing?.tagId != null;
  final _noteController = TextEditingController();
  final _noteFocusNode = FocusNode();

  /// The note text when the screen opened — compared against the live
  /// controller text in [_isDirty], since note changes don't route through
  /// setState the way the other fields do.
  late String _initialNote;

  /// Set by any explicit user edit (keypad, category/date/trip pick). Auto
  /// defaults ([_applyDefaultCategory], [_applyAutoTag]) never set this, so
  /// closing an untouched form never prompts.
  bool _touched = false;

  /// Repeat schedule, null = does not repeat. Only ever inherited from an
  /// edit: a copy ("add again") must not silently become a second template
  /// for the same series.
  late Recurrence? _recurrence =
      widget.editing?.recurrence ?? _startingRecurrence;

  Recurrence? get _startingRecurrence =>
      widget.editing == null ? widget.initialRecurrence : null;
  late DateTime? _recurrenceEndDate = widget.editing?.recurrenceEndDate;

  /// Receipt photo. Unlike every other prefilled field, this one isn't on
  /// [ExpenseRow] — receipts live in a separate table (see the doc comment on
  /// `ExpenseReceipts`) specifically so loading them isn't part of every
  /// expense read, which means it has to be fetched asynchronously here
  /// rather than seeded synchronously in [initState] like the rest.
  Uint8List? _receiptBytes;
  bool _receiptLoading = false;

  /// Set once saving starts, so a second tap can't log the expense twice.
  bool _saving = false;

  /// Saved: the button shows its tick for a beat before the screen closes.
  bool _done = false;

  /// The save button has left for Home.
  bool _flown = false;
  final _saveKey = GlobalKey();

  bool get _isEdit => widget.editing != null;

  bool get _isDirty => _touched || _noteController.text.trim() != _initialNote;

  @override
  void initState() {
    super.initState();
    _noteFocusNode.addListener(() => setState(() {}));
    // Rebuilds the note suggestions as the user types, so they filter live
    // rather than only once on focus.
    _noteController.addListener(() => setState(() {}));
    final prefill = quickAddPrefill(
      editing: widget.editing,
      duplicateOf: widget.duplicateOf,
      now: DateTime.now(),
    );
    final e = prefill.source;
    // Prefill from the expense being edited; strip trailing ".00".
    _amount = e == null
        ? seedAmount(widget.initialAmount)
        : (e.amount.minor % 100 == 0
              ? (e.amount.minor ~/ 100).toString()
              : e.amount.major.toStringAsFixed(2));
    // The freeze rule (see _resolveAmounts) needs to know whether the user
    // actually retyped the amount, so remember what it started as.
    _initialAmount = _amount;
    _categoryId = e?.categoryId ?? widget.initialCategoryId;
    _tagId = e?.tagId;
    _accountId = e == null ? widget.initialAccountId : e.accountId;
    _selectedDate = prefill.date;
    _noteController.text = e?.note ?? widget.initialNote ?? '';
    _initialNote = _noteController.text;
    if (e != null) {
      _loadReceipt(e.id);
    } else {
      // A fresh add only — editing/duplicating already inherited the
      // source's account above, and must never have it silently swapped for
      // whatever happens to be the default right now.
      _loadDefaultAccount();
    }
  }

  Future<void> _loadReceipt(int expenseId) async {
    setState(() => _receiptLoading = true);
    final bytes = await ref
        .read(receiptRepositoryProvider)
        .forExpense(expenseId);
    if (!mounted) return;
    setState(() {
      _receiptBytes = bytes;
      _receiptLoading = false;
    });
  }

  Future<void> _loadDefaultAccount() async {
    final account = await ref.read(accountRepositoryProvider).defaultAccount();
    if (!mounted || _accountId != null) return;
    setState(() => _accountId = account?.id);
  }

  @override
  void dispose() {
    _noteController.dispose();
    _noteFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(activeCategoriesProvider);

    return UiBackGuard(
      canPop: !_isDirty || _done,
      onBack: () => _closeOrConfirm(context),
      child: categoriesAsync.when(
        loading: () => const Scaffold(body: UiLoading()),
        error: (e, _) => UiStatePage(
          title: 'New expense',
          child: UiError(
            message: 'Couldn\'t load categories.',
            onRetry: () => ref.invalidate(activeCategoriesProvider),
          ),
        ),
        data: (categories) {
          _categories = categories;
          _applyDefaultCategory(categories);
          _applyAutoTag(
            ref.watch(activeTagsProvider).value ?? const <TagRow>[],
          );
          return UiLightStatusBar(
            child: Scaffold(
              backgroundColor: context.ui.bg,
              body: Chain(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => FocusScope.of(context).unfocus(),
                  child: Stack(
                    children: [
                      // Runs a little way under the sheet's rounded corners.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: 300 + MediaQuery.paddingOf(context).top,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(gradient: UiGradients.hero),
                        ),
                      ),
                      SafeArea(
                        bottom: false,
                        child: Column(
                          children: [
                            _header(context),
                            Expanded(child: _sheet(context, categories)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context) {
    final short = MediaQuery.sizeOf(context).height < 740;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: uiGutter),
      child: Column(
        children: [
          UiTopBar(
            title: _isEdit ? 'Edit expense' : 'New expense',
            close: true,
            onColor: true,
            onBack: () => _closeOrConfirm(context),
          ),
          Transform.translate(
            offset: const Offset(0, -6),
            child: UiAmount(
              _amount,
              symbol: _amountSymbol,
              size: short ? 46 : 62,
              lineHeight: short ? 54 : 76,
              color: Colors.white,
            ),
          ),
          _conversionLine(),
          Transform.translate(
            offset: const Offset(0, -5),
            child: _noteField(context),
          ),
          SizedBox(height: short ? 8 : 25),
        ],
      ),
    );
  }

  /// Everything below the amount. Sized to its own height: on a short phone
  /// the keys get a little smaller first, then the categories fold to one row,
  /// so the keypad and Save never leave the screen.
  Widget _sheet(BuildContext context, List<CategoryRow> categories) {
    final ui = context.ui;
    final safe = MediaQuery.paddingOf(context).bottom;
    final typingNote = _noteFocusNode.hasFocus;
    return Container(
      decoration: BoxDecoration(
        color: ui.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
      ),
      padding: EdgeInsets.fromLTRB(16, 16, 16, math.max(20, safe + 6)),
      child: LayoutBuilder(
        builder: (context, box) {
          const chips = 40.0, save = 56.0, minGap = 8.0;
          double card(int rows) => 20 + rows * 78.0 + (rows - 1) * 4;
          var rows = categories.length <= 4 ? 1 : 2;
          final free = box.maxHeight - chips - save - minGap * 3;
          if (rows == 2 && free - card(2) < 4 * 45 + 28) {
            rows = 1;
          }
          final key = ((free - card(rows) - 28) / 4).clamp(38.0, 54.0);

          return Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: inLine([
              _detailRow(context, box.maxWidth),
              // The keyboard leaves no room for the categories and Save both,
              // so while a note is typed past notes take their place.
              if (typingNote)
                Expanded(child: _noteSuggestions(context))
              else ...[
                _categoryGrid(categories, rows),
                Padding(
                  // Room for the keys' lower edge.
                  padding: const EdgeInsets.only(bottom: 4),
                  child: UiKeypad(
                    raised: true,
                    keyHeight: key,
                    onKey: (k) => setState(() {
                      _amount = applyAmountKey(_amount, k);
                      _touched = true;
                    }),
                  ),
                ),
              ],
              Opacity(
                key: _saveKey,
                opacity: _flown ? 0 : 1,
                child: UiCta(
                  label: _isEdit ? 'Save changes' : 'Save expense',
                  done: _done,
                  onTap: _saving ? null : _save,
                ),
              ),
            ]),
          );
        },
      ),
    );
  }

  Future<void> _closeOrConfirm(BuildContext context) async {
    // Already saving: nothing to discard, and it closes itself in a moment.
    if (_saving) return;
    if (!_isDirty) {
      Navigator.of(context).pop();
      return;
    }
    final confirmed = await confirmUi(
      context,
      icon: Icons.edit_off_rounded,
      color: const Color(0xFFB45309),
      title: 'Discard this expense?',
      message:
          'The amount, category and anything else you entered will be '
          'lost.',
      keep: 'Keep editing',
      action: 'Discard',
      tick: false,
    );
    if (confirmed && context.mounted) Navigator.of(context).pop();
  }

  void _applyDefaultCategory(List<CategoryRow> categories) {
    if (_defaulted || _categoryId != null || categories.isEmpty) return;
    final lastUsed = ref.watch(lastUsedCategoryIdProvider);
    final exists = categories.any((c) => c.id == lastUsed);
    _categoryId = exists ? lastUsed : categories.first.id;
    _defaulted = true;
  }

  /// Re-evaluated on every build (unlike [_applyDefaultCategory]'s one-shot
  /// [_defaulted] flag) because [_selectedDate] can change repeatedly via
  /// [_pickDate], and each change must re-check for a trip covering the new
  /// date. Never runs once [_tagManuallySet] is true.
  void _applyAutoTag(List<TagRow> tags) {
    if (_tagManuallySet) return;
    _tagId = tripForDate(tags, _selectedDate)?.id;
  }

  /// Symbol on the big amount: the trip's currency when it's abroad, else ₹.
  String get _amountSymbol {
    final tag = _selectedTag;
    if (tag == null || !tag.isTravel) return '₹';
    return NumberFormat.simpleCurrency(name: tag.fxCurrency!).currencySymbol;
  }

  /// "≈ ₹1,179, at 1 THB = 2.62 INR" under the foreign amount; tap to correct
  /// the rate. Only rendered on a trip abroad — a domestic entry looks exactly
  /// as it always has.
  Widget _conversionLine() {
    final tag = _selectedTag;
    if (tag == null || !tag.isTravel) return const SizedBox.shrink();
    final home = Money.fromMinor(
      convertToHomeMinor(Money.parse(_amount).minor, tag.fxRateMicros!),
    );
    final rate = rateToString(tag.fxRateMicros!);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Squash(
        onTap: () => _editRate(tag),
        label:
            'About ${home.show()}. Exchange rate, 1 ${tag.fxCurrency} equals '
            '$rate rupees. Tap to change.',
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  '≈ ${home.show()}, at 1 ${tag.fxCurrency} = '
                  '$rate $homeCurrencyCode',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(
                    14,
                    20,
                    weight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.edit_rounded, size: 15, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  /// Correcting the rate mid-trip — the ATM gave worse than the fetched rate.
  /// Saves to the tag, so it applies to this entry and every later one, and
  /// never to what is already saved.
  Future<void> _editRate(TagRow tag) async {
    final controller = TextEditingController(
      text: rateToString(tag.fxRateMicros!),
    );
    final micros = await showUiDialog<int>(
      context,
      builder: (dialog) => UiDialogCard(
        icon: Icons.currency_exchange_rounded,
        title: '1 ${tag.fxCurrency} equals',
        message: 'Used for new entries, not ones already saved.',
        actions: [
          UiDialogButton(
            label: 'Cancel',
            onTap: () => Navigator.of(dialog).pop(),
          ),
          UiDialogButton(
            label: 'Update',
            color: UiPalette.primaryDeep,
            onTap: () =>
                Navigator.of(dialog).pop(parseRateMicros(controller.text)),
          ),
        ],
        child: UiField(
          controller: controller,
          autofocus: true,
          suffix: homeCurrencyCode,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
      ),
    );
    controller.dispose();
    if (micros == null) return;
    // No setState: _selectedTag watches activeTagsProvider, so the Drift
    // stream rebuilds the conversion line on its own.
    await ref.read(tagRepositoryProvider).setFxRate(tag.id, micros);
  }

  /// Date, account, repeat, trip and receipt on one line. A long account or
  /// trip name gives way before any of them leaves the screen.
  Widget _detailRow(BuildContext context, double width) {
    final accounts = ref.watch(activeAccountsProvider).value ?? const [];
    final account = accounts
        .where((a) => a.id == _accountId)
        .cast<AccountRow?>()
        .firstOrNull;
    final tags = ref.watch(activeTagsProvider).value ?? const <TagRow>[];
    final trip = tags.where((t) => t.id == _tagId).cast<TagRow?>().firstOrNull;
    final isToday = DateUtils.isSameDay(_selectedDate, DateTime.now());
    // Two years back, the day alone could be any of three.
    final date = _selectedDate.year == DateTime.now().year
        ? relativeDayLabel(_selectedDate)
        : DateFormat.yMMMd().format(_selectedDate);
    final repeat = _recurrence == null
        ? 'Repeat, off'
        : 'Repeats ${recurrenceLabel(_recurrence!)}${_recurrenceEndDate == null ? '' : ', until ${relativeDayLabel(_recurrenceEndDate!)}'}';

    final chips = [
      (
        Icons.calendar_month_rounded,
        date,
        'Expense date, $date',
        isToday ? null : UiPalette.primaryDeep,
        _pickDate,
      ),
      (
        Icons.account_balance_wallet_rounded,
        account?.name ?? 'Account',
        account == null ? 'Add account' : 'Account, ${account.name}',
        null,
        () => _openAccountPicker(accounts),
      ),
      (
        Icons.repeat_rounded,
        _recurrence == null ? 'Repeat' : recurrenceLabel(_recurrence!),
        repeat,
        _recurrence == null ? null : UiPalette.primaryDeep,
        _openRepeatSheet,
      ),
      (
        trip == null ? Icons.local_activity_rounded : tripIcon(trip),
        trip?.name ?? 'Event',
        trip == null ? 'Add to an event' : 'Event, ${trip.name}',
        trip == null ? null : Color(trip.colorValue),
        () => _openTagPicker(tags),
      ),
    ];
    const gap = 6.0, square = 42.0, bleed = 6.0;
    final room = width + bleed * 2 - square - gap * chips.length;
    final wanted = [
      for (final c in chips)
        UiChip.measure(context, c.$2, icon: true, hPadding: 10, gap: 5),
    ];
    // A long account name needs the space more than the words "Repeat" and
    // "Event" do while neither is set, so those shrink to their icons first.
    for (final (i, unset) in [(2, _recurrence == null), (3, trip == null)]) {
      if (wanted.fold(0.0, (a, b) => a + b) > room && unset) wanted[i] = square;
    }
    final widths = shareWidth(wanted, room);

    return SizedBox(
      height: 40,
      child: OverflowBox(
        maxWidth: width + bleed * 2,
        child: Row(
          children: [
            for (var i = 0; i < chips.length; i++) ...[
              SizedBox(
                width: widths[i],
                child: UiChip(
                  icon: chips[i].$1,
                  label: wanted[i] == square ? '' : chips[i].$2,
                  semanticLabel: chips[i].$3,
                  accent: chips[i].$4,
                  hPadding: wanted[i] == square ? 0 : 9.5,
                  gap: wanted[i] == square ? 0 : 5,
                  onTap: chips[i].$5,
                ),
              ),
              const SizedBox(width: gap),
            ],
            _receiptButton(context),
          ],
        ),
      ),
    );
  }

  /// Receipt photo: a camera, tinted once something is attached — a spinner
  /// briefly in between while an edit/copy's existing photo loads from its own
  /// table (see [_receiptBytes]'s doc comment).
  Widget _receiptButton(BuildContext context) {
    final ui = context.ui;
    final has = _receiptBytes != null;
    return Squash(
      onTap: _receiptLoading
          ? null
          : has
          ? _showReceiptPreview
          : _pickReceiptPhoto,
      label: has
          ? 'Receipt photo attached, tap to view or remove'
          : 'Add a receipt photo',
      sx: 0.93,
      sy: 0.86,
      child: Container(
        width: 42,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: has
              ? Color.alphaBlend(tint(UiPalette.primaryDeep), ui.card)
              : ui.card,
          borderRadius: BorderRadius.circular(20),
          boxShadow: ui.cardShadow,
          border: ui.cardBorder,
        ),
        child: _receiptLoading
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                has ? Icons.receipt_long_rounded : Icons.photo_camera_rounded,
                size: 19,
                color: has ? ui.primaryText : ui.text,
              ),
      ),
    );
  }

  Future<void> _openAccountPicker(List<AccountRow> accounts) async {
    final chosen = await showAccountPickerSheet(
      context,
      accounts: accounts,
      selected: _accountId,
      allowNew: true,
    );
    if (chosen == null || !mounted) return;
    if (chosen == newAccountChoice) {
      final created = await showAccountEditSheet(context);
      if (created == null || !mounted) return;
      setState(() {
        _accountId = created.id;
        _touched = true;
      });
      return;
    }
    setState(() {
      _accountId = chosen == noAccountChoice ? null : chosen;
      _touched = true;
    });
  }

  Future<void> _openRepeatSheet() => showRepeatPickerSheet(
    context,
    recurrence: _recurrence,
    endDate: _recurrenceEndDate,
    anchorDate: _selectedDate,
    onRecurrenceChanged: (r) => setState(() {
      _recurrence = r;
      _touched = true;
    }),
    onEndDateChanged: (d) => setState(() {
      _recurrenceEndDate = d;
      _touched = true;
    }),
  );

  Future<void> _pickReceiptPhoto() async {
    final source = await showPhotoSourceSheet(context, title: 'Receipt photo');
    if (source == null || !mounted) return;

    final picked = await ImagePicker().pickImage(
      source: source,
      // Well above the avatar's 800x800 — a receipt has to stay legible when
      // zoomed in on a phone screen — but still bounded, so a photo taken
      // straight off a modern camera doesn't land in the backup JSON at full
      // resolution.
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (picked == null || !mounted) return;

    final bytes = await File(picked.path).readAsBytes();
    if (!mounted) return;
    setState(() {
      _receiptBytes = bytes;
      _touched = true;
    });
  }

  Future<void> _showReceiptPreview() async {
    final action = await showUiSheet<_ReceiptAction>(
      context,
      title: 'Receipt',
      builder: (sheetContext) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.memory(
                _receiptBytes!,
                fit: BoxFit.contain,
                height: 300,
                semanticLabel: 'Receipt photo',
              ),
            ),
            const SizedBox(height: 14),
            UiOption(
              icon: Icons.photo_camera_rounded,
              title: 'Replace',
              onTap: () =>
                  Navigator.of(sheetContext).pop(_ReceiptAction.replace),
            ),
            UiOption(
              icon: Icons.delete_rounded,
              title: 'Remove',
              danger: true,
              onTap: () =>
                  Navigator.of(sheetContext).pop(_ReceiptAction.remove),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case _ReceiptAction.replace:
        await _pickReceiptPhoto();
      case _ReceiptAction.remove:
        setState(() {
          _receiptBytes = null;
          _touched = true;
        });
      case null:
        break;
    }
  }

  Future<void> _openTagPicker(List<TagRow> tags) async {
    final chosen = await showUiSheet<int?>(
      context,
      title: 'Event',
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        children: [
          UiOption(
            icon: Icons.add_rounded,
            title: 'New event',
            onTap: () => Navigator.of(sheetContext).pop<int?>(_newTripChoice),
          ),
          UiOption(
            icon: Icons.block_rounded,
            color: const Color(0xFF64748B),
            title: 'No event',
            selected: _tagId == null,
            onTap: () => Navigator.of(sheetContext).pop<int?>(_noTripChoice),
          ),
          for (final t in tags)
            UiOption(
              icon: tripIcon(t),
              color: Color(t.colorValue),
              title: t.name,
              selected: t.id == _tagId,
              onTap: () => Navigator.of(sheetContext).pop<int?>(t.id),
            ),
        ],
      ),
    );
    // Dismissing without a choice (backdrop tap / back) also yields null,
    // same as picking "No event" — distinguish via a sentinel so dismissal
    // never wipes an existing selection.
    if (chosen == null || !mounted) return;
    if (chosen == _newTripChoice) {
      final newId = await showTagEditSheet(context);
      if (newId == null || !mounted) return;
      setState(() {
        _tagId = newId;
        _tagManuallySet = true;
        _touched = true;
      });
      return;
    }
    setState(() {
      _tagId = chosen == _noTripChoice ? null : chosen;
      _tagManuallySet = true;
      _touched = true;
    });
  }

  static const _noTripChoice = -1;
  static const _newTripChoice = -2;

  /// The note, written straight into the pill under the amount.
  Widget _noteField(BuildContext context) {
    final style = inter(14, 20, weight: FontWeight.w500, color: Colors.white);
    final empty = _noteController.text.isEmpty;
    return GestureDetector(
      onTap: _noteFocusNode.requestFocus,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: _noteFocusNode.hasFocus
              ? const Color(0x40FFFFFF)
              : const Color(0x29FFFFFF),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.notes_rounded, size: 18, color: Colors.white),
            const SizedBox(width: 7),
            Flexible(
              child: IntrinsicWidth(
                child: TextField(
                  controller: _noteController,
                  focusNode: _noteFocusNode,
                  textInputAction: TextInputAction.done,
                  onEditingComplete: () => _noteFocusNode.unfocus(),
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 140,
                  style: style,
                  cursorColor: Colors.white,
                  decoration:
                      uiInput(
                        context,
                        hint: empty ? 'Add a note' : null,
                        hintStyle: style,
                      ).copyWith(
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Frequency-ranked note autocomplete (Phase 7) — fills the space the
  /// keypad vacates while the note is being typed.
  Widget _noteSuggestions(BuildContext context) {
    final ranked = ref.watch(topNotesProvider).value ?? const <String>[];
    final matches = matchingNotes(ranked, _noteController.text);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Align(
        alignment: Alignment.topLeft,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final note in matches)
              UiChip(
                label: note,
                onTap: () {
                  _noteController.text = note;
                  _noteController.selection = TextSelection.collapsed(
                    offset: note.length,
                  );
                  _touched = true;
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final (firstDate, lastDate) = backdatePickerBounds(
      DateTime.now(),
      selected: _selectedDate,
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _touched = true;
      });
    }
  }

  /// Categories in [rows] rows of four. More than fit fold into a "More" tile
  /// that opens them all.
  Widget _categoryGrid(List<CategoryRow> categories, int rows) {
    final ui = context.ui;
    final cap = rows * 4;
    final folds = categories.length > cap;
    final visible = folds
        ? visibleCategoryTiles(
            categories,
            _categoryId,
            visibleCount: math.min(cap - 1, _visibleWhenCapped),
          )
        : categories;
    final tiles = <Widget>[
      for (final c in visible)
        CategoryPick(
          name: c.name,
          emoji: c.icon,
          color: c.color,
          selected: c.id == _categoryId,
          onTap: () => _pickCategory(c.id),
        ),
      if (folds)
        Builder(
          builder: (anchor) => CategoryPick(
            name: 'More',
            icon: Icons.more_horiz_rounded,
            color: const Color(0xFF6B6B7B),
            selected: false,
            label: 'More categories',
            onTap: () => _openCategoryPopup(anchor, categories),
          ),
        ),
    ];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ui.card,
        borderRadius: BorderRadius.circular(26),
        boxShadow: ui.cardShadow,
        border: ui.cardBorder,
      ),
      child: _tileRows(tiles, 4),
    );
  }

  void _pickCategory(int id) => setState(() {
    _categoryId = id;
    _touched = true;
  });

  Future<void> _openCategoryPopup(
    BuildContext anchor,
    List<CategoryRow> categories,
  ) async {
    final chosen = await showUiPopup<int>(
      context,
      anchor: anchor,
      title: 'All categories',
      bottom: 200,
      height: 430,
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 26),
      builder: (popup) => _tileRows([
        for (final c in categories)
          CategoryPick(
            name: c.name,
            emoji: c.icon,
            color: c.color,
            selected: c.id == _categoryId,
            onTap: () => Navigator.of(popup).pop(c.id),
          ),
      ], 2),
    );
    if (chosen != null && mounted) _pickCategory(chosen);
  }

  static Widget _tileRows(List<Widget> tiles, double gap) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var r = 0; r < tiles.length; r += 4) ...[
        if (r > 0) const SizedBox(height: 4),
        Row(
          children: [
            for (var i = r; i < r + 4; i++) ...[
              if (i > r) SizedBox(width: gap),
              Expanded(child: i < tiles.length ? tiles[i] : const SizedBox()),
            ],
          ],
        ),
      ],
    ],
  );

  /// The trip currently selected, or null. Watched, not read, so an edited
  /// rate re-renders the conversion line — and so this never serves a value
  /// that lags a write (see test/reactive_read_staleness_test.dart).
  /// The write path in [_save] does NOT use this; it re-reads the tag.
  TagRow? get _selectedTag {
    if (_tagId == null) return null;
    final tags = ref.watch(activeTagsProvider).value ?? const <TagRow>[];
    return tags.where((t) => t.id == _tagId).cast<TagRow?>().firstOrNull;
  }

  /// Resolves what actually gets stored: the home-currency amount, plus the
  /// foreign receipt when the selected trip is abroad. [typed] is what the
  /// user keyed in — in the trip's currency when it has one. [tag] must be a
  /// freshly-read row, not a cached one, so a rate edited moments ago is the
  /// one that gets applied.
  ///
  /// **The freeze rule lives here.** Reopening an already-converted expense
  /// and saving it without retyping the amount keeps its ORIGINAL home
  /// amount, even if the trip's rate has since moved. Only a retyped amount
  /// (or a changed trip) re-converts at the current rate. Rewriting the
  /// former would silently move totals for a month the user already
  /// reconciled.
  ({Money home, String? fxCurrency, Money? fxAmount}) _resolveAmounts(
    Money typed,
    TagRow? tag,
  ) {
    if (tag == null || !tag.isTravel) {
      return (home: typed, fxCurrency: null, fxAmount: null);
    }
    final editing = widget.editing;
    final untouched =
        editing != null &&
        editing.isForeign &&
        editing.tagId == tag.id &&
        _amount == _initialAmount;
    if (untouched) {
      return (
        home: editing.amount,
        fxCurrency: editing.fxCurrency,
        fxAmount: editing.fxAmount,
      );
    }
    return (
      home: Money.fromMinor(convertToHomeMinor(typed.minor, tag.fxRateMicros!)),
      fxCurrency: tag.fxCurrency,
      fxAmount: typed,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    final typed = Money.parse(_amount);
    if (typed.minor <= 0 || _categoryId == null) {
      final missing = typed.minor <= 0 && _categoryId == null
          ? 'Enter an amount and pick a category'
          : typed.minor <= 0
          ? 'Enter an amount'
          : 'Pick a category';
      showUiToast(context, missing);
      return;
    }
    setState(() => _saving = true);
    try {
      await _write(typed);
    } finally {
      // Only still here if something above threw: leave the form usable.
      if (mounted && !_done) setState(() => _saving = false);
    }
  }

  Future<void> _write(Money typed) async {
    // Fresh read, not the cached tag list: _editRate may have just written a
    // new rate, and converting at a stale one would store the wrong amount.
    final tag = _tagId == null
        ? null
        : await ref.read(tagRepositoryProvider).byId(_tagId!);
    if (!mounted) return;
    // Everything below this line deals in `amount`, which is ALWAYS home
    // currency — budgets, alerts and every total downstream depend on that.
    final resolved = _resolveAmounts(typed, tag);
    final amount = resolved.home;
    final categoryId = _categoryId!;
    final oldAmount = widget.editing?.amount ?? Money.zero;
    final note = _noteController.text.trim();
    final repo = ref.read(expenseRepositoryProvider);
    // Preserve an in-flight schedule: re-deriving the due date on every save
    // would rewind a series the user has already been confirming. Only a
    // changed frequency or end date — or a template that never had a date, as
    // the v10 migration leaves pre-existing recurring rows — earns a new one.
    final previous = widget.editing;
    final scheduleChanged =
        _recurrence != previous?.recurrence ||
        _recurrenceEndDate != previous?.recurrenceEndDate ||
        previous?.nextDueDate == null;
    final nextDue = _recurrence == null
        ? null
        : scheduleChanged
        ? firstDueDate(_selectedDate, _recurrence, endDate: _recurrenceEndDate)
        : previous!.nextDueDate;
    final int expenseId;
    if (_isEdit) {
      final editing = widget.editing!;
      expenseId = editing.id;
      if (editing.templateOnly || editing.isRecurring) {
        // Already its own template row, or a legacy pre-split shared-row
        // template (kept as-is — forward-only fix, see
        // `ExpenseRepository.addWithRecurrence`'s doc comment) — safe to
        // edit every field on this same row.
        await repo.update(
          expenseId,
          amount: amount,
          categoryId: categoryId,
          date: _selectedDate,
          note: Value(note.isEmpty ? null : note),
          isRecurring: _recurrence != null && nextDue != null,
          recurrence: Value(_recurrence),
          nextDueDate: Value(nextDue),
          recurrenceEndDate: Value(_recurrenceEndDate),
          tagId: Value(_tagId),
          accountId: Value(_accountId),
          // Always passed, never absent: moving an expense off a trip has to
          // clear the foreign receipt, not leave a stale one behind.
          fxCurrency: Value(resolved.fxCurrency),
          fxAmount: Value(resolved.fxAmount),
        );
      } else {
        // A genuinely plain expense — turning "Repeat" on here must not
        // turn this historical transaction into the shared template row.
        await repo.updateWithRecurrence(
          id: expenseId,
          amount: amount,
          categoryId: categoryId,
          date: _selectedDate,
          note: note.isEmpty ? null : note,
          tagId: _tagId,
          accountId: _accountId,
          fxCurrency: resolved.fxCurrency,
          fxAmount: resolved.fxAmount,
          recurrence: _recurrence,
          nextDueDate: nextDue,
          recurrenceEndDate: _recurrenceEndDate,
        );
      }
    } else {
      expenseId = await repo.addWithRecurrence(
        amount: amount,
        categoryId: categoryId,
        date: _selectedDate,
        note: note.isEmpty ? null : note,
        tagId: _tagId,
        accountId: _accountId,
        fxCurrency: resolved.fxCurrency,
        fxAmount: resolved.fxAmount,
        // A schedule with no future occurrence left (end date already passed)
        // is not a template — it is a plain expense.
        recurrence: _recurrence,
        nextDueDate: nextDue,
        recurrenceEndDate: _recurrenceEndDate,
        // Another go at an EMI pays the loan again too.
        toAccountId: widget.duplicateOf?.toAccountId,
      );
    }
    // set(id, null) when nothing was ever attached is a harmless no-op
    // delete, so this runs unconditionally rather than tracking a second
    // dirty flag just for the photo.
    await ref.read(receiptRepositoryProvider).set(expenseId, _receiptBytes);
    // Fire budget-threshold alerts for the affected category + overall (FR-25).
    // Only the delta counts toward the "before → after" crossing so an edit
    // that keeps the same category alerts on its net change.
    final sameCategory = _isEdit && widget.editing!.categoryId == categoryId;
    final delta = sameCategory ? amount - oldAmount : amount;
    await _checkBudgetAlerts(categoryId, delta);
    if (!mounted) return;
    setState(() => _done = true);
    // Only a fresh add gets a confirmation — an edit is a correction, not a
    // habit-loop moment worth celebrating.
    if (_isEdit) return closeAfterTick<AddedExpense>(context);
    final category = _categories.where((c) => c.id == categoryId).firstOrNull;
    final message =
        '${amount.show()} logged'
        '${category == null ? '' : ' to ${category.name}'}';
    final route = ModalRoute.of(context);
    if (route is! AddRoute || !route.canLand(_selectedDate)) {
      return closeAfterTick(context, AddedExpense(message, category: category));
    }
    await Future<void>.delayed(UiCta.doneHold);
    if (!mounted || !route.isCurrent) return;
    final button = _saveKey.currentContext!.findRenderObject()! as RenderBox;
    final from = button.localToGlobal(Offset.zero) & button.size;
    setState(() => _flown = true);
    route.land(
      Navigator.of(context),
      AddedExpense(message, category: category, button: from),
    );
  }

  /// After a write, compare category + overall month totals against their
  /// budgets and notify on each newly crossed 80% / 100% line.
  Future<void> _checkBudgetAlerts(int categoryId, Money delta) async {
    if (delta.minor <= 0) return; // only rising spend can cross a threshold
    final expenses = ref.read(expenseRepositoryProvider);
    final (start, end) = monthBounds(_selectedDate);
    final byCategory = await expenses.totalsByCategory(start, end);
    final notifier = ref.read(notificationServiceProvider);

    // Fresh one-shot reads, not the cached perCategoryBudgetsForMonthProvider/
    // categoriesByIdProvider/overallBudgetForMonthProvider — those are
    // Providers built from a Drift stream's cached `.value`, which lags the
    // write just above by at least one microtask (docs/architecture.md §8.1).
    final budgetRows = await ref
        .read(budgetRepositoryProvider)
        .watchAllForMonth(_selectedDate)
        .first;
    final perCategoryBudgets = {
      for (final r in budgetRows)
        if (r.categoryId != null) r.categoryId!: Money.fromMinor(r.amountMinor),
    };
    final categoriesById = {
      for (final c
          in await ref.read(categoryRepositoryProvider).watchAll().first)
        c.id: c,
    };
    final ignored = ignoredCategoryIds(categoriesById);

    // Per-category budget.
    final catBudget = perCategoryBudgets[categoryId];
    if (catBudget != null) {
      final after = byCategory[categoryId] ?? Money.zero;
      final name = categoriesById[categoryId]?.name ?? 'Category';
      for (final pct in crossedThresholds(after - delta, after, catBudget)) {
        await notifier.showBudgetAlert(name, pct);
      }
    }

    // Overall budget — ignored-for-budget categories don't count toward it,
    // and their own budget allocation is netted out of the target too.
    final rawOverall = await ref
        .read(budgetRepositoryProvider)
        .watchOverallBudget(_selectedDate)
        .first;
    final overall = effectiveOverallBudget(
      rawOverall,
      perCategoryBudgets,
      ignored,
    );
    if (overall != null) {
      final after = byCategory.entries
          .where((e) => !ignored.contains(e.key))
          .fold(Money.zero, (a, e) => a + e.value);
      // If this write's own category is ignored, it never entered `after`,
      // so the overall total didn't move — no threshold crossing to check.
      final effectiveDelta = ignored.contains(categoryId) ? Money.zero : delta;
      for (final pct in crossedThresholds(
        after - effectiveDelta,
        after,
        overall,
      )) {
        await notifier.showBudgetAlert('Overall', pct);
      }
    }
  }
}

/// Splits [available] between chips that want [wanted] widths: everyone gets
/// what they asked for plus an even share of any spare, and if it's tight the
/// widest give way first.
List<double> shareWidth(List<double> wanted, double available) {
  final total = wanted.fold(0.0, (a, b) => a + b);
  if (total <= available) {
    final extra = (available - total) / wanted.length;
    return [for (final w in wanted) w + extra];
  }
  // Find the ceiling at which the capped widths add up to what's available.
  var low = 0.0, high = wanted.reduce(math.max);
  for (var i = 0; i < 30; i++) {
    final cap = (low + high) / 2;
    final sum = wanted.fold(0.0, (a, w) => a + math.min(w, cap));
    sum > available ? high = cap : low = cap;
  }
  return [for (final w in wanted) math.min(w, low)];
}

/// One category in the grid: its icon in a box that rounds into a filled
/// circle when chosen, with the name in bold — so the choice never rests on
/// colour alone.
class CategoryPick extends StatelessWidget {
  const CategoryPick({
    super.key,
    required this.name,
    required this.color,
    required this.selected,
    required this.onTap,
    this.emoji,
    this.icon,
    this.label,
  });

  final String name;
  final String? emoji;
  final IconData? icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final calm = context.calm;
    final ink = selected ? onSolid(color) : ui.icon(color);
    return Squash(
      onTap: onTap,
      selected: selected,
      label: label ?? name,
      sx: 0.9,
      sy: 0.84,
      child: SizedBox(
        height: 78,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.08 : 1,
              duration: calm
                  ? Duration.zero
                  : const Duration(milliseconds: 600),
              curve: SpringCurve.bounce,
              child: AnimatedContainer(
                duration: calm
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? color : tint(color),
                  borderRadius: BorderRadius.circular(selected ? 22 : 15),
                ),
                child: icon != null
                    ? Icon(icon, size: 23, color: ink)
                    : CategoryIcon(emoji!, size: 23, color: ink),
              ),
            ),
            const SizedBox(height: 5),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(
                  12,
                  16,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: ui.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Camera or photo library. Shared by receipts and the profile photo.
Future<ImageSource?> showPhotoSourceSheet(
  BuildContext context, {
  required String title,
}) => showUiSheet<ImageSource>(
  context,
  title: title,
  builder: (sheetContext) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      UiOption(
        icon: Icons.photo_camera_rounded,
        title: 'Camera',
        onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
      ),
      UiOption(
        icon: Icons.photo_library_rounded,
        title: 'Photo library',
        color: UiPalette.pink,
        onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
      ),
    ],
  ),
);

void showAdded(BuildContext context, AddedExpense added) =>
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(added.message)));

/// Push Quick Add and show its post-save confirmation (if any) once back on
/// this screen — the confirmation SnackBar has to live here, not inside
/// QuickAddScreen itself, since that screen is already gone by the time it
/// would show.
Future<void> openQuickAddScreen(
  BuildContext context, {
  ExpenseRow? editing,
  ExpenseRow? duplicateOf,
  int? initialCategoryId,
  int? initialAccountId,
  Recurrence? initialRecurrence,
  Money? initialAmount,
  String? initialNote,
}) async {
  final added = await Navigator.of(context).push<AddedExpense>(
    MaterialPageRoute(
      builder: (_) => QuickAddScreen(
        editing: editing,
        duplicateOf: duplicateOf,
        initialCategoryId: initialCategoryId,
        initialAccountId: initialAccountId,
        initialRecurrence: initialRecurrence,
        initialAmount: initialAmount,
        initialNote: initialNote,
      ),
    ),
  );
  if (added != null && context.mounted) showAdded(context, added);
}
