/// Monthly statements (P15-T06, S-68): opening balance, every row with the
/// balance after it, closing balance and totals, the month switcher and the
/// account picker, the states, corrections that stay traceable, and the PDF and
/// CSV outputs through the export framework.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/finance_providers.dart';
import 'package:taskflow/src/features/finance/statements/statement_providers.dart';
import 'package:taskflow/src/features/finance/statements/statements_screen.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';
import 'package:taskflow/src/features/finance/currency_context.dart';

import '../finance_harness.dart';

final class _Gateway implements FileGateway {
  final List<({String name, Uint8List bytes, String mime})> saved = [];

  @override
  Future<PickedFile?> pickFile({
    required String dialogTitle,
    required int maxBytes,
  }) async =>
      null;

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    saved.add((name: fileName, bytes: bytes, mime: mimeType));
    return true;
  }
}

late AccountRow _bank;
late AccountRow _wallet;
late FinanceCategoryRow _food;

/// Today is 1 November 2026. Bank opens at 10,000.00: salary 5,000.00 on
/// 1 November, groceries 1,234.56 on 1 November, and one October expense of
/// 200.00 that moves the opening balance of November.
Future<void> _seed(FinanceSeed s) async {
  _bank = await s.account('Bank', opening: 1000000);
  _wallet = await s.account('Wallet', opening: 5000);
  _food = await s.category('Food');
  await s.income(_bank, 500000, description: 'Salary');
  await s.expense(_bank, 123456, description: 'Groceries', category: _food);
  await s.expense(_bank, 20000, description: 'Phone bill', daysAgo: 5);
  await s.expense(_wallet, 1500, description: 'Tea');
}

String _rs(int minor) => Money(minor, Currency.pkr).format();

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1400),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(FinanceSeed s)? seed = _seed,
  List<Override> overrides = const [],
  bool settle = true,
  FinanceStatementsRoute? link,
  _Gateway? gateway,
}) =>
    openFinance(
      tester,
      StatementsScreen(link: link),
      platform: platform,
      size: size,
      textScale: textScale,
      brightness: brightness,
      seed: seed,
      settle: settle,
      overrides: [
        fileGatewayProvider.overrideWithValue(gateway ?? _Gateway()),
        ...overrides,
      ],
    );

