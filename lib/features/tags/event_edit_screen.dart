import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/money/currencies.dart';
import '../../core/money/fx.dart';
import '../../core/money/fx_rate_service.dart';
import '../../core/ui/ui.dart';
import '../../core/money/money.dart';
import '../expenses/expense_repository.dart' show tagTotalsProvider;
import '../plans/plan_setup.dart' show PlanRow;
import 'currency_picker_screen.dart';
import 'tag_look.dart';
import 'tag_repository.dart';

/// What people put into an event, each with the icon, colour and settings it
/// usually wants. Only a starting point: nothing about it is stored.
const _kinds = [
  (name: 'Trip', icon: '✈️', color: 0xFF6366F1, hint: 'Goa with friends'),
  (name: 'Hospital', icon: '🏥', color: 0xFF0F766E, hint: "Papa's surgery"),
  (name: 'Wedding', icon: '🎉', color: 0xFFBE185D, hint: "Aditi's wedding"),
  (name: 'Home work', icon: '🏗️', color: 0xFFB45309, hint: 'New kitchen'),
  (name: 'Baby', icon: '👶', color: 0xFFDB2777, hint: 'Getting ready'),
  (name: 'Course', icon: '🎓', color: 0xFF0369A1, hint: 'Spanish course'),
  (name: 'Festival', icon: '💡', color: 0xFF7C3AED, hint: 'Diwali at home'),
  (name: 'Something else', icon: '🔖', color: 0xFF475569, hint: 'Its name'),
];

const _eventColours = [
  Color(0xFF6366F1),
  Color(0xFF0F766E),
  Color(0xFFBE185D),
  Color(0xFFB45309),
  Color(0xFF0369A1),
  Color(0xFF7C3AED),
];

/// The first eleven show straight away; the rest are behind "More".
const _eventIcons = [
  '✈️', '🏥', '🎉', '🏗️', '👶', '🎓', '💡', '🐶', '🚕', '🎁', '🎂', //
  '🔖', '🏖️', '🧳', '🏠', '🍔', '🛍️', '🛒', '🎬', '💊', '🧾', '📦', //
  '☕', '🍺', '⛽', '📱', '👕', '💇', '🏋️', '🎮', '📚', '🚌', '💳', '💰', //
  '🍎', '🌮', '🎧', '🏦', '🛡️', '📺', '🌐', '💧', '🚗', '📈', '💼', '🎗️', //
  '🐾', '🖥️', '🍕', '🧧', '🔧', '🎯', '🔑', '🌱', '🏆', '🌍', '🏢',
];

/// Makes or changes an event: a trip, a hospital stay, a wedding, anything
/// with its own set of expenses. [existing] null = a new one. Archiving hides
/// it; deleting it leaves its expenses alone (see [TagRepository.delete]).
class EventEditScreen extends ConsumerStatefulWidget {
  const EventEditScreen({super.key, this.existing});

  final TagRow? existing;

  @override
  ConsumerState<EventEditScreen> createState() => _EventEditScreenState();
}

