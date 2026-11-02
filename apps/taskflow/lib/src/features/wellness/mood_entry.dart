/// The mood entry of one day: the five-level selector, an optional note and
/// one Save button. Shared by the hub card and the Mood screen.
///
/// One mood per day is a rule of the data (a unique constraint on the date),
/// so logging again EDITS (SI S-41): the status line says what is logged, the
/// button reads "Update mood" instead of "Log mood", and nothing suggests a
/// second entry was added.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../l10n/l10n.dart';
import 'wellness_actions.dart';
import 'wellness_labels.dart';
import 'wellness_widgets.dart';

/// Longest mood note.
const int moodNoteMaxLength = 200;

class MoodEntry extends ConsumerStatefulWidget {
  const MoodEntry({super.key, required this.date, required this.row});

  final LocalDate date;

  /// The day's stored mood, or null when none is logged.
  final MoodLogRow? row;

  @override
  ConsumerState<MoodEntry> createState() => _MoodEntryState();
}

class _MoodEntryState extends ConsumerState<MoodEntry> {
  late final WellnessActions _actions = WellnessActions(context, ref);
  late final TextEditingController _note =
      TextEditingController(text: widget.row?.note ?? '');
  int? _level;
  bool _levelTouched = false;
  bool _noteTouched = false;
  bool _saved = false;
  bool _saving = false;

  int? get _shownLevel => _levelTouched ? _level : widget.row?.level;

  bool get _dirty =>
      _shownLevel != widget.row?.level ||
      _note.text.trim() != (widget.row?.note ?? '');

  @override
  void didUpdateWidget(MoodEntry old) {
    super.didUpdateWidget(old);
    if (old.row?.hlc == widget.row?.hlc) return;
    // The stored mood changed. After this entry's own save the draft has done
    // its job; otherwise keep what the person is typing.
    if (_saved) {
      _saved = false;
      _levelTouched = false;
      _noteTouched = false;
      _note.text = widget.row?.note ?? '';
    } else if (!_noteTouched) {
      _note.text = widget.row?.note ?? '';
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final level = _shownLevel;
    if (level == null || _saving) return;
    setState(() => _saving = true);
    final ok = await _actions.logMood(widget.date, level, _note.text);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) _saved = true;
    });
  }

  Future<void> _remove() async {
    // A failed removal leaves the day as it was, so what is typed stays.
    final removed = await _actions.clearMood(widget.date);
    if (!mounted || !removed) return;
    setState(() {
      _levelTouched = false;
      _noteTouched = false;
      _note.text = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final row = widget.row;
    final level = _shownLevel;
    final reason = level == null
        ? l10n.moodChooseLevel
        : !_dirty
            ? l10n.moodNothingChanged
            : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            key: const ValueKey('mood-status'),
            row == null
                ? l10n.moodNotLogged
                : l10n.moodLoggedAs(moodName(l10n, row.level)),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        LevelSelector(
          large: android,
          semanticLabel: l10n.moodSelectorLabel,
          selected: level,
          options: [
            for (var v = 1; v <= 5; v++)
              LevelOption(
                  value: v, label: moodName(l10n, v), icon: moodIcon(v)),
          ],
          onChanged: (v) => setState(() {
            _level = v;
            _levelTouched = true;
          }),
        ),
        const SizedBox(height: TfSpacing.s4),
        TfFormField(
          label: l10n.moodNoteField,
          markerText: l10n.wellOptional,
          reserveErrorSpace: false,
          child: TfTextArea(
            controller: _note,
            semanticLabel: l10n.moodNoteField,
            hintText: l10n.moodNoteHint,
            reserveErrorSpace: false,
            inputFormatters: [
              LengthLimitingTextInputFormatter(moodNoteMaxLength),
            ],
            onChanged: (_) => setState(() => _noteTouched = true),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            l10n.wellCount(_note.text.characters.length, moodNoteMaxLength),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textMuted),
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.primary(
              label: row == null ? l10n.moodLog : l10n.moodUpdate,
              disabledReason: reason,
              onPressed: reason != null || _saving ? null : _save,
            ),
            if (row != null)
              TfButton.tertiary(
                label: l10n.moodRemove,
                onPressed: _remove,
              ),
          ],
        ),
      ],
    );
  }
}
