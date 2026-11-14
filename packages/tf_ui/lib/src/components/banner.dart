/// Banner, C-48, O-86: a persistent message at the top of a region (demo data,
/// update available, permission denied, a budget alert).
///
/// It must not push content around on load, so put it in a [TfBannerSlot]: the
/// slot is part of the first layout (no animation on first paint) and animates
/// its height only when the banner appears or goes later. Four kinds: info,
/// warning, error and a neutral promotional one. A banner can carry one action
/// and can be dismissible.
library;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'button.dart';
import 'validation_message.dart';

enum TfBannerKind { info, warning, error, promotional }

final class TfBanner extends StatelessWidget {
  const TfBanner({
    required this.message,
    this.kind = TfBannerKind.info,
    this.title,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.dismissLabel,
    super.key,
  })  : assert(
          (actionLabel == null) == (onAction == null),
          'actionLabel and onAction go together',
        ),
        assert(
          (onDismiss == null) == (dismissLabel == null),
          'a dismissible banner needs a dismissLabel',
        );

  final TfBannerKind kind;
  final String? title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Non-null makes the banner dismissible.
  final VoidCallback? onDismiss;
  final String? dismissLabel;

  ({Color background, Color border, Color icon, IconData glyph}) _look(
    TfColorSet c,
  ) =>
      switch (kind) {
        TfBannerKind.info => (
            background: c.infoSoft,
            border: c.infoText.withValues(alpha: 0.35),
            icon: c.infoText,
            glyph: TfValidationMessage.iconFor(TfValidationKind.info),
          ),
        TfBannerKind.warning => (
            background: c.warningSoft,
            border: c.warningText.withValues(alpha: 0.35),
            icon: c.warningText,
            glyph: TfValidationMessage.iconFor(TfValidationKind.warning),
          ),
        TfBannerKind.error => (
            background: c.dangerSoft,
            border: c.dangerText.withValues(alpha: 0.35),
            icon: c.dangerText,
            glyph: TfValidationMessage.iconFor(TfValidationKind.error),
          ),
        TfBannerKind.promotional => (
            background: c.surfaceSubtle,
            border: c.borderDivider,
            icon: c.textSecondary,
            glyph: TfValidationMessage.iconFor(TfValidationKind.info),
          ),
      };

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final look = _look(c);
    final urgent = kind == TfBannerKind.error || kind == TfBannerKind.warning;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null) Text(title!, style: theme.textTheme.titleMedium),
        Text(message, style: theme.textTheme.bodyMedium),
      ],
    );

    return Semantics(
      container: true,
      liveRegion: urgent,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: look.background,
          borderRadius: BorderRadius.circular(TfRadius.md),
          border: Border.all(color: look.border),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The action drops below the text when the banner is narrow, and
            // sooner at a big text scale (a long label would squeeze the text
            // to nothing and overflow beside it).
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final narrow = constraints.maxWidth < 480 * (scale < 1 ? 1 : scale);
            final action = actionLabel == null
                ? null
                : IntrinsicWidth(
                    child: TfButton.tertiary(
                      label: actionLabel!,
                      onPressed: onAction,
                    ),
                  );
            return Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                TfSpacing.s4,
                TfSpacing.s2,
                TfSpacing.s2,
                TfSpacing.s2,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: TfSpacing.s4 - 2),
                    child: ExcludeSemantics(
                      child: Icon(
                        look.glyph,
                        size: TfIcons.dense,
                        fill: TfIcons.activeFill,
                        color: look.icon,
                      ),
                    ),
                  ),
                  const SizedBox(width: TfSpacing.s4),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: TfSpacing.s3,
                      ),
                      child: narrow && action != null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                text,
                                const SizedBox(height: TfSpacing.s2),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: action,
                                ),
                              ],
                            )
                          : text,
                    ),
                  ),
                  if (!narrow && action != null) ...[
                    const SizedBox(width: TfSpacing.s3),
                    action,
                  ],
                  if (onDismiss != null)
                    TfIconButton(
                      icon: Symbols.close,
                      semanticLabel: dismissLabel!,
                      tooltip: dismissLabel,
                      onPressed: onDismiss,
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A place for a banner that does not make the page jump. Present on the first
/// frame at its full height (no animation), then animates height when
/// [banner] appears or disappears afterwards.
final class TfBannerSlot extends StatefulWidget {
  const TfBannerSlot({required this.banner, super.key});

  /// Null when there is nothing to show.
  final Widget? banner;

  @override
  State<TfBannerSlot> createState() => _TfBannerSlotState();
}

final class _TfBannerSlotState extends State<TfBannerSlot> {
  bool _settled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _settled = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final motion = TfMotion.of(context);
    return AnimatedSize(
      duration: _settled ? motion.base : Duration.zero,
      curve: motion.standard,
      alignment: Alignment.topCenter,
      child: widget.banner ?? const SizedBox(width: double.infinity),
    );
  }
}
