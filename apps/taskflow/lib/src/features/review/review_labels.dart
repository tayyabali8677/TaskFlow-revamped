/// Text helpers of the review: week ranges, changes, durations.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf, durationText;

/// "Nov 2 to Nov 8".
String weekLabel(AppLocalizations l10n, WeekRange week) =>
    l10n.reviewWeekLabel(dateTimeOf(week.start), dateTimeOf(week.end));

/// "Up 41% on last week", "Down 33% on last week" or "Same as last week".
String changeText(AppLocalizations l10n, int percent) => l10n.reviewChange(
      percent > 0
          ? 'up'
          : percent < 0
              ? 'down'
              : 'same',
      percent.abs(),
    );

/// The same for a change in percentage points (habit consistency).
String changePointsText(AppLocalizations l10n, int points) =>
    l10n.reviewChangePoints(
      points > 0
          ? 'up'
          : points < 0
              ? 'down'
              : 'same',
      points.abs(),
    );

/// "6h 30m" for a number of minutes.
String minutesText(AppLocalizations l10n, int minutes) =>
    durationText(l10n, minutes);
