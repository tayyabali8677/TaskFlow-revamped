/// A balance on screen: the number, a skeleton while it loads, or an explicit
/// "unavailable" when it could not be computed.
///
/// SI S-58: "A balance that fails to compute must never render as zero. It
/// must render as an explicit error." This widget is the one place a balance
/// is drawn from an async value, so no screen can decide otherwise.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'currency_context.dart';

class BalanceView extends StatelessWidget {
  const BalanceView({
    super.key,
    required this.balance,
    this.compact = true,
    this.style,
    this.placeholderWidth = 72,
  });

  final AsyncValue<Money> balance;
  final bool compact;
  final TextStyle? style;
  final double placeholderWidth;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    // An error wins over a stale value kept from before a failed rebuild.
    if (balance.hasError) {
      return Semantics(
        label: l10n.finBalanceUnavailable,
        excludeSemantics: true,
        child: Row(
          key: const ValueKey('balance-unavailable'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 16, color: c.dangerText),
            const SizedBox(width: TfSpacing.s2),
            Flexible(
              child: Text(
                l10n.finBalanceUnavailable,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: (style ?? theme.textTheme.bodyMedium)?.copyWith(
                  color: c.dangerText,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final value = balance.value;
    if (value == null) {
      return TfSkeleton(
        semanticLabel: l10n.commonLoading,
        child: TfSkeletonBlock(width: placeholderWidth, height: 20),
      );
    }
    return MoneyText(value, compact: compact, style: style);
  }
}
