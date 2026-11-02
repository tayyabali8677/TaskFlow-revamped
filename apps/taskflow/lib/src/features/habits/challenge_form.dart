/// The challenge form (03 O-15): a name, the number of days to complete, and
/// the window they must fall in. Ends default to the start plus the target
/// minus one day until the person sets the end themselves.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../di/life_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart';
import 'habits_providers.dart';

/// Most days a challenge can ask for.
const int challengeMaxDays = 366;

/// Opens the form for [habit]. Resolves with the saved challenge, or null.
Future<HabitChallengeRow?> openChallengeForm(
  BuildContext context, {
  required HabitRow habit,
}) {
  final l10n = context.l10n;
  return showTfPanel<HabitChallengeRow>(
    context,
    title: l10n.chalFormTitle(habit.name),
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.chalFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => ChallengeForm(habit: habit),
  );
}

class ChallengeForm extends ConsumerStatefulWidget {
  const ChallengeForm({super.key, required this.habit});

  final HabitRow habit;

  @override
  ConsumerState<ChallengeForm> createState() => _ChallengeFormState();
}

class _ChallengeFormState extends ConsumerState<ChallengeForm> {
  static const _defaultTarget = 30;

  late final TextEditingController _title;
  late final TextEditingController _target;
  late LocalDate _start;
  late LocalDate _end;
  bool _titleEdited = false;
  bool _endEdited = false;
  String? _titleError;
  String? _targetError;
  String? _endError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _start = ref.read(todayProvider);
    _end = _start.addDays(_defaultTarget - 1);
    _target = TextEditingController(text: '$_defaultTarget');
    _title = TextEditingController();
  }

  bool _titleSeeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_titleSeeded) {
      _titleSeeded = true;
      _title.text = context.l10n.chalDefaultTitle(_defaultTarget);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    super.dispose();
  }

  int? get _targetDays {
    final n = int.tryParse(_target.text.trim());
    return n == null || n < 1 || n > challengeMaxDays ? null : n;
  }

  void _targetChanged() {
    final n = _targetDays;
    setState(() {
      _targetError = null;
      if (n != null) {
        if (!_endEdited) _end = _start.addDays(n - 1);
        if (!_titleEdited) _title.text = context.l10n.chalDefaultTitle(n);
      }
    });
  }

  bool get _dirty => _titleEdited || _endEdited || _target.text != '30';

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final title = _title.text.trim();
    final target = _targetDays;
    final titleError = title.isEmpty ? l10n.chalErrorTitle : null;
    final targetError = target == null ? l10n.chalErrorTarget : null;
    String? endError;
    if (_end < _start) {
      endError = l10n.chalErrorEnd;
    } else if (target != null && _start.daysUntil(_end) + 1 < target) {
      endError = l10n.chalErrorWindow;
    }
    setState(() {
      _titleError = titleError;
      _targetError = targetError;
      _endError = endError;
    });
    if (titleError != null || targetError != null || endError != null) {
      return false;
    }
    final navigator = Navigator.of(context);
    final container = ProviderScope.containerOf(context);
    final repo = ref.read(habitRepositoryProvider);
    setState(() => _saving = true);
    HabitChallengeRow? saved;
    final ok = await runWrite(
      context,
      ref,
      where: 'challenge.create',
      write: () async => saved = await repo.createChallenge(
        habitId: widget.habit.id,
        title: title,
        targetDays: target!,
        startDate: _start,
        endDate: _end,
      ),
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (!ok) return false;
    // Challenges have no live stream of their own: tell the readers.
    refreshHabitViews(container, widget.habit.id);
    navigator.pop(saved);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = ref.read(todayProvider);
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
                  label: l10n.chalFieldTitle,
                  errorText: _titleError,
                  child: TfTextField(
                    controller: _title,
                    autofocus: true,
                    semanticLabel: l10n.chalFieldTitle,
                    hasError: _titleError != null,
                    reserveErrorSpace: false,
                    onChanged: (_) => setState(() {
                      _titleEdited = true;
                      _titleError = null;
                    }),
                  ),
                ),
                TfFormField(
                  label: l10n.chalFieldTarget,
                  errorText: _targetError,
                  child: TfTextField(
                    controller: _target,
                    semanticLabel: l10n.chalFieldTarget,
                    hasError: _targetError != null,
                    reserveErrorSpace: false,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => _targetChanged(),
                  ),
                ),
                TfFormField(
                  label: l10n.chalFieldStart,
                  child: TfDateField(
                    value: toTfDate(_start),
                    displayText: dateText(context, _start),
                    semanticLabel: l10n.chalFieldStart,
                    labels: datePickerLabels(context),
                    today: tfToday(today),
                    reserveErrorSpace: false,
                    onChanged: (d) {
                      final next = fromTfDate(d);
                      if (next == null) return;
                      setState(() {
                        _start = next;
                        final n = _targetDays;
                        if (!_endEdited && n != null) {
                          _end = next.addDays(n - 1);
                        }
                      });
                    },
                  ),
                ),
                TfFormField(
                  label: l10n.chalFieldEnd,
                  errorText: _endError,
                  child: TfDateField(
                    value: toTfDate(_end),
                    displayText: dateText(context, _end),
                    semanticLabel: l10n.chalFieldEnd,
                    labels: datePickerLabels(context),
                    today: tfToday(today),
                    hasError: _endError != null,
                    reserveErrorSpace: false,
                    onChanged: (d) {
                      final next = fromTfDate(d);
                      if (next == null) return;
                      setState(() {
                        _end = next;
                        _endEdited = true;
                        _endError = null;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: TfColorSet.of(context).borderDivider),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s4),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                children: [
                  TfButton.secondary(
                    label: l10n.habitsCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  TfButton.primary(
                    label: l10n.chalFormCreate,
                    onPressed: _saving ? null : () => _save(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
