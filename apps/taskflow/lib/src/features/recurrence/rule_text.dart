/// Words for a recurrence rule, localised. The domain's `describe` is English
/// only; the app says the same things through the ARB files.
library;

import 'package:intl/intl.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../l10n/l10n.dart';

/// "Weekly", "Last day of month": the frequency as a choice.
String frequencyName(AppLocalizations l10n, Frequency f) => switch (f) {
      Frequency.daily => l10n.rruleFreqDaily,
      Frequency.weekdays => l10n.rruleFreqWeekdays,
      Frequency.weekly => l10n.rruleFreqWeekly,
      Frequency.biweekly => l10n.rruleFreqBiweekly,
      Frequency.monthly => l10n.rruleFreqMonthly,
      Frequency.lastDayOfMonth => l10n.rruleFreqLastDay,
      Frequency.custom => l10n.rruleFreqCustom,
    };

/// "Every weekday", "Every 3 days".
String ruleSummary(AppLocalizations l10n, RecurrenceRule r) =>
    switch (r.frequency) {
      Frequency.daily => l10n.rruleEveryDay,
      Frequency.weekdays => l10n.rruleEveryWeekday,
      Frequency.weekly => l10n.rruleEveryWeek,
      Frequency.biweekly => l10n.rruleEveryTwoWeeks,
      Frequency.monthly => l10n.rruleMonthlyOnDay(r.startDate.day),
      Frequency.lastDayOfMonth => l10n.rruleLastDay,
      Frequency.custom =>
        r.interval == 1 ? l10n.rruleEveryDay : l10n.rruleEveryNDays(r.interval),
    };

/// The summary plus its end condition: "Every week, until 31 Dec 2026".
String ruleDescription(
  AppLocalizations l10n,
  RecurrenceRule r, {
  required String locale,
}) {
  final summary = ruleSummary(l10n, r);
  final endDate = r.endDate;
  if (endDate != null) {
    return l10n.rruleDescribeUntil(summary, shortDate(locale, endDate));
  }
  final count = r.totalOccurrences;
  if (count != null) return l10n.rruleDescribeCount(summary, count);
  return summary;
}

/// "Tue, 3 Nov 2026" in [locale].
String shortDate(String locale, LocalDate d) =>
    DateFormat.yMMMEd(locale).format(DateTime(d.year, d.month, d.day));

/// "3 Nov" in [locale].
String dayMonth(String locale, LocalDate d) =>
    DateFormat.MMMd(locale).format(DateTime(d.year, d.month, d.day));
