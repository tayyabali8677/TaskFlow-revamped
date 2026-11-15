/// State and data of the finance trends screen (S-69): the period the person
/// chose, and the trends of that period in the selected currency.
///
/// Everything is one `FinanceTrends` computed by tf_domain from the one ledger
/// snapshot the finance screens share, so each chart and the numbers beside it
/// read the same object. A ledger that failed is an error the charts show as
/// such (each chart in its own frame), never an empty chart.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/providers.dart' show todayProvider;
import '../finance_providers.dart';
import '../planning_providers.dart';

/// The period of the trends. Starts at six months on every launch.
class FinanceTrendPeriodNotifier extends Notifier<FinanceTrendPeriod> {
  @override
  FinanceTrendPeriod build() => FinanceTrendPeriod.months6;

  void set(FinanceTrendPeriod period) => state = period;
}

final financeTrendPeriodProvider =
    NotifierProvider<FinanceTrendPeriodNotifier, FinanceTrendPeriod>(
  FinanceTrendPeriodNotifier.new,
);

/// Net worth, cash flow and category trends for the period and currency.
final financeTrendsProvider = Provider.autoDispose<AsyncValue<FinanceTrends>>(
  (ref) {
    final currency = ref.watch(financeCurrencyProvider);
    final period = ref.watch(financeTrendPeriodProvider);
    final today = ref.watch(todayProvider);
    return fromLedgerSnapshot(
      ref.watch(ledgerSnapshotProvider),
      (s) => FinanceAnalytics.trends(
        s.ledger,
        currency: currency,
        period: period,
        today: today,
      ),
    );
  },
);
