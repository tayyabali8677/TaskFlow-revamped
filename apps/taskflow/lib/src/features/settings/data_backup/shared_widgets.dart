/// Small building blocks shared by the import and backup sections.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

/// A sub-heading inside Data and backup. Inter at label size, sentence case.
class SubHeading extends StatelessWidget {
  const SubHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );
}

/// A bar with a caption and an optional Cancel, for long work.
///
/// Determinate when [fraction] is known (S-90: real progress with a count and a
/// cancel option, not an indeterminate spinner).
class ProgressBlock extends StatelessWidget {
  const ProgressBlock({
    super.key,
    required this.title,
    required this.caption,
    this.fraction,
    this.cancelLabel,
    this.onCancel,
  });

  final String title;
  final String caption;
  final double? fraction;
  final String? cancelLabel;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      label: '$title, $caption', // l10n-ignore: built from localised parts
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: TfSpacing.s4),
          ClipRRect(
            borderRadius: BorderRadius.circular(TfRadius.sm),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: c.surfaceSubtle,
              color: c.primary,
            ),
          ),
          const SizedBox(height: TfSpacing.s3),
          ExcludeSemantics(
            child: Text(
              caption,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
          if (onCancel != null && cancelLabel != null) ...[
            const SizedBox(height: TfSpacing.s4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child:
                  TfButton.secondary(label: cancelLabel!, onPressed: onCancel),
            ),
          ],
        ],
      ),
    );
  }
}

/// A quiet inline message: no banner, no colour fill. [isError] only changes
/// the text colour and adds a glyph, so colour is never the only signal.
class InlineNotice extends StatelessWidget {
  const InlineNotice({super.key, required this.text, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              size: TfIcons.dense,
              color: isError ? c.dangerText : c.successText,
            ),
          ),
          const SizedBox(width: TfSpacing.s3),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isError ? c.dangerText : c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A hairline between groups.
class GroupDivider extends StatelessWidget {
  const GroupDivider({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s6),
        child: Divider(
          height: 1,
          thickness: 1,
          color: TfColorSet.of(context).borderDivider,
        ),
      );
}
