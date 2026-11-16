/// Shared setup of the finance widget tests: a screen mounted on an in-memory
/// database with the real repositories, a memory file store (no disk), and a
/// seeder for accounts, categories and ledger rows.
///
/// Every `h.write(...)` should hold ONE database write (the live streams
/// re-read after each one); `FinanceSeed` writes go through the repositories
/// at the fixed test clock.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderContainer;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

/// Writes finance fixtures through the real repositories.
class FinanceSeed {
  FinanceSeed(this.container);

  /// A seeder for a mounted test: `FinanceSeed(h.container)`.
  final ProviderContainer container;

  AccountRepository get accounts => container.read(accountRepositoryProvider);
  FinanceCategoryRepository get categories =>
      container.read(financeCategoryRepositoryProvider);
  TransactionRepository get transactions =>
      container.read(transactionRepositoryProvider);
  TransferRepository get transfers =>
      container.read(transferRepositoryProvider);

  LocalDate day(int fromToday) => testToday.addDays(fromToday);

  Future<AccountRow> account(
    String name, {
    int opening = 0,
    Currency currency = Currency.pkr,
    String kind = 'cash',
  }) =>
      accounts.create(
        name: name,
        kind: kind,
        openingBalance: Money(opening, currency),
      );

  Future<FinanceCategoryRow> category(String name, {String kind = 'expense'}) =>
      categories.create(name: name, kind: kind);

  Future<TransactionRow> expense(
    AccountRow account,
    int minor, {
    int daysAgo = 0,
    String? description,
    FinanceCategoryRow? category,
  }) =>
      transactions.create(
        accountId: account.id,
        type: EntryType.expense,
        amount: Money(minor, account.currency),
        date: day(-daysAgo),
        description: description,
        categoryId: category?.id,
      );

  Future<TransactionRow> income(
    AccountRow account,
    int minor, {
    int daysAgo = 0,
    String? description,
    FinanceCategoryRow? category,
  }) =>
      transactions.create(
        accountId: account.id,
        type: EntryType.income,
        amount: Money(minor, account.currency),
        date: day(-daysAgo),
        description: description,
        categoryId: category?.id,
      );
}

/// Mounts [home] with finance data. [seed] runs before the first frame.
Future<AppHarness> openFinance(
  WidgetTester tester,
  Widget home, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(FinanceSeed seed)? seed,
  List<Override> overrides = const [],
  bool settle = true,
  MemoryFileStore? fileStore,
  LocalDate? today,
}) async {
  _recordFrameworkErrors();
  final harness = await pumpApp(
    tester,
    home: home,
    today: today,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: [
      fileStoreProvider.overrideWith(
        (ref) async => fileStore ?? MemoryFileStore(),
      ),
      ...overrides,
    ],
    seed: seed == null ? null : (s) => seed(FinanceSeed(s.container)),
  );
  for (var i = 0; i < 6; i++) {
    await harness.settle();
    // A skeleton animates forever: a test that looks at loading does not settle.
    if (settle) await tester.pumpAndSettle();
  }
  return harness;
}

/// Unmounts live streams (Drift keeps timers while a stream is listened to).
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

/// Every text on screen, for "no zero was invented" assertions.
Iterable<String> allTexts(WidgetTester tester) => [
      for (final w in tester.widgetList<Text>(find.byType(Text)))
        if (w.data != null) w.data!,
    ];

/// A widget that speaks exactly [label] (the exact figure of a `MoneyText`,
/// which draws a compact one).
Finder spoken(String label) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == label,
      description: 'speaks "$label"',
    );

final List<String> _frameworkErrors = [];

/// Keeps the full text of every framework error: an overflow names the widget
/// that caused it, while `takeException` only gives the one-line summary.
void _recordFrameworkErrors() {
  _frameworkErrors.clear();
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    _frameworkErrors.add(details.toString());
    previous?.call(details);
  };
  addTearDown(() => FlutterError.onError = previous);
}

/// Fails with the full diagnostics of a framework error, if one happened.
void expectNoFrameworkError(WidgetTester tester) {
  final error = tester.takeException();
  if (error == null) return;
  fail('framework error: $error\n${_frameworkErrors.join('\n---\n')}');
}