class _EventEditScreenState extends ConsumerState<EventEditScreen> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  )..addListener(() => setState(() {}));
  late int _color = widget.existing?.colorValue ?? _kinds.first.color;
  late String _icon = widget.existing == null
      ? _kinds.first.icon
      : eventEmoji(widget.existing!);

  /// Index into [_kinds] while making one; null when changing one.
  late int? _kind = widget.existing == null ? 0 : null;

  /// Travel state. [_fxCurrency] null = an ordinary event. The rate lives in
  /// a controller because it is a plain editable field — a fetched rate is
  /// only ever a prefill.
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

  /// A new event starts today and runs until it is finished.
  late DateTime? _start = widget.existing == null
      ? DateUtils.dateOnly(DateTime.now())
      : widget.existing!.tripStartDate;
  late DateTime? _end = widget.existing?.tripEndDate;

  /// Whether its days collect expenses. On for a trip, where nearly
  /// everything belongs to it; off for the rest, where the weekly shop would
  /// land in someone's hospital bill.
  late bool _autoTag = widget.existing?.autoTag ?? true;
  bool _autoTagTouched = false;
  late int? _limit = widget.existing?.limitMinor;

  bool get _isEdit => widget.existing != null;
  bool get _isTravel => _fxCurrency != null;

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    super.dispose();
  }

  void _pickKind(int i) => setState(() {
    _kind = i;
    _icon = _kinds[i].icon;
    _color = _kinds[i].color;
    if (!_autoTagTouched) _autoTag = i == 0;
    // A hidden currency must not be saved by surprise.
    if (i != 0) {
      _fxCurrency = null;
      _rate.clear();
      _fetchFailed = false;
    }
  });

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
    await showUiNotice(
      context,
      icon: Icons.currency_exchange_rounded,
      title: 'Its currency is set',
      message:
          'This event already has expenses in ${widget.existing!.fxCurrency}. '
          'Make another event for a different currency.',
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final color = Color(_color);
    final name = _name.text.trim();
    final showTravel = _isTravel || _isEdit || _kind == 0;
    final start = _start, end = _end;
    final when = start == null
        ? 'No dates'
        : end != null
        ? dateSpan(start, end)
        : DateUtils.isSameDay(start, DateTime.now())
        ? 'Starts today'
        : start.isAfter(DateTime.now())
        ? 'From ${DateFormat('d MMMM').format(start)}'
        : 'Since ${DateFormat('d MMMM').format(start)}';

    return Scaffold(
      body: Chain(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  uiGutter,
                  MediaQuery.paddingOf(context).top,
                  uiGutter,
                  16,
                ),
                children: [
                  UiTopBar(title: _isEdit ? 'Edit event' : 'New event'),
                  ...inLine([
                    _Preview(
                      name: name.isNotEmpty
                          ? name
                          : _kind == null
                          ? 'Event'
                          : _kinds[_kind!].hint,
                      when: when,
                      icon: _icon,
                      color: eventColor(_color),
                      spent:
                          ref
                              .watch(tagTotalsProvider)
                              .value?[widget.existing?.id] ??
                          Money.zero,
                      limit: _limit,
                    ),
                    if (_kind != null) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 48,
                        child: OverflowBox(
                          maxWidth: MediaQuery.sizeOf(context).width,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: uiGutter,
                              vertical: 4,
                            ),
                            itemCount: _kinds.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, i) => UiChip(
                              icon: iconForEmoji(_kinds[i].icon),
                              label: _kinds[i].name,
                              selected: _kind == i,
                              isToggle: true,
                              onTap: () => _pickKind(i),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    UiField(
                      controller: _name,
                      label: 'Name',
                      hint: _kind == null ? 'Its name' : _kinds[_kind!].hint,
                      capitalization: TextCapitalization.words,
                    ),
                    const UiFormLabel('Icon', top: 16),
                    IconPicker(
                      dense: true,
                      choices: _eventIcons,
                      value: _icon,
                      color: color,
                      onChanged: (v) => setState(() => _icon = v),
                    ),
                    const UiFormLabel('Colour', top: 16),
                    ColourPicker(
                      first: _eventColours,
                      value: _color,
                      onChanged: (v) => setState(() => _color = v),
                    ),
                    const SizedBox(height: 16),
                    _dates(),
                    const SizedBox(height: 12),
                    UiSettingsCard(
                      children: [
                        if (start != null)
                          UiSwitchRow(
                            title: 'Collect expenses by date',
                            subtitle: _autoTag
                                ? 'Anything you add on its days goes in here'
                                : 'Pick the event when you add an expense',
                            value: _autoTag,
                            onChanged: (v) => setState(() {
                              _autoTag = v;
                              _autoTagTouched = true;
                            }),
                          ),
                        PlanRow(
                          title: 'Spending limit',
                          subtitle: _limit == null
                              ? 'Optional'
                              : 'Shows how much is left',
                          value: _limit == null
                              ? 'None'
                              : Money.fromMinor(_limit!).show(),
                          onTap: _editLimit,
                        ),
                        if (showTravel) _travelSection(),
                      ],
                    ),
                    if (_isEdit) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: _archiveButton()),
                          Expanded(
                            child: UiTextButton(
                              label: 'Delete event',
                              color: ui.red,
                              onTap: _confirmDelete,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ]),
                ],
              ),
            ),
            FromBelow(
              after: 120,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(uiGutter, 8, uiGutter, 18),
                  child: UiCta(
                    label: _isEdit ? 'Save event' : 'Create event',
                    done: _done,
                    onTap: _saving ? null : _save,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editLimit() async {
    final amount = await showUiAmountSheet(
      context,
      initial: _limit == null ? null : Money.fromMinor(_limit!),
      title: 'Spending limit',
      action: 'Use this',
    );
    if (amount == null) return;
    setState(() => _limit = amount.minor <= 0 ? null : amount.minor);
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

  /// First and last day. No last day means it is still going on; "Finish"
  /// ends it today.
  Widget _dates() {
    final df = DateFormat('d MMM yyyy');
    final today = DateUtils.dateOnly(DateTime.now());
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: UiPickerField(
                label: 'First day',
                value: _start == null ? 'Not set' : df.format(_start!),
                muted: _start == null,
                onTap: () => _pickDate(isStart: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: UiPickerField(
                label: 'Last day',
                value: _end == null ? 'Still going' : df.format(_end!),
                muted: _end == null,
                onTap: () => _pickDate(isStart: false),
              ),
            ),
          ],
        ),
        if (_end != null)
          UiTextButton(
            label: 'Leave it open',
            height: 44,
            onTap: () => setState(() => _end = null),
          )
        else if (_isEdit && _start != null && !_start!.isAfter(today))
          UiTextButton(
            label: 'Finish it today',
            height: 44,
            onTap: () => setState(() => _end = today),
          ),
      ],
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _start : _end ?? _start) ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
        // A last day alone means nothing.
        _start ??= picked;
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
    final confirmed = await confirmUiDelete(
      context,
      title: 'Delete this event?',
      message:
          'Its expenses stay in your history. They just stop belonging to it.',
      item: (
        leading: UiIconBox(
          iconForEmoji(_icon),
          Color(widget.existing!.colorValue),
          size: 42,
          solid: true,
        ),
        title: widget.existing!.name,
        subtitle: tripDates(widget.existing!) ?? 'No dates',
        amount: null,
      ),
    );
    if (!confirmed) return;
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

    if (_start != null && _end != null && _end!.isBefore(_start!)) {
      showUiToast(context, 'The last day is before the first');
      return;
    }

    setState(() => _saving = true);
    final repo = ref.read(tagRepositoryProvider);
    if (_autoTag && _start != null) {
      final other = await repo.overlapping(widget.existing?.id, _start!, _end);
      if (other != null) {
        if (!mounted) return;
        // Two events can't both claim the same day's expenses. Everything
        // else about them can overlap, so offer the way out.
        final without = await confirmUi(
          context,
          icon: Icons.event_busy_rounded,
          color: const Color(0xFFB45309),
          title: '${other.name} has these days',
          message:
              'Only one event can collect expenses by date. This one can go '
              'on without: you would pick it when you add an expense.',
          keep: 'Go back',
          action: 'Save without',
          tick: false,
        );
        if (!mounted) return;
        if (!without) {
          setState(() => _saving = false);
          return;
        }
        _autoTag = false;
        _autoTagTouched = true;
      }
    }

    final int id;
    if (_isEdit) {
      id = widget.existing!.id;
      await repo.rename(id, name);
      await repo.recolor(id, _color);
      await repo.setCurrency(id, _fxCurrency, rateMicros);
      await repo.setTripDates(id, _start, _end);
      await repo.setDetails(
        id,
        icon: _icon,
        limitMinor: _limit,
        autoTag: _autoTag,
      );
    } else {
      id = await repo.create(
        name: name,
        colorValue: _color,
        fxCurrency: _fxCurrency,
        fxRateMicros: rateMicros,
        tripStartDate: _start,
        tripEndDate: _end,
        icon: _icon,
        limitMinor: _limit,
        autoTag: _autoTag,
      );
    }
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick(context, id);
  }
}

