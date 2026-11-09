/// The 66-Day Reset (S-72): start a program, check in for today with an
/// optional note, the 66-day grid, past notes, reset and history.
///
/// **A check-in is idempotent.** The second tap on the same day is the same
/// day: the repository returns `alreadyCheckedIn` and nothing is written; the
/// button is also disabled once today is checked in.
///
/// **Reset is always the person's choice.** The program never resets by
/// itself. After more than one missed day in a row the screen offers a reset
/// (`ProgramProgress.shouldReset`), and the reset itself needs the word typed:
/// it archives the program and starts nothing. XP already earned stays.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../di/providers.dart';
import '../../di/rpg_providers.dart';
import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'celebration_controller.dart';
import 'character_screen.dart'
    show SectionHeading, sectionError, sectionLoading;
import 'progression_providers.dart';

/// More than this many missed days in a row makes the screen offer a reset.
const int programAllowedMisses = 1;

/// The key of the celebration for finishing the program.
String programCompleteKey(String programId) => 'program:$programId';

class ProgramSection extends ConsumerWidget {
  const ProgramSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(programBoardProvider);
    return board.when(
      skipLoadingOnReload: true,
      loading: () => sectionLoading(context, rows: 5),
      error: (_, __) => sectionError(
        context,
        onRetry: () => ref.invalidate(programBoardProvider),
      ),
      data: (b) => Column(
        key: const ValueKey('rprog-section'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (b.current == null)
            const _NoProgram()
          else
            _Current(view: b.current!),
          if (b.history.isNotEmpty) ...[
            const SizedBox(height: TfSpacing.s6),
            _History(items: b.history),
          ],
        ],
      ),
    );
  }
}

// ── no program ────────────────────────────────────────────────────────────

class _NoProgram extends ConsumerWidget {
  const _NoProgram();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return TfEmptyState.firstUse(
      title: l10n.rprogEmptyTitle,
      message: l10n.rprogEmptyBody,
      actionLabel: l10n.rprogStart,
      onAction: () => runWrite(
        context,
        ref,
        where: 'rpg.program.start',
        message: l10n.rprogStartFailed,
        write: () async {
          await ref
              .read(rpgProgramRepositoryProvider)
              .start(startDate: ref.read(todayProvider));
        },
      ),
    );
  }
}

// ── the program in progress ───────────────────────────────────────────────

class _Current extends ConsumerWidget {
  const _Current({required this.view});

