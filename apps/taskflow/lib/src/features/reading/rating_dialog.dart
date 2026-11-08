/// The small question asked when an item is marked read: how was it? A rating
/// is optional, so "No rating" is the first and default choice.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// The answer: [stars] is null for "no rating".
typedef RatingResult = ({int? stars});

/// Resolves null when cancelled.
Future<RatingResult?> showRatingDialog(
  BuildContext context, {
  required String title,
}) =>
    showTfDialog<RatingResult>(
      context,
      builder: (ctx) => _RatingDialog(title: title),
    );

class _RatingDialog extends StatefulWidget {
  const _RatingDialog({required this.title});

  final String title;

  @override
  State<_RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<_RatingDialog> {
  int? _stars;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: l10n.readingRateTitle(widget.title),
      message: l10n.readingRateBody,
      body: TfSegmentedControl<int?>(
        semanticLabel: l10n.readingRateLabel,
        segments: [
          TfSegment(value: null, label: l10n.readingRateNone),
          for (var i = 1; i <= 5; i++)
            TfSegment(value: i, label: l10n.readingRateStars(i)),
        ],
        value: _stars,
        onChanged: (v) => setState(() => _stars = v),
      ),
      actions: [
        TfButton.secondary(
          label: l10n.notesFormCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: l10n.readingRateSave,
          onPressed: () => Navigator.of(context).pop((stars: _stars)),
        ),
      ],
    );
  }
}
