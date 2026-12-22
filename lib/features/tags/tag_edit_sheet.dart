import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/money/currencies.dart';
import '../../core/money/fx.dart';
import '../../core/money/fx_rate_service.dart';
import '../../core/ui/ui.dart';
import 'currency_picker_screen.dart';
import 'tag_repository.dart';

/// Add/edit a trip/tag. [existing] null = create mode. Archive hides it from
/// the picker; Delete removes the trip and silently untags its expenses
/// (never deletes them) — see [TagRepository.delete].
class TagEditSheet extends ConsumerStatefulWidget {
  const TagEditSheet({super.key, this.existing});

  final TagRow? existing;

  @override
  ConsumerState<TagEditSheet> createState() => _TagEditSheetState();
}

class _TagEditSheetState extends ConsumerState<TagEditSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late int _color = widget.existing?.colorValue ?? UiPalette.primary.toARGB32();

  /// Travel state. [_fxCurrency] null = an ordinary tag. The rate lives in a
  /// controller because it is a plain editable field — a fetched rate is only
  /// ever a prefill.
  late String? _fxCurrency = widget.existing?.fxCurrency;
  late final TextEditingController _rate = TextEditingController(
    text: widget.existing?.fxRateMicros == null
        ? ''
        : rateToString(widget.existing!.fxRateMicros!),
  );
  bool _fetching = false;
  bool _saving = false;
  bool _done = false;

  /// True once a fetch came back empty, so the caption can say "type it"
  /// instead of pretending a rate is on the way.
  bool _fetchFailed = false;

  /// Trip date range for auto-tagging — independent of the currency switch,
  /// so a domestic trip can use this without ever touching [_fxCurrency].
  late DateTime? _tripStart = widget.existing?.tripStartDate;
  late DateTime? _tripEnd = widget.existing?.tripEndDate;

  bool get _isEdit => widget.existing != null;
  bool get _isTravel => _fxCurrency != null;
  bool get _hasTripDates => _tripStart != null && _tripEnd != null;

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    super.dispose();
  }

  /// Picking a currency kicks off one fetch. Offline or a failed call leaves
  /// the field empty and the save path still works — being offline abroad is
  /// the normal case, not an error.
  Future<void> _pickCurrency(String code) async {
    setState(() {
      _fxCurrency = code;
      _rate.clear();
      _fetching = true;
      _fetchFailed = false;
    });
    final micros = await ref.read(fxRateServiceProvider).fetchRateMicros(code);
    if (!mounted) return;
    setState(() {
      _fetching = false;
      _fetchFailed = micros == null;
      if (micros != null) _rate.text = rateToString(micros);
    });
  }

  /// Blocks changing the currency once expenses exist — a trip mixing two
  /// currencies makes its own total meaningless. Changing the RATE is always
  /// allowed (that is the documented mid-trip behavior).
  Future<bool> _canChangeCurrency() async {
    if (!_isEdit || widget.existing!.fxCurrency == null) return true;
    final hasExpenses = await ref
        .read(tagRepositoryProvider)
        .hasExpenses(widget.existing!.id);
    if (!hasExpenses) return true;
    if (!mounted) return false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Currency is locked'),
        content: Text(
          'This trip already has expenses in ${widget.existing!.fxCurrency}. '
          'Create a new trip for a different currency.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiField(
            controller: _name,
            label: 'Name',
            hint: 'Japan 2026',
            capitalization: TextCapitalization.words,
          ),
          const UiFormLabel('Colour'),
          ColourPicker(
            value: _color,
            onChanged: (v) => setState(() => _color = v),
          ),
          const SizedBox(height: 14),
          _travelSection(),
          const UiFormLabel('Trip dates', top: 14),
          Text(
            'Expenses on these days join this trip by themselves',
            style: inter(13, 18, color: ui.dim),
          ),
          const SizedBox(height: 10),
          _tripDatesSection(),
          const SizedBox(height: 18),
          UiCta(label: 'Save trip', done: _done, onTap: _saving ? null : _save),
          if (_isEdit) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: _archiveButton()),
                Expanded(
                  child: UiTextButton(
                    label: 'Delete trip',
                    color: ui.red,
                    onTap: _confirmDelete,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// The travel switch and, when on, the currency picker + rate field.
  /// Everything above this in the sheet behaves identically whether or not a
  /// tag is a trip abroad.
  Widget _travelSection() {
    final option = currencyFor(_fxCurrency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiSwitchRow(
          title: 'Spending in another currency',
          subtitle: 'For trips abroad',
          value: _isTravel,
          onChanged: (on) async {
            if (!on) {
              if (!await _canChangeCurrency()) return;
              setState(() {
                _fxCurrency = null;
                _rate.clear();
                _fetchFailed = false;
              });
              return;
            }
            if (!await _canChangeCurrency()) return;
            if (mounted) await _showCurrencyPicker();
          },
        ),
        if (_isTravel) ...[
          const SizedBox(height: 8),
          UiPickerField(
            label: 'Currency',
            value: option == null
                ? _fxCurrency!
                : '${option.name} ($_fxCurrency)',
            leading: Text(
              option?.flag ?? '🌐',
              style: const TextStyle(fontSize: 24),
            ),
            icon: Icons.expand_more_rounded,
            onTap: () async {
              if (!await _canChangeCurrency()) return;
              if (mounted) await _showCurrencyPicker();
            },
          ),
          const SizedBox(height: 12),
          UiField(
            controller: _rate,
            label: '1 $_fxCurrency equals',
            suffix: homeCurrencyCode,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: _rateCaption(),
          ),
        ],
      ],
    );
  }

  /// Says what the rate field currently is: fetching, fetched, or yours to
  /// type. A failed fetch is stated plainly, not raised as an error.
  Widget _rateCaption() {
    final ui = context.ui;
    final (text, color) = switch ((_fetching, _fetchFailed)) {
      (true, _) => ("Fetching today's rate…", ui.dim),
      (_, true) => ("Couldn't fetch a rate. Type today's rate.", ui.dim),
      _ => ("Today's rate. Change it any time.", ui.green),
    };
    return Text(text, style: inter(13, 18, color: color));
  }

  Future<void> _showCurrencyPicker() async {
    final picked = await showCurrencyPickerScreen(
      context,
      selected: _fxCurrency,
    );
    if (picked != null) await _pickCurrency(picked);
  }

  /// Trip dates: expenses logged on a day inside this range auto-attach to
  /// the trip in Quick Add, without picking it manually. Optional, and
  /// independent of the currency switch — a domestic weekend trip can use
  /// this too.
  Widget _tripDatesSection() {
    final df = DateFormat('d MMM yyyy');
    Widget field(String label, DateTime? value, bool isStart) => Expanded(
      child: UiPickerField(
        label: label,
        value: value == null ? 'Not set' : df.format(value),
        muted: value == null,
        onTap: () => _pickTripDate(isStart: isStart),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            field('First day', _tripStart, true),
            const SizedBox(width: 10),
            field('Last day', _tripEnd, false),
          ],
        ),
        if (_tripStart != null || _tripEnd != null)
          UiTextButton(
            label: 'Clear dates',
            height: 44,
            onTap: () => setState(() {
              _tripStart = null;
              _tripEnd = null;
            }),
          ),
      ],
    );
  }

  Future<void> _pickTripDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _tripStart : _tripEnd) ?? DateTime.now(),
      firstDate: DateTime(DateTime.now().year - 5),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _tripStart = picked;
      } else {
        _tripEnd = picked;
      }
    });
  }

  Widget _archiveButton() {
    final archived = widget.existing!.isArchived;
    return UiTextButton(
      label: archived ? 'Bring back' : 'Archive',
      onTap: () async {
        final repo = ref.read(tagRepositoryProvider);
        archived
            ? await repo.unarchive(widget.existing!.id)
            : await repo.archive(widget.existing!.id);
        if (mounted) Navigator.of(context).pop();
      },
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete trip?'),
        content: const Text(
          "Expenses on this trip aren't deleted. They just stop belonging to "
          'it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: UiPalette.redFill),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(tagRepositoryProvider).delete(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showUiToast(context, 'Enter a name');
      return;
    }
    // A travel tag with no usable rate can't convert anything, so it isn't
    // saveable. Everything else about the tag stays optional.
    final rateMicros = _isTravel ? parseRateMicros(_rate.text) : null;
    if (_isTravel && rateMicros == null) {
      showUiToast(context, 'Enter how much 1 $_fxCurrency is worth');
      return;
    }

    if (_tripStart != null &&
        _tripEnd != null &&
        _tripEnd!.isBefore(_tripStart!)) {
      showUiToast(context, 'End date is before the start date');
      return;
    }

    setState(() => _saving = true);
    final repo = ref.read(tagRepositoryProvider);
    if (_hasTripDates) {
      final overlapsAnother = await repo.hasOverlappingDateRange(
        widget.existing?.id,
        _tripStart!,
        _tripEnd!,
      );
      if (overlapsAnother) {
        if (mounted) {
          setState(() => _saving = false);
          await _showOverlapDialog();
        }
        return;
      }
    }

    final int id;
    if (_isEdit) {
      id = widget.existing!.id;
      await repo.rename(id, name);
      await repo.recolor(id, _color);
      await repo.setCurrency(id, _fxCurrency, rateMicros);
      await repo.setTripDates(id, _tripStart, _tripEnd);
    } else {
      id = await repo.create(
        name: name,
        colorValue: _color,
        fxCurrency: _fxCurrency,
        fxRateMicros: rateMicros,
        tripStartDate: _tripStart,
        tripEndDate: _tripEnd,
      );
    }
    if (!mounted) return;
    setState(() => _done = true);
    if (!context.calm) await Future<void>.delayed(UiCta.doneHold);
    if (mounted) Navigator.of(context).pop(id);
  }

  Future<void> _showOverlapDialog() async {
    final df = DateFormat('MMM d');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dates overlap another trip'),
        content: Text(
          '${df.format(_tripStart!)}–${df.format(_tripEnd!)} overlaps '
          'another active trip\'s dates. Two trips can\'t auto-tag the same '
          'day — adjust the range.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

/// Open the add/edit sheet as a modal bottom sheet. Resolves to the
/// created/edited tag's id, or null if dismissed without saving.
Future<int?> showTagEditSheet(BuildContext context, {TagRow? existing}) {
  return showUiSheet<int?>(
    context,
    title: existing == null ? 'New trip' : 'Edit trip',
    builder: (_) => TagEditSheet(existing: existing),
  );
}
