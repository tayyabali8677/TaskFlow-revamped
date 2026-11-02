/// Text and icons of the wellness screens that are decided in code but
/// spelled in the ARB: mood names, durations, clock times.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// The name of mood [level] (1 lowest to 5).
String moodName(AppLocalizations l10n, int level) => switch (level) {
      1 => l10n.moodLevelAwful,
      2 => l10n.moodLevelBad,
      3 => l10n.moodLevelOkay,
      4 => l10n.moodLevelGood,
      _ => l10n.moodLevelGreat,
    };

/// The face of mood [level]. The name is always shown beside it, so the level
/// never rests on the glyph (or its colour) alone.
IconData moodIcon(int level) => switch (level) {
      1 => Icons.sentiment_very_dissatisfied,
      2 => Icons.sentiment_dissatisfied,
      3 => Icons.sentiment_neutral,
      4 => Icons.sentiment_satisfied,
      _ => Icons.sentiment_very_satisfied,
    };

/// "7h 30m", "8h" or "45m" for [minutes].
String durationText(AppLocalizations l10n, int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return l10n.wellDurationMinutes(m);
  if (m == 0) return l10n.wellDurationHours(h);
  return l10n.wellDurationHm(h, m);
}

/// `HH:mm` of [minutes] after midnight.
String hhmm(int minutes) => '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

/// Minutes after midnight of a stored `HH:mm`.
int minutesOfHhmm(String value) =>
    int.parse(value.substring(0, 2)) * 60 + int.parse(value.substring(3));

/// A number with thousands grouped by the locale: 7,842.
String groupedNumber(BuildContext context, int value) =>
    context.l10n.wellNumber(value);

/// The colour a metric draws in. Kept to the token families; the meaning is
/// always also in text, never in the hue alone.
Color metricColour(TfColorSet c, WellnessMetric metric) => switch (metric) {
      WellnessMetric.mood => c.copperFill,
      WellnessMetric.sleep => c.infoFill,
      WellnessMetric.water => c.infoFill,
      WellnessMetric.steps => c.successFill,
      WellnessMetric.gratitude => c.warningFill,
    };

enum WellnessMetric { mood, sleep, water, steps, gratitude }
