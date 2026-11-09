/// Navigation items, F-02 items 16, 17 and 18 (top, sidebar, bottom).
/// `docs/design/TOKENS.md` section 16: a 40px row (48 on Android), 12px
/// horizontal padding, `radius.md`; the bottom item is 56px high. The active
/// item is a filled pill with copper icon and label, and its icon switches
/// from outline to filled (section 18.3). A count is quiet muted text, never a
/// red badge (`docs/design/README.md`).
library;

import 'package:flutter/material.dart';

import '../foundation/density_scope.dart';
import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'badge.dart';
import 'tooltip.dart';

/// The icon for a shell destination, outline when idle and filled when
/// active (section 18.3).
final class TfNavDestinationIcon extends StatelessWidget {
  const TfNavDestinationIcon({
    required this.destination,
    this.active = false,
    this.size = TfIcons.standard,
    this.color,
    super.key,
  });

  final TfDestination destination;
  final bool active;
  final double size;
  final Color? color;

  static IconData iconOf(TfDestination destination) =>
      TfIcons.destination[destination]!;

  @override
  Widget build(BuildContext context) => Icon(
        iconOf(destination),
        size: size,
        color: color,
        fill: active ? TfIcons.activeFill : TfIcons.defaultFill,
        weight: active ? TfIcons.activeWeight : TfIcons.defaultWeight,
      );
}

enum _TfNavKind { top, sidebar, bottom }

/// Which surface a navigation item sits on.
enum TfNavTone {
  /// The theme's own surfaces.
  standard,

  /// The fixed navy sidebar (`TfSidebarColors`). A [TfNavItem.sidebar.count]
  /// is not supported on navy.
  onNavy,
}

final class TfNavItem extends StatelessWidget {
  /// An item in a top navigation row.
  const TfNavItem.top({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.disabledReason,
    this.focusNode,
    this.skipTraversal = false,
    super.key,
  })  : _kind = _TfNavKind.top,
        count = null,
        countSemanticLabel = null,
        collapsed = false,
        tone = TfNavTone.standard,
        showBadgeDot = false,
        badgeSemanticLabel = null;

  /// A sidebar row. [collapsed] shows the icon alone, with [label] as its
  /// tooltip and accessible name. [count] is shown as muted text.
  const TfNavItem.sidebar({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.count,
    this.countSemanticLabel,
    this.collapsed = false,
    this.tone = TfNavTone.standard,
    this.disabledReason,
    this.focusNode,
    this.skipTraversal = false,
    super.key,
  })  : _kind = _TfNavKind.sidebar,
        showBadgeDot = false,
        badgeSemanticLabel = null;

  /// A bottom navigation item: icon over label, 56px high. With
  /// [showBadgeDot], a small dot named by [badgeSemanticLabel] marks it.
  const TfNavItem.bottom({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.showBadgeDot = false,
    this.badgeSemanticLabel,
    this.disabledReason,
    this.focusNode,
    this.skipTraversal = false,
    super.key,
  })  : _kind = _TfNavKind.bottom,
        count = null,
        countSemanticLabel = null,
        collapsed = false,
        tone = TfNavTone.standard,
        assert(!showBadgeDot || badgeSemanticLabel != null);

  /// Height of a bottom navigation item.
  static const double bottomHeight = TfSize.xxl;

  final _TfNavKind _kind;
  final IconData icon;
  final String label;
  final bool selected;

  /// Null disables the item.
  final VoidCallback? onPressed;
  final int? count;
  final String? countSemanticLabel;
  final bool collapsed;
  final TfNavTone tone;
  bool get _navy => tone == TfNavTone.onNavy;
  final bool showBadgeDot;
  final String? badgeSemanticLabel;
  final String? disabledReason;
  final FocusNode? focusNode;

