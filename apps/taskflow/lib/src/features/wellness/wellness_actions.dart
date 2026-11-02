/// Everything the wellness screens write.
///
/// Every write goes through a repository, which stamps the clock inside
/// itself. A counter change shows at once and, if the write fails, goes back
/// visibly with a toast. Overwriting or removing a day's entry offers a guarded
/// Undo: it runs only while the row is as the action left it (compared by
/// hlc), so an undo never clobbers a newer edit, including one that arrived
/// from another device.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/life_providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';
import 'wellbeing_providers.dart' show gratitudeRandomProvider;
import 'wellness_model.dart';
import 'wellness_providers.dart';

/// A blank note is no note.
String? _noteOf(String? text) {
  final t = text?.trim();
  return t == null || t.isEmpty ? null : t;
}

class WellnessActions {
  WellnessActions(this.context, this.ref);

  /// A context that outlives the cards (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  MoodRepository get _mood => ref.read(moodRepositoryProvider);
  SleepRepository get _sleep => ref.read(sleepRepositoryProvider);
  WellnessDayRepository get _days => ref.read(wellnessDayRepositoryProvider);
  GratitudeRepository get _gratitude => ref.read(gratitudeRepositoryProvider);

  // ── mood ──────────────────────────────────────────────────────────────

  /// Logs [level] for [date]; logging again edits the day. Offers Undo when
  /// it overwrote an entry.
  Future<bool> logMood(LocalDate date, int level, String? note) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    MoodLogRow? before;
    MoodLogRow? after;
    final ok = await runWrite(
      context,
      ref,
      where: 'mood.log',
      write: () async {
        before = await _mood.onDate(date);
        after = await _mood.log(date, level, note: _noteOf(note));
      },
    );
    if (!ok) return false;
    final previous = before;
    final hlc = after?.hlc;
    if (previous != null && hlc != null && hlc != previous.hlc) {
      toaster.show(
        message: l10n.moodToastUpdated,
        debugLabel: 'mood.update',
        undo: UndoGuard.ifUnchanged(
          stillMatches: () async => (await _mood.onDate(date))?.hlc == hlc,
          undo: () async {
            await _mood.log(date, previous.level, note: previous.note);
          },
        ),
      );
    }
    return true;
  }

  /// Removes the day's mood, with a guarded Undo. Resolves with whether the
  /// mood was removed (false when the write failed or there was none).
  Future<bool> clearMood(LocalDate date) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    MoodLogRow? before;
    var cleared = false;
    final ok = await runWrite(
      context,
      ref,
      where: 'mood.clear',
      write: () async {
        before = await _mood.onDate(date);
        cleared = await _mood.clear(date);
      },
    );
    final previous = before;
    if (!ok || !cleared || previous == null) return false;
    toaster.show(
      message: l10n.moodToastRemoved,
      debugLabel: 'mood.clear',
      undo: UndoGuard.ifUnchanged(
        // Back only while nobody has logged the day again.
        stillMatches: () async => await _mood.onDate(date) == null,
        undo: () async {
          await _mood.log(date, previous.level, note: previous.note);
        },
      ),
    );
    return true;
  }

  // ── sleep ─────────────────────────────────────────────────────────────

  /// Logs the night ending on [date]; logging again edits it. [bedtime] and
  /// [wakeTime] are `HH:mm`; a wake time at or before the bedtime means the
  /// night crossed midnight.
  Future<bool> logSleep(
    LocalDate date, {
    required String bedtime,
    required String wakeTime,
    int? quality,
    String? notes,
  }) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    SleepLogRow? before;
    SleepLogRow? after;
    final ok = await runWrite(
      context,
      ref,
      where: 'sleep.log',
      write: () async {
        before = await _sleep.onDate(date);
        after = await _sleep.log(
          date,
          bedtime: bedtime,
          wakeTime: wakeTime,
          quality: quality,
          notes: _noteOf(notes),
        );
      },
    );
    if (!ok) return false;
    final previous = before;
    final hlc = after?.hlc;
    if (previous != null && hlc != null && hlc != previous.hlc) {
      toaster.show(
        message: l10n.sleepToastUpdated,
        debugLabel: 'sleep.update',
        undo: UndoGuard.ifUnchanged(
          stillMatches: () async => (await _sleep.onDate(date))?.hlc == hlc,
          undo: () async {
            await _sleep.log(
              date,
              bedtime: previous.bedtime,
              wakeTime: previous.wakeTime,
              quality: previous.quality,
              notes: previous.notes,
            );
          },
        ),
      );
    }
    return true;
  }

  /// Removes the night, with a guarded Undo. Resolves with whether it was
  /// removed (false when the write failed or there was none).
  Future<bool> clearSleep(LocalDate date) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    SleepLogRow? before;
    var cleared = false;
    final ok = await runWrite(
      context,
      ref,
      where: 'sleep.clear',
      write: () async {
        before = await _sleep.onDate(date);
        cleared = await _sleep.clear(date);
      },
    );
    final previous = before;
    if (!ok || !cleared || previous == null) return false;
    toaster.show(
      message: l10n.sleepToastRemoved,
      debugLabel: 'sleep.clear',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => await _sleep.onDate(date) == null,
        undo: () async {
          await _sleep.log(
            date,
            bedtime: previous.bedtime,
            wakeTime: previous.wakeTime,
            quality: previous.quality,
            notes: previous.notes,
          );
        },
      ),
    );
    return true;
  }

  // ── water and steps ───────────────────────────────────────────────────

  /// What a counter shows right now: the pending value if a write is running,
  /// else [stored].
  int shown(String metric, LocalDate date, int stored) =>
      ref.read(pendingCountsProvider)[countKey(metric, date)]?.value ?? stored;

  Future<bool> _setCount(
    String metric,
    LocalDate date,
    int value,
    Future<void> Function(int) write,
  ) async {
    if (value < 0) value = 0;
    final key = countKey(metric, date);
    final pending = ref.read(pendingCountsProvider.notifier);
    pending.begin(key, value);
    final ok = await runWrite(
      context,
      ref,
      where: 'wellness.$metric',
      revert: () => pending.failed(key),
      write: () => write(value),
    );
    if (ok) pending.succeeded(key);
    return ok;
  }

  /// Sets the day's water to [value] glasses. The value is absolute, computed
  /// from what the card shows, so quick taps land in order.
  Future<bool> setWater(LocalDate date, int value) =>
      _setCount('water', date, value, (v) async {
        await _days.setWater(date, v);
      });

  /// Sets the day's steps.
  Future<bool> setSteps(LocalDate date, int value) =>
      _setCount('steps', date, value, (v) async {
        await _days.setSteps(date, v);
      });

  // ── gratitude ─────────────────────────────────────────────────────────

  /// Writes the day's lines: [lines] by slot. A blank line removes that slot.
  /// Only slots whose text changed are written.
  Future<bool> setGratitude(LocalDate date, List<String> lines) => runWrite(
        context,
        ref,
        where: 'gratitude.save',
        write: () async {
          final existing = {
            for (final e in await _gratitude.forDate(date)) e.position: e.body,
          };
          for (var i = 0; i < lines.length; i++) {
            final text = lines[i].trim();
            if ((existing[i] ?? '') == text) continue;
            await _gratitude.setEntry(date, i, text);
          }
        },
      );

  /// One line picked at random from the days before [today], or null when
  /// there are none yet.
  Future<GratitudeEntryRow?> randomPastEntry(LocalDate today) async {
    final rows = await _gratitude.between(
      LocalDate(2000, 1, 1),
      today.addDays(-1),
    );
    if (rows.isEmpty) return null;
    return rows[ref.read(gratitudeRandomProvider).nextInt(rows.length)];
  }

  // ── goals ─────────────────────────────────────────────────────────────

  Future<bool> saveGoals(WellnessGoals goals) => runWrite(
        context,
        ref,
        where: 'wellness.goals',
        write: () => ref.read(wellnessGoalsProvider.notifier).save(goals),
      );
}
