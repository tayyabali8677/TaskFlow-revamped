/// Which currency a finance screen shows, and how money is written.
///
/// There is no conversion between currencies (decision D-17): totals and net
/// worth are per currency, and the person picks the one on screen. The choice
/// is a device preference, never part of the data.
///
/// Amounts are `Money` (integer minor units) everywhere. Display goes through
/// [MoneyText]: tight figures (totals, tiles) use `formatCompact`, exact
/// figures (a transaction, a form, a preview) use `format`, and the spoken
/// label is always the exact figure.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/data_providers.dart' show preferenceStoreProvider;
import '../../di/providers.dart';
import '../../l10n/format_scope.dart';

/// The currency every new account starts in until the person says otherwise.
const Currency defaultFinanceCurrency = Currency.pkr;

/// Device preference key of the selected currency.
const String selectedCurrencyKey = 'view.finance.currency';

/// The currency the finance screens show. Starts as PKR (D-17), then follows
/// the saved choice. Reading or writing the preference can fail; the screen
/// still works with the in-memory choice.
class SelectedCurrencyNotifier extends Notifier<Currency> {
  bool _touched = false;

  @override
  Currency build() {
    unawaited(_load());
    return defaultFinanceCurrency;
  }

  Future<void> _load() async {
    try {
      final store = await ref.read(preferenceStoreProvider.future);
      final saved = await store.get(selectedCurrencyKey);
      if (saved == null || _touched || !ref.mounted) return;
      state = Currency.byCode(saved);
    } on Object {
      // A preference is a convenience: keep the default.
    }
  }

  Future<void> select(Currency currency) async {
    _touched = true;
    state = currency;
    try {
      final store = await ref.read(preferenceStoreProvider.future);
      await store.set(selectedCurrencyKey, currency.code);
    } on Object {
      // Not saved: it applies until the app closes.
    }
  }
}

final selectedCurrencyProvider =
    NotifierProvider<SelectedCurrencyNotifier, Currency>(
  SelectedCurrencyNotifier.new,
);

/// The month a finance screen looks at, as the first day of that month. Starts
/// at the current month on every launch (a stale month from last week would be
/// a surprise).
class SelectedMonthNotifier extends Notifier<LocalDate> {
  @override
  LocalDate build() {
    final today = ref.read(todayProvider);
    return LocalDate(today.year, today.month, 1);
  }

  void select(LocalDate anyDayOfMonth) =>
      state = LocalDate(anyDayOfMonth.year, anyDayOfMonth.month, 1);
}

final selectedMonthProvider =
    NotifierProvider<SelectedMonthNotifier, LocalDate>(
  SelectedMonthNotifier.new,
);

/// The text of [money] for [compact] or exact display.
///
/// Without [format] (or in English with Western digits, where `Money.format`
/// already reads right) this is the domain's own text; otherwise the exact
/// figure follows the language's separators, symbol position and digits
/// (`TfLocaleFormat.formatMoney`, P9-L4) and the compact one takes its digits.
String moneyLabel(
  Money money, {
  bool compact = false,
  TfLocaleFormat? format,
}) {
  final plain = format == null ||
      (format.locale.lang == TfLang.en && !format.nativeDigits);
  if (plain) return compact ? money.formatCompact() : money.format();
  return compact
      ? format.digits(money.formatCompact())
      : format.formatMoney(money);
}

/// An amount as text: tabular figures, the exact figure spoken, and a tooltip
/// free layout that never wraps mid-figure.
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.money, {
    super.key,
    this.compact = false,
    this.style,
    this.color,
    this.signed = false,
    this.strike = false,
  });

  final Money money;

  /// `formatCompact` (1.2M) instead of the exact figure. The spoken label is
  /// exact either way.
  final bool compact;
  final TextStyle? style;
  final Color? color;

  /// Writes a leading plus on a positive amount (a net figure).
  final bool signed;

  /// Struck through: a row that no longer counts (history view).
  final bool strike;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyMedium!;
    final format = TfFormatScope.of(context);
    final shown = moneyLabel(money, compact: compact, format: format);
    final text = signed && money.isPositive ? '+$shown' : shown;
    return Semantics(
      label: moneyLabel(money, format: format),
      excludeSemantics: true,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: base.copyWith(
          color: color,
          fontFeatures: const [FontFeature.tabularFigures()],
          decoration: strike ? TextDecoration.lineThrough : null,
        ),
      ),
    );
  }
}