  final ProgramView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final today = ref.watch(todayProvider);
    final progress = view.progress(today);
    final plan = view.plan;
    final noteOf = {for (final d in view.days) d.day: d.note};
    final checked = {for (final d in view.days) d.day};
    final nudge = progress.shouldReset(allowedMisses: programAllowedMisses);
    final canCheckIn = progress.status == ProgramStatus.active &&
        !progress.checkedInToday &&
        plan.dayNumber(today) >= 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(view.program.title),
        Text(
          switch (progress.status) {
            ProgramStatus.completed => l10n.rprogCompleted,
            ProgramStatus.ended => l10n.rprogEnded(progress.checkedDays),
            _ => l10n.rprogDayOf(progress.currentDay),
          },
          key: const ValueKey('rprog-day'),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: TfSpacing.s2),
        Wrap(
          spacing: TfSpacing.s5,
          runSpacing: TfSpacing.s2,
          children: [
            Text(l10n.rprogStatChecked(progress.checkedDays),
                key: const ValueKey('rprog-checked')),
            Text(l10n.rprogStatMissed(progress.missedDays.length),
                key: const ValueKey('rprog-missed')),
            Text(l10n.rprogStatStreak(progress.currentStreak),
                key: const ValueKey('rprog-streak')),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        if (progress.status == ProgramStatus.active)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfButton.primary(
              key: const ValueKey('rprog-checkin'),
              label: progress.checkedInToday
                  ? l10n.rprogCheckedToday
                  : l10n.rprogCheckIn,
              onPressed: canCheckIn
                  ? () => _openCheckIn(context, ref, view, progress.currentDay)
                  : null,
              disabledReason:
                  progress.checkedInToday ? l10n.rprogCheckedToday : null,
            ),
          ),
        if (nudge) ...[
          const SizedBox(height: TfSpacing.s4),
          Container(
            key: const ValueKey('rprog-nudge'),
            padding: const EdgeInsets.all(TfSpacing.s4),
            decoration: BoxDecoration(
              color: c.surfaceSubtle,
              borderRadius: BorderRadius.circular(TfRadius.md),
            ),
            child: Text(
              l10n.rprogResetNudge(progress.consecutiveMissesEndingYesterday),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
        const SizedBox(height: TfSpacing.s5),
        Semantics(
          container: true,
          label: l10n.rprogGridLabel,
          child: _Grid(
            plan: plan,
            progress: progress,
            today: today,
            checked: checked,
            onCheckIn: () =>
                _openCheckIn(context, ref, view, progress.currentDay),
            onNote: (day) => _openNote(
              context,
              ref,
              view.program.id,
              day,
              noteOf[day],
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s5),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: nudge
              ? TfButton.secondary(
                  key: const ValueKey('rprog-reset'),
                  label: l10n.rprogReset,
                  onPressed: () => _confirmReset(context, ref, view),
                )
              : TfButton.tertiary(
                  key: const ValueKey('rprog-reset'),
                  label: l10n.rprogReset,
                  onPressed: () => _confirmReset(context, ref, view),
                ),
        ),
      ],
    );
  }
}

Future<void> _confirmReset(
  BuildContext context,
  WidgetRef ref,
  ProgramView view,
) async {
  final l10n = context.l10n;
  final ok = await showTfTypedConfirmDialog(
    context,
    title: l10n.rprogResetTitle,
    message: l10n.rprogResetMessage(view.days.length),
    phrase: l10n.rprogResetPhrase,
    fieldLabel: l10n.rprogResetField,
    disabledReason: l10n.rprogResetDisabled,
    confirmLabel: l10n.rprogResetConfirm,
    cancelLabel: l10n.rprogCancel,
  );
  if (!ok || !context.mounted) return;
  await runWrite(
    context,
    ref,
    where: 'rpg.program.reset',
    message: l10n.rprogResetFailed,
    write: () async {
      await ref.read(rpgProgramRepositoryProvider).reset(view.program.id);
    },
  );
}

/// The sheet body for a note: the text field and two buttons. It owns its
/// controller (so the closing animation never builds a disposed one) and pops
/// the text on save, null on cancel.
class _NoteSheet extends StatefulWidget {
  const _NoteSheet({
    required this.initial,
    required this.fieldKey,
    required this.saveKey,
    required this.saveLabel,
    this.hint,
  });

  final String initial;
  final Key fieldKey;
  final Key saveKey;
  final String saveLabel;
  final String? hint;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.all(TfSpacing.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfTextArea(
            key: widget.fieldKey,
            controller: _controller,
            semanticLabel: l10n.rprogNoteLabel,
            hintText: widget.hint,
            autofocus: true,
            reserveErrorSpace: false,
          ),
          const SizedBox(height: TfSpacing.s4),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              TfButton.secondary(
                label: l10n.rprogCancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
              TfButton.primary(
                key: widget.saveKey,
                label: widget.saveLabel,
                onPressed: () => Navigator.of(context).pop(_controller.text),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The check-in sheet: an optional note, then one write.
Future<void> _openCheckIn(
  BuildContext context,
  WidgetRef ref,
  ProgramView view,
  int day,
) async {
  final l10n = context.l10n;
  final note = await showTfSheet<String>(
    context,
    dismissLabel: l10n.rprogCancel,
    title: l10n.rprogCheckInTitle(day),
    builder: (ctx) => _NoteSheet(
      initial: '',
      fieldKey: const ValueKey('rprog-note-field'),
      saveKey: const ValueKey('rprog-checkin-save'),
      saveLabel: l10n.rprogCheckInSave,
      hint: l10n.rprogNoteHint,
    ),
  );
  if (note == null || !context.mounted) return;
  final programs = ref.read(rpgProgramRepositoryProvider);
  final celebrations = ref.read(celebrationControllerProvider.notifier);
  final today = ref.read(todayProvider);
  await runWrite(
    context,
    ref,
    where: 'rpg.program.checkIn',
    message: l10n.rprogCheckInFailed,
    write: () async {
      final result = await programs.checkIn(
        view.program.id,
        today: today,
        note: note,
      );
      // The 66th check-in finishes the program.
      if (result.recorded && view.days.length + 1 >= programLengthDays) {
        celebrations.enqueue([
          CelebrationEvent(
            kind: CelebrationKind.challenge,
            key: programCompleteKey(view.program.id),
            label: programCompleteLabel,
          ),
        ]);
      }
    },
  );
}

/// The label of the challenge celebration for the 66-day program; the overlay
/// maps it to its text.
const String programCompleteLabel = 'program66';

/// View or edit the note of a checked-in day.
Future<void> _openNote(
  BuildContext context,
  WidgetRef ref,
  String programId,
  int day,
  String? note,
) async {
  final l10n = context.l10n;
  final text = await showTfSheet<String>(
    context,
    dismissLabel: l10n.rprogCancel,
    title: l10n.rprogNoteTitle(day),
    builder: (ctx) => _NoteSheet(
      initial: note ?? '',
      fieldKey: const ValueKey('rprog-day-note-field'),
      saveKey: const ValueKey('rprog-note-save'),
      saveLabel: l10n.rprogNoteSave,
      hint: (note ?? '').isEmpty ? l10n.rprogNoteEmpty : null,
    ),
  );
  if (text == null || !context.mounted) return;
  final programs = ref.read(rpgProgramRepositoryProvider);
  await runWrite(
    context,
    ref,
    where: 'rpg.program.note',
    message: l10n.rprogNoteSaveFailed,
    write: () async {
      if (!await programs.setNote(programId, day, text)) {
        throw StateError('the day has no check-in');
      }
    },
  );
}

// ── the grid ──────────────────────────────────────────────────────────────

class _Grid extends StatelessWidget {
  const _Grid({
    required this.plan,
    required this.progress,
    required this.today,
    required this.checked,
    required this.onCheckIn,
    required this.onNote,
  });

  final ProgramPlan plan;
  final ProgramProgress progress;
  final LocalDate today;
  final Set<int> checked;
  final VoidCallback onCheckIn;
  final ValueChanged<int> onNote;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // 11 across fits the 66 days in 6 rows; a phone gets 6 across so each
        // cell stays a comfortable target.
        final cols = box.maxWidth >= 520 ? 11 : 6;
        const gap = TfSpacing.s2;
        final size = (box.maxWidth - gap * (cols - 1)) / cols;
        final n = plan.dayNumber(today);
        return Wrap(
          key: const ValueKey('rprog-grid'),
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var day = 1; day <= programLengthDays; day++)
              SizedBox(
                width: size,
                height: size,
                child: _DayCell(
                  day: day,
                  state: checked.contains(day)
                      ? _CellState.checked
                      : day == n && progress.status == ProgramStatus.active
                          ? _CellState.today
                          : day < n
                              ? _CellState.missed
                              : _CellState.future,
                  onCheckIn: onCheckIn,
                  onNote: () => onNote(day),
                ),
              ),
          ],
        );
      },
    );
  }
}

enum _CellState { checked, missed, today, future }

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.state,
    required this.onCheckIn,
    required this.onNote,
  });

  final int day;
  final _CellState state;
  final VoidCallback onCheckIn;
  final VoidCallback onNote;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final label = switch (state) {
      _CellState.checked => l10n.rprogCellChecked(day),
      _CellState.missed => l10n.rprogCellMissed(day),
      _CellState.today => l10n.rprogCellToday(day),
      _CellState.future => l10n.rprogCellFuture(day),
    };
    final action = switch (state) {
      _CellState.checked => onNote,
      _CellState.today => onCheckIn,
      _ => null,
    };
    final filled = state == _CellState.checked;
    final decoration = BoxDecoration(
      color: filled ? c.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(TfRadius.sm),
      border: Border.all(
        color: state == _CellState.today ? c.primary : c.borderDivider,
        width: state == _CellState.today ? 2 : 1,
      ),
    );
    final fg = filled ? c.onPrimary : c.textSecondary;
    final content = DecoratedBox(
      decoration: decoration,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$day',
                  style: theme.textTheme.labelSmall?.copyWith(color: fg),
                ),
                if (state == _CellState.checked)
                  Icon(Icons.check, size: 12, color: fg)
                else if (state == _CellState.missed)
                  Icon(Icons.close, size: 12, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      label: label,
      button: action != null,
      excludeSemantics: true,
      onTap: action,
      child: action == null
          ? content
          : InkWell(
              key: ValueKey('rprog-day-$day'),
              borderRadius: BorderRadius.circular(TfRadius.sm),
              onTap: action,
              child: content,
            ),
    );
  }
}

// ── history ───────────────────────────────────────────────────────────────

class _History extends StatelessWidget {
  const _History({required this.items});

  final List<ProgramHistoryItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Column(
      key: const ValueKey('rprog-history'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.rprogHistoryHeading),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
            child: Wrap(
              spacing: TfSpacing.s3,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.rprogHistoryLine(
                    item.program.title,
                    DateFormat.yMMMd(locale)
                        .format(dateTimeOf(item.program.startDate)),
                    item.checkedDays,
                  ),
                  style: theme.textTheme.bodyMedium,
                ),
                TfBadge.label(
                  label: item.reset
                      ? l10n.rprogHistoryReset
                      : item.checkedDays >= programLengthDays
                          ? l10n.rprogHistoryDone
                          : l10n.rprogHistoryEnded,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
