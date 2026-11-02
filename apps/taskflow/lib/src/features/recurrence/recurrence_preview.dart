/// The live preview beside the rule form: a plain sentence, the facts worth
/// knowing (monthly on the 31st, a rule that never ends) and the next dates.
///
/// A pure view of a [RecurrenceRule]: the form builds the rule and hands it in,
/// so what is shown is exactly what `RecurrenceRule.preview` returns and what
/// the lists will show once saved.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'rule_draft.dart';
import 'rule_text.dart';

/// How many dates the preview lists (spec S-19: 5 to 10).
const int previewCountWide = 10;
const int previewCountCompact = 5;

class RecurrencePreview extends StatelessWidget {
  const RecurrencePreview({
    super.key,
    required this.rule,
    required this.today,
    this.count = previewCountWide,
  });

  /// Null while the draft is invalid.
  final RecurrenceRule? rule;
  final LocalDate today;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final locale = Localizations.localeOf(context).toString();
    final r = rule;
    if (r == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TfValidationMessage(
            kind: TfValidationKind.info,
            message: l10n.rrulePreviewInvalid,
          ),
        ],
      );
    }
    final from = r.startDate > today ? r.startDate : today;
    final dates = r.preview(count, from: from);
    final notes = notesFor(r, today);
    final example = clampExample(r, r.preview(24, from: r.startDate));
    final firstDay = r.startDate.day;

    String noteText(RuleNote n) => switch (n) {
          RuleNote.shortMonthClamp => example == null
              ? l10n.rruleNoteShortMonth(firstDay)
              : l10n.rruleNoteShortMonthExample(
                  firstDay,
                  shortDate(locale, example),
                ),
          RuleNote.lastDay => l10n.rruleNoteLastDay,
          RuleNote.weekdayStartsLater => l10n.rruleNoteWeekdayLater(
              shortDate(locale, r.firstOccurrence!),
            ),
          RuleNote.alreadyEnded => l10n.rruleNoteAlreadyEnded,
          RuleNote.neverEnds => l10n.rruleNoteNeverEnds,
        };

    return Semantics(
      container: true,
      label: l10n.rrulePreviewTitle,
      child: Column(
        key: const ValueKey('rule-preview'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            key: const ValueKey('rule-sentence'),
            l10n.rruleSentence(ruleDescription(l10n, r, locale: locale)),
            style: text.bodyLarge,
          ),
          if (notes.isNotEmpty) const SizedBox(height: TfSpacing.s3),
          for (final n in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s2),
              child: TfValidationMessage(
                kind: n == RuleNote.alreadyEnded
                    ? TfValidationKind.warning
                    : TfValidationKind.info,
                message: noteText(n),
              ),
            ),
          const SizedBox(height: TfSpacing.s4),
          Semantics(
            header: true,
            child: Text(l10n.rruleNextDates, style: text.labelLarge),
          ),
          const SizedBox(height: TfSpacing.s2),
          if (dates.isEmpty)
            Text(
              l10n.rruleNoDates,
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            )
          else
            for (final d in dates)
              _DateLine(
                date: d,
                today: today,
                clamped: r.frequency == Frequency.monthly && d.day != firstDay,
              ),
        ],
      ),
    );
  }
}

class _DateLine extends StatelessWidget {
  const _DateLine({
    required this.date,
    required this.today,
    required this.clamped,
  });

  final LocalDate date;
  final LocalDate today;
  final bool clamped;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final locale = Localizations.localeOf(context).toString();
    final days = today.daysUntil(date);
    final relative = switch (days) {
      0 => l10n.rruleInToday,
      1 => l10n.rruleInTomorrow,
      _ when days > 1 => l10n.rruleInDays(days),
      _ => l10n.rruleDaysAgo(-days),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
      child: Row(
        children: [
          Icon(TfIcons.dueDate, size: TfIcons.dense, color: c.textMuted),
          const SizedBox(width: TfSpacing.s3),
          Expanded(
            child: Text(
              clamped
                  ? l10n.rruleDateClamped(shortDate(locale, date))
                  : shortDate(locale, date),
              style: text.bodyMedium,
            ),
          ),
          const SizedBox(width: TfSpacing.s3),
          Text(
            relative,
            style: text.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
