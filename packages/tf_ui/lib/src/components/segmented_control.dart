/// Segmented control, F-02 item 14. `docs/design/TOKENS.md` section 16: 36px
/// tall (48 on Android), 4px outer padding, 12px segment padding, `radius.md`
/// outside and `radius.sm` inside (nested radii); the selected segment gets
/// the `color.primary` fill. When the segments do not fit the available width
/// the control scrolls horizontally instead of overflowing (CI-INV C-05).
library;

import 'package:flutter/material.dart';

import '../foundation/density_scope.dart';
import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../foundation/text_measure.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

/// One option of a [TfSegmentedControl].
@immutable
final class TfSegment<T> {
  const TfSegment({
    required this.value,
    required this.label,
    this.enabled = true,
    this.disabledReason,
  });

  final T value;
  final String label;
  final bool enabled;
  final String? disabledReason;
}

/// Two to seven mutually exclusive segments. A null [onChanged] disables the
/// whole control.
final class TfSegmentedControl<T> extends StatelessWidget {
  const TfSegmentedControl({
    required this.segments,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  }) : assert(segments.length >= 2 && segments.length <= 7);

  final List<TfSegment<T>> segments;
  final T value;
  final ValueChanged<T>? onChanged;
  final String? semanticLabel;

  static const double _outerPadding = TfSpacing.s2;
  static const double _segmentPadding = TfSpacing.s4;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.labelMedium!;
    final outerHeight = tfIsTouchPlatform(context) ? TfSize.xl : 36.0;
    // The 1px border sits inside the box, so it comes off the inner height.
    final segmentHeight = outerHeight - _outerPadding * 2 - 2;
    final widths = [
      for (final s in segments)
        tfMeasureTextWidth(context, s.label, style) + _segmentPadding * 2,
    ];
    final natural = widths.fold<double>(0, (a, b) => a + b);

    Widget segment(int i, {required bool fill}) {
      final s = segments[i];
      final tile = _Segment<T>(
        segment: s,
        selected: s.value == value,
        enabled: onChanged != null && s.enabled,
        height: segmentHeight,
        onSelected: () => onChanged?.call(s.value),
      );
      return fill ? Expanded(flex: widths[i].round(), child: tile) : tile;
    }

    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        height: outerHeight,
        padding: const EdgeInsets.all(_outerPadding),
        decoration: BoxDecoration(
          color: c.surfaceSubtle,
          borderRadius: BorderRadius.circular(TfRadius.md),
          border: Border.all(color: c.borderDivider),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The container's padding and border are already removed here.
            if (natural <= constraints.maxWidth) {
              return Row(
                children: [
                  for (var i = 0; i < segments.length; i++)
                    segment(i, fill: true)
                ],
              );
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < segments.length; i++)
                    segment(i, fill: false)
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

final class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.segment,
    required this.selected,
    required this.enabled,
    required this.height,
    required this.onSelected,
  });

  final TfSegment<T> segment;
  final bool selected;
  final bool enabled;
  final double height;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final text = Theme.of(context).textTheme.labelMedium!;

    return tfDisabledReason(
      disabled: !enabled,
      reason: segment.disabledReason,
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        enabled: enabled,
        child: TfInteractive(
          onActivate: enabled ? onSelected : null,
          builder: (context, state) {
            final fill = selected
                ? c.primary
                : state.pressed
                    ? c.borderDivider
                    : state.hovered
                        ? c.surface
                        : Colors.transparent;
            final label = !enabled
                ? c.textDisabled
                : selected
                    ? c.onPrimary
                    : c.textPrimary;
            return AnimatedContainer(
              duration: motion.fast,
              curve: motion.standard,
              height: height,
              padding: const EdgeInsets.symmetric(
                horizontal: TfSegmentedControl._segmentPadding,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(TfRadius.sm),
                boxShadow: tfFocusRing(c, focused: state.focused),
              ),
              child: Text(
                segment.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: text.copyWith(color: label),
              ),
            );
          },
        ),
      ),
    );
  }
}
