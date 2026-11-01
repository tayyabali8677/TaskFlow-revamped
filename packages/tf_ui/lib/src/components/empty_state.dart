/// Empty state, C-49, `docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md` 4.1.
///
/// Five kinds, because one empty state for everything is the old app's most
/// common failure ("you finished everything" and "your filters match nothing"
/// must not read alike). Each kind has its own constructor with the parameters
/// that kind must contain, its own tone and its own action weight:
///
///  * first use: teaching, one clear create action;
///  * no results: neutral, names what excluded everything, a clear-filters
///    action and the total that exists;
///  * all done: positive and earned, no create prompt;
///  * not configured: directive, a direct link to the missing setup;
///  * unavailable: honest about why, and what to do instead.
///
/// Quiet on purpose: one muted glyph, no tinted circle, no illustration unless
/// the caller passes one. All text comes from the caller.
library;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'button.dart';

enum TfEmptyKind { firstUse, noResults, allDone, notConfigured, unavailable }

final class TfEmptyState extends StatelessWidget {
  /// The user has never created any of this. [message] says what it is and why
  /// it helps; [actionLabel] is the one create action.
  const TfEmptyState.firstUse({
    required this.title,
    required this.message,
    required String this.actionLabel,
    required VoidCallback this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.icon,
    this.illustration,
    super.key,
  })  : kind = TfEmptyKind.firstUse,
        detail = null;

  /// Filters or a search exclude everything but data exists. [message] names
  /// what was searched or filtered, [totalLabel] states how much exists
  /// ("42 tasks are hidden"), [clearLabel] clears it.
  const TfEmptyState.noResults({
    required this.title,
    required this.message,
    required String clearLabel,
    required VoidCallback onClear,
    String? totalLabel,
    this.icon,
    this.illustration,
    super.key,
  })  : kind = TfEmptyKind.noResults,
        detail = totalLabel,
        actionLabel = clearLabel,
        onAction = onClear,
        secondaryLabel = null,
        onSecondary = null;

  /// Everything in scope is complete. [message] acknowledges it; [detail] says
  /// what is next. There is no create prompt, though an optional quiet
  /// [actionLabel] (for example "See tomorrow") is allowed.
  const TfEmptyState.allDone({
    required this.title,
    required this.message,
    this.detail,
    this.actionLabel,
    this.onAction,
    this.icon,
    this.illustration,
    super.key,
  })  : kind = TfEmptyKind.allDone,
        secondaryLabel = null,
        onSecondary = null;

  /// A prerequisite is missing. [message] says what, [actionLabel] goes
  /// straight to configuring it.
  const TfEmptyState.notConfigured({
    required this.title,
    required this.message,
    required String this.actionLabel,
    required VoidCallback this.onAction,
    this.icon,
    this.illustration,
    super.key,
  })  : kind = TfEmptyKind.notConfigured,
        detail = null,
        secondaryLabel = null,
        onSecondary = null;

  /// The feature cannot work here. [message] says why; the optional action is
  /// what the user can do instead.
  const TfEmptyState.unavailable({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.icon,
    this.illustration,
    super.key,
  })  : kind = TfEmptyKind.unavailable,
        detail = null,
        secondaryLabel = null,
        onSecondary = null;

  final TfEmptyKind kind;
  final String title;
  final String message;

  /// A quieter third line: the total that exists, or what comes next.
  final String? detail;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// Overrides the kind's default glyph.
  final IconData? icon;

  /// Replaces the glyph with a caller-supplied illustration.
  final Widget? illustration;

  static IconData _defaultIcon(TfEmptyKind kind) => switch (kind) {
        TfEmptyKind.firstUse => Symbols.inbox,
        TfEmptyKind.noResults => Symbols.search,
        TfEmptyKind.allDone => Symbols.check_circle,
        TfEmptyKind.notConfigured => Symbols.settings,
        TfEmptyKind.unavailable => Symbols.info,
      };

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final tone = kind == TfEmptyKind.allDone ? c.successText : c.textMuted;
    final titleStyle = theme.textTheme.bodyLarge!.copyWith(
      fontWeight: FontWeight.w600,
      fontVariations: const [FontVariation.weight(600)],
      height: 1.4,
    );

    Widget? action;
    if (actionLabel != null && onAction != null) {
      action = switch (kind) {
        TfEmptyKind.firstUse ||
        TfEmptyKind.notConfigured =>
          TfButton.primary(label: actionLabel!, onPressed: onAction),
        TfEmptyKind.noResults ||
        TfEmptyKind.unavailable =>
          TfButton.secondary(label: actionLabel!, onPressed: onAction),
        TfEmptyKind.allDone =>
          TfButton.tertiary(label: actionLabel!, onPressed: onAction),
      };
    }
    final secondary = secondaryLabel != null && onSecondary != null
        ? TfButton.tertiary(label: secondaryLabel!, onPressed: onSecondary)
        : null;

    final content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: illustration ??
                  Icon(
                    icon ?? _defaultIcon(kind),
                    size: TfIcons.feature,
                    fill: kind == TfEmptyKind.allDone ? TfIcons.activeFill : 0,
                    color: tone,
                  ),
            ),
            const SizedBox(height: TfSpacing.s5),
            Semantics(
              header: true,
              child:
                  Text(title, textAlign: TextAlign.center, style: titleStyle),
            ),
            const SizedBox(height: TfSpacing.s3),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: TfSpacing.s3),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (action != null || secondary != null) ...[
              const SizedBox(height: TfSpacing.s6),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                children: [
                  if (action != null) IntrinsicWidth(child: action),
                  if (secondary != null) IntrinsicWidth(child: secondary),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight:
                constraints.maxHeight.isFinite ? constraints.maxHeight : 0,
            minWidth: constraints.maxWidth.isFinite ? constraints.maxWidth : 0,
          ),
          child: Center(
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
