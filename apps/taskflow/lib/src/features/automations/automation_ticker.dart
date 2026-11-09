/// The clock of the time-based automation rules (time of day, due date
/// reached, days before due) and of the scheduled triggers (S-81).
///
/// **Primary device only.** These rules write data, so two devices running
/// them would both create the follow-up task. [AutomationTicker.step] asks the
/// runner whether this device is the automation primary device and does
/// nothing at all when it is not (no query of rules, no sweep, no log, no
/// notification).
///
/// **Scheduled triggers** (a time and a message, notify only) fire from the
/// same step on the same device: each one whose time falls in the minutes
/// since the last step, on a day it is set for, is marked fired for today and
/// handed to [AutomationTicker.onScheduledTrigger] (the app shows the
/// notification). A failing notification never stops the step, the sweep or
/// the next trigger. Triggers fire only while the app is running on the
/// primary device; the S-81 screen says so.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// One step per timer firing: the minutes since the previous step, and the
/// daily sweep once per local day.
final class AutomationTicker {
  AutomationTicker({
    required AutomationRunner runner,
    ScheduledTriggerRepository? scheduled,
    this.onScheduledTrigger,
    this.onScheduledFailure,
    DateTime Function()? now,
  })  : _runner = runner,
        _scheduled = scheduled,
        _now = now ?? DateTime.now;

  final AutomationRunner _runner;
  final ScheduledTriggerRepository? _scheduled;
  final DateTime Function() _now;

  /// Shows one scheduled trigger that is due (name and message). Awaited.
  final Future<void> Function(ScheduledTriggerRow trigger)? onScheduledTrigger;

  /// Told about a trigger whose notification failed (for the error report).
  final void Function(ScheduledTriggerRow trigger, Object error)?
      onScheduledFailure;

  LocalDate? _day;
  int? _lastMinute;
  LocalDate? _swept;

  /// Runs what is due. Returns false when this device is not the primary one
  /// (nothing ran).
  Future<bool> step() async {
    if (!await _runner.isPrimaryDevice()) {
      // Forget the position: when this device becomes primary it starts from
      // now, not from a stale minute (no burst of missed ticks).
      _day = null;
      _lastMinute = null;
      return false;
    }
    final at = _now();
    final today = LocalDate(at.year, at.month, at.day);
    final minute = at.hour * 60 + at.minute;
    if (_swept != today) {
      // Marked done only once it ran: a sweep that failed (a locked database,
      // a rule that would not read) is tried again at the next step instead
      // of being lost for the whole day.
      try {
        await _runner.runSweep(today: today);
        _swept = today;
      } on Object {
        // The ticks and the scheduled triggers below must not wait on it.
      }
    }
    // `(from, to]`: the first step of a day covers only the current minute.
    final from = _day == today ? _lastMinute! : minute - 1;
    if (minute > from) {
      await _runner.tick(today: today, fromMinute: from, toMinute: minute);
      await _fireScheduled(today, from, minute);
    }
    _day = today;
    _lastMinute = minute;
    return true;
  }

  Future<void> _fireScheduled(LocalDate today, int from, int to) async {
    final repo = _scheduled;
    if (repo == null) return;
    final List<ScheduledTriggerRow> due;
    try {
      due = await _runner.fireScheduledTriggers(
        repo,
        today: today,
        fromMinute: from,
        toMinute: to,
      );
    } on Object {
      return;
    }
    for (final t in due) {
      try {
        await onScheduledTrigger?.call(t);
      } on Object catch (e) {
        onScheduledFailure?.call(t, e);
      }
    }
  }
}