  /// Leaves the item out of Tab traversal while keeping it focusable from
  /// code (roving focus: a group of items is one Tab stop).
  final bool skipTraversal;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final item = Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      label: collapsed ? label : null,
      child: TfInteractive(
        focusNode: focusNode,
        skipTraversal: skipTraversal,
        onActivate: onPressed,
        builder: (context, state) => switch (_kind) {
          _TfNavKind.bottom => _buildBottom(context, state),
          _ => _buildRow(context, state),
        },
      ),
    );
    final wrapped = collapsed && _kind == _TfNavKind.sidebar
        ? TfTooltip(message: label, child: item)
        : item;
    return tfDisabledReason(
      disabled: disabled,
      reason: disabledReason,
      child: wrapped,
    );
  }

  Widget _iconWidget(TfColorSet c, TfInteractionState state) {
    final color = _navy
        ? (state.disabled
            ? TfSidebarColors.textDisabled
            : selected
                ? TfSidebarColors.textActive
                : TfSidebarColors.text)
        : state.disabled
            ? c.textDisabled
            : selected
                ? c.copperFill
                : c.textSecondary;
    return Icon(
      icon,
      size: TfIcons.standard,
      color: color,
      fill: selected ? TfIcons.activeFill : TfIcons.defaultFill,
      weight: selected ? TfIcons.activeWeight : TfIcons.defaultWeight,
    );
  }

  Color _pill(TfColorSet c, TfInteractionState state) {
    if (_navy) {
      if (selected || state.pressed) return TfSidebarColors.pillActive;
      if (state.hovered) return TfSidebarColors.pillHover;
      return Colors.transparent;
    }
    if (selected) return c.surfaceSubtle;
    if (state.pressed) return c.surfaceSubtle;
    if (state.hovered) return c.surfaceSubtle.withValues(alpha: 0.6);
    return Colors.transparent;
  }

  Color _textColor(TfColorSet c, TfInteractionState state) => _navy
      ? (state.disabled
          ? TfSidebarColors.textDisabled
          : selected
              ? TfSidebarColors.textActive
              : TfSidebarColors.text)
      : state.disabled
          ? c.textDisabled
          : selected
              ? c.copperText
              : c.textPrimary;

  Widget _buildRow(BuildContext context, TfInteractionState state) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final height = TfDensityScope.controlHeight(context);
    final text = Theme.of(context).textTheme.labelLarge!;

    return AnimatedContainer(
      duration: motion.fast,
      curve: motion.standard,
      height: height,
      width: collapsed ? height : null,
      padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : TfSpacing.s4),
      alignment:
          collapsed ? Alignment.center : AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        color: _pill(c, state),
        borderRadius: BorderRadius.circular(TfRadius.md),
        boxShadow: _navy
            ? (state.focused
                ? const [
                    BoxShadow(
                      color: TfSidebarColors.focusRing,
                      spreadRadius: TfFocusRing.width,
                    ),
                  ]
                : null)
            : tfFocusRing(c, focused: state.focused),
      ),
      child: collapsed
          ? _iconWidget(c, state)
          : Row(
              children: [
                _iconWidget(c, state),
                const SizedBox(width: TfSpacing.s4),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.copyWith(color: _textColor(c, state)),
                  ),
                ),
                if (count != null && count! > 0) ...[
                  const SizedBox(width: TfSpacing.s3),
                  TfCount(
                    count: count!,
                    semanticLabel: countSemanticLabel,
                    color: _navy ? TfSidebarColors.textMuted : null,
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildBottom(BuildContext context, TfInteractionState state) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final text = Theme.of(context)
        .textTheme
        .labelLarge!
        .copyWith(fontSize: 12, height: 1.2, color: _textColor(c, state));

    return AnimatedContainer(
      duration: motion.fast,
      curve: motion.standard,
      height: bottomHeight,
      constraints: const BoxConstraints(minWidth: TfTouchTarget.android),
      padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s2),
      decoration: BoxDecoration(
        color: state.hovered && !selected
            ? c.surfaceSubtle.withValues(alpha: 0.6)
            : null,
        borderRadius: BorderRadius.circular(TfRadius.md),
        boxShadow: tfFocusRing(c, focused: state.focused),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The active indicator: a short copper bar at the top edge.
          Positioned(
            top: 0,
            child: AnimatedContainer(
              key: const ValueKey('tf-nav-indicator'),
              duration: motion.base,
              curve: motion.standard,
              width: selected ? 24 : 0,
              height: 2,
              decoration: BoxDecoration(
                color: c.copperFill,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _iconWidget(c, state),
                  if (showBadgeDot)
                    PositionedDirectional(
                      end: -2,
                      top: 0,
                      child: TfBadge.dot(semanticLabel: badgeSemanticLabel!),
                    ),
                ],
              ),
              const SizedBox(height: TfSpacing.s1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
