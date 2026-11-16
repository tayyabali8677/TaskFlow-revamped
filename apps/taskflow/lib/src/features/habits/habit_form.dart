/// The habit form (03 O-13): name, description, colour, icon, the weekdays it
/// repeats on, a start date, a reminder time, shields and the habit it follows
/// (stacking). Opens in the adaptive panel: a side drawer on wide windows, a
/// full route on narrow ones. Leaving with unsaved edits asks first.
///
/// The reminder time is saved on the habit. Delivering it as a notification is
/// the reminder service's job and is not wired for habits yet (see the P4
/// handoff note).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/forms/changed_value.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../di/life_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../projects/entity_style.dart';
import '../tasks/form/form_labels.dart';
import 'habit_labels.dart';
import 'habits_providers.dart';

/// Longest habit name accepted.
const int habitNameMaxLength = 80;

/// Most shields a habit can hold.
const int habitMaxShields = 5;

/// Opens the form to create a habit, or to edit [habit]. Resolves with the
/// saved row, or null.
Future<HabitRow?> openHabitForm(BuildContext context, {HabitRow? habit}) {
  final l10n = context.l10n;
  return showTfPanel<HabitRow>(
    context,
    title: habit == null ? l10n.habitsFormTitleNew : l10n.habitsFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.habitsFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => HabitForm(habit: habit),
  );
}

class HabitForm extends ConsumerStatefulWidget {
  const HabitForm({super.key, this.habit});

  final HabitRow? habit;

  @override
  ConsumerState<HabitForm> createState() => _HabitFormState();
}

/// The "follows nothing" value of the stack select.
const String _noStack = '';

