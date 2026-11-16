/// Completed weekly reviews, newest first (S-31 "see past reviews").
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_providers.dart' show weekStartProvider;
import 'review_labels.dart';
import 'review_providers.dart';
import 'review_sections.dart';

class PastReviewsPanel extends ConsumerWidget {
  const PastReviewsPanel({super.key, required this.onOpen});

  /// Opens the review stored under the given Monday (the key of its week).
  final void Function(LocalDate monday) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final weekStart = ref.watch(weekStartProvider);
    return ReviewCard(
      title: l10n.reviewPastTitle,
      child: ReviewSectionBody<List<WeeklyReviewRow>>(
        value: ref.watch(pastReviewsProvider),
        onRetry: () => ref.invalidate(pastReviewsProvider),
        reportAs: 'review.past',
        builder: (context, reviews) {
          if (reviews.isEmpty) {
            return Text(
              l10n.reviewPastEmpty,
              key: const ValueKey('review-past-empty'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final r in reviews)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                  child: Row(
                    key: ValueKey('review-past-${r.weekStart}'),
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              weekLabel(
                                  l10n,
                                  WeekRange.forKey(r.weekStart,
                                      weekStart: weekStart)),
                              style: theme.textTheme.titleSmall,
                            ),
                            if ((r.reflection ?? '').trim().isNotEmpty)
                              Text(
                                r.reflection!.trim(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      TfButton.tertiary(
                        label: l10n.reviewPastOpen,
                        onPressed: () => onOpen(r.weekStart),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The date a review was completed, for a status line.
DateTime completedOn(WeeklyReviewRow row) =>
    DateTime.fromMillisecondsSinceEpoch(row.completedAt ?? 0);