/// The event as its tile will look, changing as it is filled in.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.name,
    required this.when,
    required this.icon,
    required this.color,
    required this.spent,
    required this.limit,
  });

  final String name;
  final String when;
  final String icon;
  final Color color;
  final Money spent;
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final calm = context.calm;
    Widget turning(double size, Color c, {bool small = false}) =>
        AnimatedSwitcher(
          duration: calm ? Duration.zero : const Duration(milliseconds: 520),
          switchOutCurve: const Threshold(1),
          transitionBuilder: (child, t) {
            // The spring overshoots, which a fade can't take.
            final spring = CurvedAnimation(
              parent: t,
              curve: small ? SpringCurve.bounce : SpringCurve.settle,
            );
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: t,
                curve: const Interval(0, 0.3),
              ),
              child: RotationTransition(
                turns: Tween(begin: -0.14, end: 0.0).animate(spring),
                child: ScaleTransition(
                  scale: Tween(begin: 0.3, end: 1.0).animate(spring),
                  child: child,
                ),
              ),
            );
          },
          child: KeyedSubtree(
            key: ValueKey(icon),
            child: CategoryIcon(icon, size: size, color: c),
          ),
        );
    return ExcludeSemantics(
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: color),
        duration: calm ? Duration.zero : const Duration(milliseconds: 500),
        builder: (context, c, child) => Container(
          constraints: const BoxConstraints(minHeight: 150),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: eventGradient(c ?? color),
            borderRadius: BorderRadius.circular(32),
          ),
          child: child,
        ),
        child: Stack(
          children: [
            Positioned(
              right: -26,
              top: -18,
              child: Transform.rotate(
                angle: -0.21,
                child: turning(150, const Color(0x29FFFFFF)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0x38FFFFFF),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: turning(26, Colors.white, small: true),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: sora(20, 26, color: Colors.white),
                            ),
                            Text(
                              when,
                              style: inter(14, 20, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Text(
                    limit == null
                        ? spent.show()
                        : '${spent.show()} of ${Money.fromMinor(limit!).show()}',
                    maxLines: 1,
                    style: sora(26, 34, color: Colors.white),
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

/// Opens the event form. Resolves to the event's id once saved, or null when
/// left without saving.
Future<int?> showTagEditSheet(BuildContext context, {TagRow? existing}) =>
    Navigator.of(context).push<int?>(
      MaterialPageRoute(builder: (_) => EventEditScreen(existing: existing)),
    );
