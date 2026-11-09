/// Error state, C-50, `docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md` 4.3.
///
/// Three levels: a field error (inline, under the field), a component error (a
/// card that replaces the component's content) and a screen error (replaces the
/// content area; navigation keeps working because this widget only fills the
/// content area). Component and screen errors offer retry and, on demand, the
/// detail.
///
/// **Never raw exception text.** Every parameter is a `String` the caller has
/// already written in plain language, and a debug assertion rejects anything
/// that looks like an exception message or a stack frame. Technical detail goes
/// in [details], which is collapsed until the user asks and is meant for an
/// error code or a file path, not for `e.toString()`.
library;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'button.dart';
import 'validation_message.dart';

/// Whether [text] looks like a raw exception or a stack trace rather than a
/// sentence for a person.
bool tfLooksLikeRawException(String text) =>
    RegExp(r'(^|\s)([A-Za-z_]+(Exception|Error))(:|\s*\()').hasMatch(text) ||
    RegExp(r'^\s*(Exception|Error)\b').hasMatch(text) ||
    RegExp(r'#\d+\s+.*\(package:|\bat\s+\S+\s+\(').hasMatch(text) ||
    text.contains('Instance of ');

enum TfErrorLevel { field, component, screen }

final class TfErrorState extends StatefulWidget {
  /// An inline field error. The space is the field's to reserve.
  const TfErrorState.field({required String this.message, super.key})
      : level = TfErrorLevel.field,
        title = null,
        retryLabel = null,
        onRetry = null,
        retrying = false,
        retryingLabel = null,
        secondaryLabel = null,
        onSecondary = null,
        detailsLabel = null,
        details = null;

  /// A card that replaces a component's content.
  const TfErrorState.component({
    required String this.title,
    this.message,
    this.retryLabel,
    this.onRetry,
    this.retrying = false,
    this.retryingLabel,
    this.detailsLabel,
    this.details,
    super.key,
  })  : level = TfErrorLevel.component,
        secondaryLabel = null,
        onSecondary = null;

  /// A screen-level error. [secondaryLabel] is usually "Go back".
  const TfErrorState.screen({
    required String this.title,
    this.message,
    this.retryLabel,
    this.onRetry,
    this.retrying = false,
    this.retryingLabel,
    this.secondaryLabel,
    this.onSecondary,
    this.detailsLabel,
    this.details,
    super.key,
  }) : level = TfErrorLevel.screen;

  final TfErrorLevel level;
  final String? title;
  final String? message;
  final String? retryLabel;

  /// Null hides the retry button (the without-retry state).
  final VoidCallback? onRetry;

  /// A retry is in flight: the button is disabled and reads [retryingLabel].
  final bool retrying;
  final String? retryingLabel;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// Label of the collapsed detail toggle ("Details"). Needs [details].
  final String? detailsLabel;

  /// Technical detail, shown on demand: an error code, a path. Not an
  /// exception's toString.
  final String? details;

  @override
  State<TfErrorState> createState() => _TfErrorStateState();
}

final class _TfErrorStateState extends State<TfErrorState> {
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void didUpdateWidget(TfErrorState oldWidget) {
    super.didUpdateWidget(oldWidget);
    _check();
  }

  void _check() {
    assert(
      widget.title == null || !tfLooksLikeRawException(widget.title!),
      'TfErrorState title looks like a raw exception: ${widget.title}',
    );
    assert(
      widget.message == null || !tfLooksLikeRawException(widget.message!),
      'TfErrorState message looks like a raw exception: ${widget.message}',
    );
    assert(
      (widget.details == null) == (widget.detailsLabel == null),
      'details and detailsLabel go together',
    );
    assert(
      widget.onRetry == null || widget.retryLabel != null,
      'a retry action needs a retryLabel',
    );
    assert(
      !widget.retrying || widget.retryingLabel != null,
      'retrying needs a retryingLabel',
    );
  }

