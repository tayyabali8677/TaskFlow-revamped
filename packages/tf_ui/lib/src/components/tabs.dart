/// Tabs, F-02 item 13. `docs/design/TOKENS.md` section 16: 40px tall, 16px
/// horizontal padding, an underline indicator that slides with `motion.base`
/// (zero when motion is reduced). Overflowing tabs scroll horizontally
/// (CI-INV C-41).
library;

import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../foundation/text_measure.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

/// One tab. [count] is an optional muted figure after the label.
@immutable
final class TfTab {
  const TfTab({
    required this.label,
    this.count,
    this.enabled = true,
    this.disabledReason,
  });

  final String label;
  final String? count;
  final bool enabled;
  final String? disabledReason;
}

final class TfTabs extends StatelessWidget {
  const TfTabs({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final List<TfTab> tabs;
  final int selectedIndex;

  /// Null disables every tab.
  final ValueChanged<int>? onChanged;
  final String? semanticLabel;

  static const double _height = TfSize.l;
  static const double _indicator = 2;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final text = Theme.of(context).textTheme.labelMedium!;
    final widths = [
      for (final t in tabs)
        tfMeasureTextWidth(
              context,
              t.count == null ? t.label : '${t.label} ${t.count}',
              text,
            ) +
            TfSpacing.s5 * 2,
    ];
    final total = widths.fold<double>(0, (a, b) => a + b);
    final left = [
      for (var i = 0; i < tabs.length; i++)
        widths.take(i).fold<double>(0, (a, b) => a + b),
    ];

    return Semantics(
      container: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.borderDivider)),
        ),
        child: SizedBox(
          height: _height,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: total,
              height: _height,
              child: Stack(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Positioned(
                      left: left[i],
                      top: 0,
                      width: widths[i],
                      height: _height,
                      child: _Tab(
                        tab: tabs[i],
                        selected: i == selectedIndex,
                        enabled: onChanged != null && tabs[i].enabled,
                        onSelected: () => onChanged?.call(i),
                      ),
                    ),
                  if (selectedIndex >= 0 && selectedIndex < tabs.length)
                    AnimatedPositioned(
                      key: const ValueKey('tf-tab-indicator'),
                      duration: motion.base,
                      curve: motion.standard,
                      left: left[selectedIndex],
                      width: widths[selectedIndex],
                      bottom: 0,
                      height: _indicator,
                      child: ColoredBox(color: c.primary),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _Tab extends StatelessWidget {
  const _Tab({
    required this.tab,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final TfTab tab;
  final bool selected;
  final bool enabled;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final text = Theme.of(context).textTheme.labelMedium!;

    return tfDisabledReason(
      disabled: !enabled,
      reason: tab.disabledReason,
      child: Semantics(
        role: SemanticsRole.tab,
        selected: selected,
        enabled: enabled,
        child: TfInteractive(
          onActivate: enabled ? onSelected : null,
          builder: (context, state) {
            final color = !enabled
                ? c.textDisabled
                : selected || state.hovered
                    ? c.textPrimary
                    : c.textSecondary;
            return AnimatedContainer(
              duration: motion.fast,
              curve: motion.standard,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: state.hovered && !selected
                    ? c.surfaceSubtle.withValues(alpha: 0.6)
                    : null,
                // Inset: a spread ring would be clipped by the scroll view.
                border: state.focused
                    ? Border.all(color: c.focusRing, width: TfFocusRing.width)
                    : null,
              ),
              child: Text.rich(
                TextSpan(
                  text: tab.label,
                  style: text.copyWith(color: color),
                  children: [
                    if (tab.count != null)
                      TextSpan(
                        text: ' ${tab.count}',
                        style: text.copyWith(
                          color: enabled ? c.textMuted : c.textDisabled,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
                maxLines: 1,
                softWrap: false,
              ),
            );
          },
        ),
      ),
    );
  }
}
