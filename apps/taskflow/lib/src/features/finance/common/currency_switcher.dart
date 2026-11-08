/// Picks the currency a finance screen shows, when the person holds more than
/// one. With one currency there is nothing to pick and nothing is drawn.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../currency_context.dart';
import '../finance_providers.dart';
import '../planning_providers.dart';

class CurrencySwitcher extends ConsumerWidget {
  const CurrencySwitcher({super.key, required this.semanticLabel});

  /// Spoken name of the control ("Currency").
  final String semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(financeAccountsProvider).value ?? const [];
    final held = currenciesOf(accounts);
    if (held.length < 2) return const SizedBox.shrink();
    return TfSegmentedControl(
      semanticLabel: semanticLabel,
      value: ref.watch(financeCurrencyProvider),
      segments: [
        for (final c in held) TfSegment(value: c, label: c.code),
      ],
      onChanged: (c) => ref.read(selectedCurrencyProvider.notifier).select(c),
    );
  }
}