  Widget _retry() => widget.retrying
      ? TfButton.secondary(label: widget.retryingLabel!, onPressed: null)
      : widget.level == TfErrorLevel.screen
          ? TfButton.primary(
              label: widget.retryLabel!,
              onPressed: widget.onRetry,
            )
          : TfButton.secondary(
              label: widget.retryLabel!,
              onPressed: widget.onRetry,
            );

  Widget _detailsToggle(TfColorSet c, ThemeData theme) {
    final motion = TfMotion.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: widget.level == TfErrorLevel.screen
              ? Alignment.center
              : AlignmentDirectional.centerStart,
          child: Semantics(
            button: true,
            expanded: _expanded,
            child: TfInteractive(
              onActivate: () => setState(() => _expanded = !_expanded),
              builder: (context, state) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(TfRadius.sm),
                  boxShadow: tfFocusRing(c, focused: state.focused),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: motion.base,
                        child: Icon(
                          Symbols.expand_more,
                          size: TfIcons.dense,
                          color: c.textSecondary,
                        ),
                      ),
                      const SizedBox(width: TfSpacing.s2),
                      Text(
                        widget.detailsLabel!,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: motion.base,
          curve: motion.standard,
          alignment: Alignment.topCenter,
          child: _expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: TfSpacing.s2),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surfaceSubtle,
                      borderRadius: BorderRadius.circular(TfRadius.md),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(TfSpacing.s4),
                      child: SelectableText(
                        widget.details!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.level == TfErrorLevel.field) {
      return TfValidationMessage(
        kind: TfValidationKind.error,
        message: widget.message!,
      );
    }
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final screen = widget.level == TfErrorLevel.screen;
    final titleStyle = theme.textTheme.bodyLarge!.copyWith(
      fontWeight: FontWeight.w600,
      fontVariations: const [FontVariation.weight(600)],
      height: 1.4,
    );
    final hasSecondary =
        widget.secondaryLabel != null && widget.onSecondary != null;
    final hasActions =
        widget.onRetry != null || widget.retrying || hasSecondary;

    final text = Column(
      crossAxisAlignment:
          screen ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: screen,
          child: Text(
            widget.title!,
            textAlign: screen ? TextAlign.center : TextAlign.start,
            style: screen ? titleStyle : theme.textTheme.titleMedium,
          ),
        ),
        if (widget.message != null) ...[
          const SizedBox(height: TfSpacing.s2),
          Text(
            widget.message!,
            textAlign: screen ? TextAlign.center : TextAlign.start,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        ],
      ],
    );

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          screen ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
      children: [
        text,
        if (hasActions) ...[
          const SizedBox(height: TfSpacing.s5),
          Wrap(
            alignment: screen ? WrapAlignment.center : WrapAlignment.start,
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              if (widget.onRetry != null || widget.retrying)
                IntrinsicWidth(child: _retry()),
              if (hasSecondary)
                IntrinsicWidth(
                  child: TfButton.tertiary(
                    label: widget.secondaryLabel!,
                    onPressed: widget.onSecondary,
                  ),
                ),
            ],
          ),
        ],
        if (widget.details != null) ...[
          const SizedBox(height: TfSpacing.s3),
          _detailsToggle(c, theme),
        ],
      ],
    );

    final icon = Icon(
      Symbols.error,
      size: screen ? TfIcons.feature : TfIcons.standard,
      fill: TfIcons.activeFill,
      color: c.dangerText,
    );

    if (screen) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  constraints.maxHeight.isFinite ? constraints.maxHeight : 0,
              minWidth:
                  constraints.maxWidth.isFinite ? constraints.maxWidth : 0,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.all(TfSpacing.s6),
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    explicitChildNodes: true,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(child: icon),
                        const SizedBox(height: TfSpacing.s5),
                        body,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.dangerSoft,
          borderRadius: BorderRadius.circular(TfRadius.lg),
          border: Border.all(color: c.dangerText.withValues(alpha: 0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s1),
                child: ExcludeSemantics(child: icon),
              ),
              const SizedBox(width: TfSpacing.s4),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}
