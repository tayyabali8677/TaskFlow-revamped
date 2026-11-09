/// The clock of the time-based automation rules (time of day, due date
/// reached, days before due).
///
/// **Primary device only.** These rules write data, so two devices running
/// them would both create the follow-up task. [AutomationTicker.step] asks the
/// runner whether this device is the automation primary device and does
/// nothing at all when it is not (no query of rules, no sweep, no log).
/// Scheduled triggers that only notify are not run here.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// One step per timer firing: the minutes since the previous step, and the
/// daily sweep once per local day.
final class AutomationTicker {
  AutomationTicker({required AutomationRunner runner, DateTime Function()? now})
      : _runner = runner,
        _now = now ?? DateTime.now;

  final AutomationRunner _runner;
  final DateTime Function() _now;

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
      _swept = today;
      await _runner.runSweep(today: today);
    }
    // `(from, to]`: the first step of a day covers only the current minute.
    final from = _day == today ? _lastMinute! : minute - 1;
    if (minute > from) {
      await _runner.tick(today: today, fromMinute: from, toMinute: minute);
    }
    _day = today;
    _lastMinute = minute;
    return true;
  }
}