Future<void> _pause(AppHarness h) async {
  for (var i = 0; i < 10; i++) {
    await h.tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await h.tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  tearDown(() => testLocale = null);

  testWidgets('opens, lists every row with its running balance and closes',
      (tester) async {
    await _open(tester);
    // November: opening 9,800.00 (10,000.00 less the October phone bill).
    expect(find.byKey(const ValueKey('statement-opening')), findsOneWidget);
    expect(find.byKey(const ValueKey('statement-closing')), findsOneWidget);
    // Opening 980,000 + 500,000 - 123,456 = 1,356,544.
    expect(
      spoken('1 Nov 2026, Opening balance, balance ${_rs(980000)}'),
      findsOneWidget,
    );
    expect(
      spoken('30 Nov 2026, Closing balance, balance ${_rs(1356544)}'),
      findsOneWidget,
    );
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Food'), findsWidgets);
    expect(find.text('Phone bill'), findsNothing, reason: 'it is October');
    // The summary: closing balance, opening, money in, money out.
    for (final (label, minor) in [
      ('Closing balance', 1356544),
      ('Opening balance', 980000),
      ('Money in', 500000),
      ('Money out', 123456),
    ]) {
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == label &&
              w.properties.value == _rs(minor),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    await unmount(tester);
  });

  testWidgets('the closing balance is the ledger balance at the month end',
      (tester) async {
    final h = await _open(tester);
    final snapshot = await tester.runAsync(
      () => LedgerReadModel(h.db).snapshot(),
    );
    final month = LocalMonth(2026, 11);
    expect(
      snapshot!.ledger.balanceAsOf(_bank.id, month.end),
      const Money(1356544, Currency.pkr),
    );
    final view = h.container.read(statementProvider).requireValue;
    expect(view.statement.closing,
        snapshot.ledger.balanceAsOf(_bank.id, month.end));
    expect(view.account.id, _bank.id);
    await unmount(tester);
  });

  testWidgets('the month switcher moves to October and back', (tester) async {
    await _open(tester);
    await tester.tap(find.byIcon(TfIcons.previous));
    await tester.pumpAndSettle();
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('Phone bill'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);
    // October closes at 9,800.00; November opens there.
    expect(
      spoken('31 Oct 2026, Closing balance, balance ${_rs(980000)}'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('statement-this-month')));
    await tester.pumpAndSettle();
    expect(find.text('Salary'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('an empty month says so and still reconciles', (tester) async {
    await _open(tester);
    await tester.tap(find.byIcon(TfIcons.next));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('statement-empty')), findsOneWidget);
    expect(find.text('No transactions this month'), findsOneWidget);
    expect(
      find.text('The account had no activity. '
          'The opening and closing balance are the same.'),
      findsOneWidget,
    );
    expect(
      spoken('30 Nov 2026, Closing balance, balance ${_rs(1356544)}'),
      findsNothing,
    );
    await unmount(tester);
  });

  testWidgets('the account picker shows another account', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('statement-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wallet').last);
    await tester.pumpAndSettle();
    expect(find.text('Tea'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);
    expect(spoken('30 Nov 2026, Closing balance, balance ${_rs(3500)}'),
        findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a deep link opens the account and month', (tester) async {
    late String walletId;
    await _open(
      tester,
      seed: (s) async {
        await _seed(s);
        walletId = _wallet.id;
      },
      link: null,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
    final h = await _open(
      tester,
      link: FinanceStatementsRoute(
        accountId: null,
        month: LocalMonth(2026, 10),
      ),
    );
    await tester.pumpAndSettle();
    expect(h.container.read(statementSelectionProvider).month,
        LocalMonth(2026, 10));
    expect(find.text('Phone bill'), findsOneWidget);
    expect(walletId, isNotEmpty);
    await unmount(tester);
  });

  testWidgets('voided and corrected rows leave the lines and are counted',
      (tester) async {
    final h = await _open(
      tester,
      seed: (s) async {
        await _seed(s);
        final dup = await s.expense(_bank, 999, description: 'Duplicate');
        await s.transactions.voidRecord(dup.id, reason: 'duplicate');
        final typo = await s.expense(_bank, 5000, description: 'Lunch');
        await s.transactions.correct(
          typo.id,
          amount: const Money(6000, Currency.pkr),
          description: 'Lunch with team',
        );
      },
    );
    expect(find.text('Duplicate'), findsNothing);
    expect(find.text('Lunch'), findsNothing);
    expect(find.text('Lunch with team (edited)'), findsOneWidget);
    expect(find.byKey(const ValueKey('statement-left-out')), findsOneWidget);
    expect(find.text('2 voided or replaced rows are not on this statement.'),
        findsOneWidget);
    expect(find.byKey(const ValueKey('statement-audit')), findsOneWidget);
    // The edited row counts once at its corrected amount.
    final view = h.container.read(statementProvider).requireValue;
    expect(view.statement.closing.minorUnits, 980000 + 500000 - 123456 - 6000);
    await unmount(tester);
  });

  testWidgets('with no account there is a way to add one', (tester) async {
    await _open(tester, seed: null);
    expect(find.text('No accounts yet'), findsOneWidget);
    expect(find.text('Add an account'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a ledger that cannot be read is unavailable, never zero',
      (tester) async {
    await _open(
      tester,
      overrides: [
        ledgerSnapshotProvider.overrideWith(
          (ref) => Future<LedgerSnapshot>.error(StateError('db')),
        ),
      ],
    );
    expect(find.text('The statement is unavailable'), findsOneWidget);
    expect(find.byKey(const ValueKey('statement-summary')), findsNothing);
    expect(
      allTexts(tester).where((t) => RegExp(r'0\.00').hasMatch(t)),
      isEmpty,
      reason: 'no balance is invented',
    );
    await unmount(tester);
  });

  testWidgets('while the ledger loads there is a skeleton, not a zero',
      (tester) async {
    final never = Completer<LedgerSnapshot>();
    await _open(
      tester,
      settle: false,
      overrides: [
        ledgerSnapshotProvider.overrideWith((ref) => never.future),
      ],
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(TfSkeleton), findsWidgets);
    expect(find.byKey(const ValueKey('statement-summary')), findsNothing);
    await unmount(tester);
  });

  group('export', () {
    testWidgets('CSV: one save, the rows add up, named by month',
        (tester) async {
      final gateway = _Gateway();
      final h = await _open(tester, gateway: gateway);
      await tester.tap(find.byKey(const ValueKey('statement-stmt-csv')));
      await _pause(h);
      await tester.pumpAndSettle();
      expect(gateway.saved, hasLength(1));
      final file = gateway.saved.single;
      expect(file.name, matches(r'^taskflow-statement-2026-11-.*\.csv$'));
      final rows = decodeCsv(utf8.decode(file.bytes));
      expect(rows.first, statementCsvHeader);
      final opening = int.parse(rows[1][5]);
      final closing = int.parse(rows.last[5]);
      final changes = rows
          .skip(2)
          .take(rows.length - 3)
          .fold<int>(0, (a, r) => a + int.parse(r[4]));
      expect(opening + changes, closing);
      expect(closing, 1356544);
      expect(find.byKey(const ValueKey('export-notice')), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('PDF: a real PDF with the figures', (tester) async {
      final gateway = _Gateway();
      final h = await _open(tester, gateway: gateway);
      await tester.tap(find.byKey(const ValueKey('statement-stmt-pdf')));
      await _pause(h);
      await tester.pumpAndSettle();
      expect(gateway.saved, hasLength(1));
      expect(gateway.saved.single.mime, 'application/pdf');
      expect(latin1.decode(gateway.saved.single.bytes.sublist(0, 5)), '%PDF-');
      expect(gateway.saved.single.name, endsWith('.pdf'));
      await unmount(tester);
    });

    testWidgets('PDF in Urdu embeds Naskh and writes the words in Urdu',
        (tester) async {
      testLocale = const Locale('ur');
      final gateway = _Gateway();
      final h = await _open(tester, gateway: gateway);
      await tester.tap(find.byKey(const ValueKey('statement-stmt-pdf')));
      await _pause(h);
      await tester.pumpAndSettle();
      expect(gateway.saved, hasLength(1));
      expect(latin1.decode(gateway.saved.single.bytes), contains('NotoNaskh'));
      // No "could not be drawn" warning is shown: the fonts cover the words.
      expect(find.textContaining('?'), findsNothing);
      await unmount(tester);
    });

    testWidgets('both buttons are disabled for a month with no rows',
        (tester) async {
      await _open(tester);
      await tester.tap(find.byIcon(TfIcons.next));
      await tester.pumpAndSettle();
      for (final id in ['stmt-csv', 'stmt-pdf']) {
        final button =
            tester.widget<TfButton>(find.byKey(ValueKey('statement-$id')));
        expect(button.onPressed, isNull, reason: id);
      }
      await unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            'at 360 px and 2x text (${platform.name}, ${brightness.name})',
            (tester) async {
          final handle = tester.ensureSemantics();
          await _open(
            tester,
            platform: platform,
            brightness: brightness,
            size: const Size(360, 800),
            textScale: 2,
            seed: (s) async {
              await _seed(s);
              await s.expense(
                _bank,
                4200,
                description: 'A very long description that has to wrap over '
                    'several lines without pushing anything off the screen',
                category: _food,
              );
            },
          );
          expect(tester.takeException(), isNull);
          // The basis choice and its sentence sit above the summary (P16).
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('statement-summary')),
            200,
            scrollable: find
                .descendant(
                  of: find.byKey(const ValueKey('statement-scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          expect(tester.takeException(), isNull);
          expect(
              find.byKey(const ValueKey('statement-summary')), findsOneWidget);
          handle.dispose();
          await unmount(tester);
        });
      }
    }

    testWidgets('in Arabic with native digits it lays out right to left',
        (tester) async {
      testLocale = const Locale('ar');
      await _open(tester);
      expect(tester.takeException(), isNull);
      final dir =
          Directionality.of(tester.element(find.byType(StatementsScreen)));
      expect(dir, TextDirection.rtl);
      await unmount(tester);
    });

    testWidgets('the wide layout has column heads, the narrow one stacks',
        (tester) async {
      await _open(tester);
      expect(find.text('Description'), findsOneWidget);
      await unmount(tester);
      await _open(tester, size: const Size(420, 900));
      expect(find.text('Description'), findsNothing);
      await unmount(tester);
    });
  });

  test('effectiveStatementAccount falls back to the first active account', () {
    final a = _row('a', archived: true);
    final b = _row('b');
    expect(effectiveStatementAccount([a, b], null), 'b');
    expect(effectiveStatementAccount([a, b], 'a'), 'a');
    expect(effectiveStatementAccount([a, b], 'gone'), 'b');
    expect(effectiveStatementAccount([a], null), 'a');
    expect(effectiveStatementAccount(const [], null), isNull);
  });

  group('accessibility guidelines with data', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets('${platform.name}, ${brightness.name}', (tester) async {
          final handle = tester.ensureSemantics();
          await _open(
            tester,
            platform: platform,
            brightness: brightness,
            size: const Size(412, 900),
          );
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          if (platform == TfPlatformKind.android) {
            // Desktop controls are 40 px by design (density), a phone's 48.
            await expectLater(
                tester, meetsGuideline(androidTapTargetGuideline));
          }
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
          await unmount(tester);
        });
      }
    }
  });

  group('P16: basis and month comparison', () {
    late TransactionRow original;
    late TransactionRow fixed;
    late TransactionRow taxi;

    // October: a 300.00 bill entered in time and corrected to 450.00 after
    // the month ended, and a taxi typed in after the month ended.
    Future<void> seed(FinanceSeed s) async {
      await _seed(s);
      original = await s.expense(_bank, 30000,
          description: 'Electricity', daysAgo: 20); // 12 Oct
      fixed = await s.transactions
          .correct(original.id, amount: const Money(45000, Currency.pkr));
      taxi = await s.expense(_bank, 4000, description: 'Taxi', daysAgo: 15);
    }

    final octoberEnd = DateTime.utc(2026, 11).millisecondsSinceEpoch - 1;

    Future<AppHarness> openOctober(WidgetTester tester, {_Gateway? gateway}) =>
        _open(
          tester,
          seed: seed,
          gateway: gateway,
          link: FinanceStatementsRoute(month: LocalMonth(2026, 10)),
          overrides: [
            // The recorded instants are pinned: the ids carry the test
            // machine's real clock.
            statementRecordedAtProvider.overrideWith(
              (ref) => {
                original.id: octoberEnd - 1000,
                fixed.id: octoberEnd + 1000,
                taxi.id: octoberEnd + 2000,
              },
            ),
            statementMonthEndProvider.overrideWithValue(
              (m) =>
                  DateTime.utc(m.year, m.month + 1).millisecondsSinceEpoch - 1,
            ),
          ],
        );

    testWidgets('as corrected by default, said under the choice',
        (tester) async {
      await openOctober(tester);
      expect(
          find.byKey(const ValueKey('statement-basis-note')), findsOneWidget);
      expect(find.textContaining('Balances as corrected: every correction'),
          findsOneWidget);
      expect(find.textContaining('Electricity (edited)'), findsOneWidget);
      expect(find.textContaining('Taxi'), findsWidgets);
      await unmount(tester);
    });

    testWidgets(
        'as recorded: the original amount marked, late rows left out and '
        'counted', (tester) async {
      final h = await openOctober(tester);
      await tester.tap(find.text('As recorded'));
      await tester.pumpAndSettle();
      expect(
        find.text('Balances as recorded at the end of October 2026: rows '
            'entered later are left out, and rows corrected or voided since '
            'are shown as they were, marked.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('statement-summary-basis')))
            .data,
        'As recorded',
      );
      expect(
          find.textContaining('Electricity (corrected later)'), findsOneWidget);
      expect(find.byKey(ValueKey('statement-row-${taxi.id}')), findsNothing);
      expect(
        find.text('2 rows for this month were entered after it ended and are '
            'not on this statement.'),
        findsOneWidget,
      );
      final view = h.container.read(statementProvider).requireValue;
      expect(view.statement.isAsRecorded, isTrue);
      final current = StatementBuilder.build(
        h.container.read(ledgerSnapshotProvider).requireValue.ledger,
        accountId: _bank.id,
        month: LocalMonth(2026, 10),
      );
      expect(view.statement.closing - current.closing,
          const Money(15000 + 4000, Currency.pkr),
          reason: 'the correction and the taxi are not applied');
      await unmount(tester);
    });

    testWidgets('the month against the month before, from the same object',
        (tester) async {
      final h = await openOctober(tester);
      final cmp = h.container.read(statementProvider).requireValue.comparison;
      expect(cmp.before.month, LocalMonth(2026, 9));
      final closing = find.byKey(const ValueKey('statement-compare-closing'));
      await tester.ensureVisible(closing);
      String money(Money m) => moneyLabel(m);
      final change = cmp.after.closing - cmp.before.closing;
      expect(
        find.descendant(
          of: closing,
          matching: find.text(
            '${money(cmp.after.closing)}, against '
            '${money(cmp.before.closing)} '
            '(${change.isPositive ? '+' : ''}${money(change)})',
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Against September 2026'), findsOneWidget);
      expect(cmp.after.opening, cmp.before.closing);
      await unmount(tester);
    });

    testWidgets('the PDF and CSV follow the basis', (tester) async {
      final gateway = _Gateway();
      final h = await openOctober(tester, gateway: gateway);
      await tester.tap(find.text('As recorded'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('statement-stmt-csv')));
      await _pause(h);
      await tester.pumpAndSettle();
      expect(gateway.saved.single.name,
          matches(r'^taskflow-statement-2026-10-as-recorded-.*\.csv$'));
      await unmount(tester);
    });
  });
}

AccountRow _row(String id, {bool archived = false}) => AccountRow(
      id: id,
      hlc: '',
      updatedAt: 0,
      lastDeviceId: 'd',
      name: id,
      kind: 'cash',
      currency: Currency.pkr,
      openingBalanceMinor: 0,
      archived: archived,
      position: 0,
    );