class _HabitFormState extends ConsumerState<HabitForm> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late Set<int> _days;
  late String? _colour;
  late String? _icon;
  late LocalDate _start;
  late int? _reminder;
  late int _shields;
  late String _stack;
  String? _nameError;
  String? _daysError;
  String? _stackError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final h = widget.habit;
    _name = TextEditingController(text: h?.name ?? '');
    _description = TextEditingController(text: h?.description ?? '');
    _days = {
      for (final c in (h?.scheduleDays ?? '1234567').split('')) int.parse(c),
    };
    _colour = h?.colour;
    _icon = h?.icon;
    _start = h?.startDate ?? ref.read(todayProvider);
    _reminder = _minutesOf(h?.reminderTime);
    _shields = h?.shieldsAvailable ?? 0;
    _stack = h?.stackAfterHabitId ?? _noStack;
  }

  /// Null until the person toggles it: then the habit decides.
  bool? _more;

  /// Whether the habit being edited uses a field under More options.
  bool get _usesAdvanced {
    final h = widget.habit;
    if (h == null) return false;
    return (h.description ?? '').isNotEmpty ||
        h.colour != null ||
        h.icon != null ||
        h.shieldsAvailable > 0 ||
        h.stackAfterHabitId != null;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  static int? _minutesOf(String? hhmm) {
    if (hhmm == null) return null;
    final parts = hhmm.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static String? _hhmm(int? minutes) => minutes == null
      ? null
      : '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
          '${(minutes % 60).toString().padLeft(2, '0')}';

  String get _daysDigits => (_days.toList()..sort()).join();

  bool get _dirty {
    final h = widget.habit;
    return _name.text != (h?.name ?? '') ||
        _description.text != (h?.description ?? '') ||
        _daysDigits != (h?.scheduleDays ?? '1234567') ||
        _colour != h?.colour ||
        _icon != h?.icon ||
        (h != null && _start != h.startDate) ||
        _reminder != _minutesOf(h?.reminderTime) ||
        _shields != (h?.shieldsAvailable ?? 0) ||
        _stack != (h?.stackAfterHabitId ?? _noStack);
  }

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final name = _name.text.trim();
    String? nameError;
    if (name.isEmpty) {
      nameError = l10n.habitsErrorNameRequired;
    } else if (name.length > habitNameMaxLength) {
      nameError = l10n.habitsErrorNameTooLong(habitNameMaxLength);
    }
    final daysError = _days.isEmpty ? l10n.habitsErrorDaysRequired : null;
    setState(() {
      _nameError = nameError;
      _daysError = daysError;
      _stackError = null;
    });
    if (nameError != null || daysError != null) return false;

    final repo = ref.read(habitRepositoryProvider);
    final navigator = Navigator.of(context);
    final description = _description.text.trim();
    final stack = _stack == _noStack ? null : _stack;
    final existing = widget.habit;
    setState(() => _saving = true);
    HabitRow? saved;
    var stackProblem = false;
    final ok = await runWrite(
      context,
      ref,
      where: 'habit.save',
      write: () async {
        try {
          saved = existing == null
              ? await repo.create(
                  name: name,
                  startDate: _start,
                  scheduleDays: _daysDigits,
                  colour: _colour,
                  icon: _icon,
                  description: description.isEmpty ? null : description,
                  shieldsAvailable: _shields,
                  reminderTime: _hhmm(_reminder),
                  stackAfterHabitId: stack,
                )
              : await repo.update(
                  existing.id,
                  name: changed(name, existing.name),
                  startDate: changed(_start, existing.startDate),
                  scheduleDays: changed(_daysDigits, existing.scheduleDays),
                  colour: changed(_colour, existing.colour),
                  icon: changed(_icon, existing.icon),
                  description: changed(
                    description.isEmpty ? null : description,
                    existing.description,
                  ),
                  shieldsAvailable:
                      changed(_shields, existing.shieldsAvailable),
                  reminderTime:
                      changed(_hhmm(_reminder), existing.reminderTime),
                  stackAfterHabitId: changed(stack, existing.stackAfterHabitId),
                );
        } on ArgumentError catch (e) {
          // A stack that would close a circle, or one that points at a habit
          // deleted while the form was open: the form says so, nothing is
          // written.
          if (e.name == 'stackAfterHabitId') {
            stackProblem = true;
            return;
          }
          rethrow;
        }
      },
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (stackProblem) {
      setState(() => _stackError = l10n.habitsStackCycle);
      return false;
    }
    if (!ok) return false;
    navigator.pop(saved);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.habit != null;
    final board = ref.watch(habitBoardProvider).value;
    final others = [
      if (board != null)
        for (final m in board.active)
          if (m.habit.id != widget.habit?.id) m.habit,
    ];
    final stackOptions = [
      TfSelectOption<String>(value: _noStack, label: l10n.habitsStackNone),
      for (final h in others)
        TfSelectOption<String>(value: h.id, label: h.name),
    ];

    final more = _more ?? _usesAdvanced;
    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                TfFormField(
                  label: l10n.habitsFieldName,
                  errorText: _nameError,
                  child: TfTextField(
                    controller: _name,
                    autofocus: true,
                    semanticLabel: l10n.habitsFieldName,
                    hasError: _nameError != null,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _nameError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.habitsFieldDays,
                  errorText: _daysError,
                  child: Wrap(
                    spacing: TfSpacing.s3,
                    runSpacing: TfSpacing.s3,
                    children: [
                      for (var d = 1; d <= 7; d++)
                        TfChip.selectable(
                          label: weekdayShort(context, d),
                          selected: _days.contains(d),
                          onSelectedChanged: (on) => setState(() {
                            _daysError = null;
                            if (on) {
                              _days.add(d);
                            } else {
                              _days.remove(d);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
                TfFormField(
                  label: l10n.habitsFieldReminder,
                  markerText: l10n.habitsFieldOptional,
                  child: TfTimeField(
                    value: _reminder,
                    semanticLabel: l10n.habitsFieldReminder,
                    hintText: l10n.habitsReminderNone,
                    labels: timePickerLabels(context),
                    is24Hour: uses24Hour(context),
                    reserveErrorSpace: false,
                    onChanged: (m) => setState(() => _reminder = m),
                  ),
                ),
                // Fewer choices up front (P13-T01): name, days and reminder;
                // the rest one tap away, and open when editing a habit that
                // uses them.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TfButton.tertiary(
                    key: const ValueKey('habit-more'),
                    label: more
                        ? l10n.habitsFormMoreHide
                        : l10n.habitsFormMoreShow,
                    onPressed: () => setState(() => _more = !more),
                  ),
                ),
                if (more) ...[
                  TfFormField(
                    label: l10n.habitsFieldDescription,
                    markerText: l10n.habitsFieldOptional,
                    child: TfTextArea(
                      controller: _description,
                      semanticLabel: l10n.habitsFieldDescription,
                      reserveErrorSpace: false,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  TfFormField(
                    label: l10n.habitsFieldColour,
                    markerText: l10n.habitsFieldOptional,
                    child: TfColourField(
                      value: entityColour(_colour),
                      semanticLabel: l10n.habitsFieldColour,
                      pickerLabel: l10n.habitsFieldColour,
                      closeLabel: l10n.commonClose,
                      hintText: l10n.projectsColourNone,
                      reserveErrorSpace: false,
                      nameOf: (c) => colourName(l10n, c),
                      onChanged: (c) => setState(() => _colour = c.key),
                    ),
                  ),
                  TfFormField(
                    label: l10n.habitsFieldIcon,
                    markerText: l10n.habitsFieldOptional,
                    child: TfIconField(
                      value: _icon,
                      semanticLabel: l10n.habitsFieldIcon,
                      pickerLabel: l10n.habitsFieldIcon,
                      closeLabel: l10n.commonClose,
                      hintText: l10n.projectsIconNone,
                      reserveErrorSpace: false,
                      nameOf: (k) => habitIconName(l10n, k),
                      onChanged: (k) => setState(() => _icon = k),
                    ),
                  ),
                  TfFormField(
                    label: l10n.habitsFieldStart,
                    child: TfDateField(
                      value: toTfDate(_start),
                      displayText: dateText(context, _start),
                      semanticLabel: l10n.habitsFieldStart,
                      labels: datePickerLabels(context),
                      today: tfToday(ref.read(todayProvider)),
                      reserveErrorSpace: false,
                      onChanged: (d) {
                        final next = fromTfDate(d);
                        if (next != null) setState(() => _start = next);
                      },
                    ),
                  ),
                  TfFormField(
                    label: l10n.habitsFieldShields,
                    helpText: l10n.habitsShieldsHelp,
                    child: TfSelect<int>(
                      options: [
                        for (var i = 0; i <= habitMaxShields; i++)
                          TfSelectOption<int>(value: i, label: '$i'),
                      ],
                      value: _shields,
                      semanticLabel: l10n.habitsFieldShields,
                      sheetTitle: l10n.habitsFieldShields,
                      emptyMessage: l10n.habitsFieldShields,
                      reserveErrorSpace: false,
                      onChanged: (v) => setState(() => _shields = v),
                    ),
                  ),
                  TfFormField(
                    label: l10n.habitsFieldStack,
                    errorText: _stackError,
                    child: TfSelect<String>(
                      options: stackOptions,
                      value: stackOptions.any((o) => o.value == _stack)
                          ? _stack
                          : _noStack,
                      semanticLabel: l10n.habitsFieldStack,
                      sheetTitle: l10n.habitsFieldStack,
                      emptyMessage: l10n.habitsStackNone,
                      hasError: _stackError != null,
                      reserveErrorSpace: false,
                      onChanged: (v) => setState(() {
                        _stack = v;
                        _stackError = null;
                      }),
                    ),
                  ),
                ],
              ],
            ),
          ),
          _Footer(
            saveLabel: editing ? l10n.habitsFormSave : l10n.habitsFormCreate,
            cancelLabel: l10n.habitsCancel,
            saving: _saving,
            onSave: _save,
            onCancel: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.saveLabel,
    required this.cancelLabel,
    required this.saving,
    required this.onSave,
    required this.onCancel,
  });

  final String saveLabel;
  final String cancelLabel;
  final bool saving;
  final Future<bool> Function() onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.secondary(label: cancelLabel, onPressed: onCancel),
            TfButton.primary(
              label: saveLabel,
              onPressed: saving ? null : () => onSave(),
            ),
          ],
        ),
      ),
    );
  }
}
