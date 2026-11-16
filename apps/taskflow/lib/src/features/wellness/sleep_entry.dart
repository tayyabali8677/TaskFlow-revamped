/// The sleep entry of one night: bedtime, wake time, the duration computed
/// live, a quality from 1 to 5 and an optional note. Shared by the hub card and
/// the Sleep screen.
///
/// The night is stored under the day it ends on. A wake time at or before the
/// bedtime is a night that crossed midnight, not an error (SI S-42): 23:30 to
/// 07:00 reads 7h 30m, and the screen says so. Logging again edits the night.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart';
import 'wellness_actions.dart';
import 'wellness_labels.dart';
import 'wellness_providers.dart';
import 'wellness_widgets.dart';

/// Longest sleep note.
const int sleepNoteMaxLength = 200;

class SleepEntry extends ConsumerStatefulWidget {
  const SleepEntry({super.key, required this.date, required this.row});

  /// The day the night ends on.
  final LocalDate date;

  /// The stored night, or null when none is logged.
  final SleepLogRow? row;

  @override
  ConsumerState<SleepEntry> createState() => _SleepEntryState();
}

class _SleepEntryState extends ConsumerState<SleepEntry> {
  late final WellnessActions _actions = WellnessActions(context, ref);
  late final TextEditingController _notes =
      TextEditingController(text: widget.row?.notes ?? '');
  int? _bed;
  int? _wake;
  int? _quality;
  bool _bedTouched = false;
  bool _wakeTouched = false;
  bool _qualityTouched = false;
  bool _notesTouched = false;
  bool _saved = false;
  bool _saving = false;

  int? get _shownBed => _bedTouched
      ? _bed
      : widget.row == null
          ? null
          : minutesOfHhmm(widget.row!.bedtime);
  int? get _shownWake => _wakeTouched
      ? _wake
      : widget.row == null
          ? null
          : minutesOfHhmm(widget.row!.wakeTime);
  int? get _shownQuality => _qualityTouched ? _quality : widget.row?.quality;

  bool get _dirty {
    final r = widget.row;
    return r == null ||
        _shownBed != minutesOfHhmm(r.bedtime) ||
        _shownWake != minutesOfHhmm(r.wakeTime) ||
        _shownQuality != r.quality ||
        _notes.text.trim() != (r.notes ?? '');
  }

  @override
  void didUpdateWidget(SleepEntry old) {
    super.didUpdateWidget(old);
    if (old.row?.hlc == widget.row?.hlc) return;
    if (_saved) {
      _saved = false;
      _bedTouched = _wakeTouched = _qualityTouched = _notesTouched = false;
      _notes.text = widget.row?.notes ?? '';
    } else if (!_notesTouched) {
      _notes.text = widget.row?.notes ?? '';
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final bed = _shownBed;
    final wake = _shownWake;
    if (bed == null || wake == null || _saving) return;
    setState(() => _saving = true);
    final ok = await _actions.logSleep(
      widget.date,
      bedtime: hhmm(bed),
      wakeTime: hhmm(wake),
      quality: _shownQuality,
      notes: _notes.text,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) _saved = true;
    });
  }

  Future<void> _remove() async {
    // A failed removal leaves the night as it was, so what is typed stays.
    final removed = await _actions.clearSleep(widget.date);
    if (!mounted || !removed) return;
    setState(() {
      _bedTouched = _wakeTouched = _qualityTouched = _notesTouched = false;
      _notes.text = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final goal = ref.watch(goalsOrDefaultProvider).sleepMinutes;
    final row = widget.row;
    final bed = _shownBed;
    final wake = _shownWake;
    final minutes = bed == null || wake == null
        ? null
        : sleepDurationMinutes(hhmm(bed), hhmm(wake));
    final crosses = bed != null && wake != null && wake <= bed;
    final reason = bed == null || wake == null
        ? l10n.sleepChooseTimes
        : !_dirty
            ? l10n.sleepNothingChanged
            : null;

    Widget timeField(
      Key fieldKey,
      String label,
      int? value,
      ValueChanged<int?> onChanged,
    ) =>
        SizedBox(
          width: 170,
          child: TfFormField(
            label: label,
            reserveErrorSpace: false,
            child: TfTimeField(
              key: fieldKey,
              value: value,
              semanticLabel: label,
              hintText: l10n.sleepTimeHint,
              labels: timePickerLabels(context),
              is24Hour: uses24Hour(context),
              reserveErrorSpace: false,
              onChanged: onChanged,
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            key: const ValueKey('sleep-status'),
            row == null
                ? l10n.sleepNotLogged
                : l10n.sleepLoggedAs(
                    durationText(
                      l10n,
                      sleepDurationMinutes(row.bedtime, row.wakeTime),
                    ),
                  ),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s2,
          children: [
            timeField(const ValueKey('sleep-bed'), l10n.sleepBedtime, bed, (m) {
              setState(() {
                _bed = m;
                _bedTouched = true;
              });
            }),
            timeField(const ValueKey('sleep-wake'), l10n.sleepWake, wake, (m) {
              setState(() {
                _wake = m;
                _wakeTouched = true;
              });
            }),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        Semantics(
          liveRegion: true,
          child: Column(
            key: const ValueKey('sleep-duration'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                minutes == null
                    ? l10n.sleepDurationUnknown
                    : l10n.sleepDuration(durationText(l10n, minutes)),
                // The hint to choose both times is a sentence, the result a
                // figure.
                style: minutes == null
                    ? theme.textTheme.bodyLarge
                    : theme.textTheme.headlineSmall,
              ),
              if (minutes != null) ...[
                if (crosses)
                  Text(
                    wake == bed
                        ? l10n.sleepSameTime
                        : l10n.sleepCrossesMidnight,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                Text(
                  minutes >= goal
                      ? l10n.sleepGoalMet(durationText(l10n, goal))
                      : l10n.sleepGoalShort(
                          durationText(l10n, goal - minutes),
                          durationText(l10n, goal),
                        ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: minutes >= goal ? c.successText : c.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        TfFormField(
          label: l10n.sleepQualityField,
          markerText: l10n.wellOptional,
          helpText: l10n.sleepQualityHelp,
          reserveErrorSpace: false,
          child: LevelSelector(
            large: android,
            semanticLabel: l10n.sleepQualityField,
            selected: _shownQuality,
            options: [
              for (var v = 1; v <= 5; v++) LevelOption(value: v, label: '$v'),
            ],
            onChanged: (v) => setState(() {
              _quality = v;
              _qualityTouched = true;
            }),
            onClear: () => setState(() {
              _quality = null;
              _qualityTouched = true;
            }),
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        TfFormField(
          label: l10n.sleepNotesField,
          markerText: l10n.wellOptional,
          reserveErrorSpace: false,
          child: TfTextArea(
            controller: _notes,
            semanticLabel: l10n.sleepNotesField,
            hintText: l10n.sleepNotesHint,
            reserveErrorSpace: false,
            inputFormatters: [
              LengthLimitingTextInputFormatter(sleepNoteMaxLength),
            ],
            onChanged: (_) => setState(() => _notesTouched = true),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            l10n.wellCount(_notes.text.characters.length, sleepNoteMaxLength),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textMuted),
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.primary(
              label: row == null ? l10n.sleepLog : l10n.sleepUpdate,
              disabledReason: reason,
              onPressed: reason != null || _saving ? null : _save,
            ),
            if (row != null)
              TfButton.tertiary(label: l10n.sleepRemove, onPressed: _remove),
          ],
        ),
      ],
    );
  }
}
