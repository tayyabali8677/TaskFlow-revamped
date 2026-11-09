/// What the game does by itself once a day: the login reward, the hard-mode
/// sweep and the season-end celebration, each once and never twice.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/features/progression/progression_lifecycle.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

void main() {
  late List<CelebrationEvent> celebrated;

  ProgressionDaily daily(AppHarness h) => ProgressionDaily(
        awarder: h.container.read(rpgAwarderProvider),
        awards: h.container.read(rpgAwardRepositoryProvider),
        preferences: h.container.read(localPreferencesProvider),
        celebrate: celebrated.addAll,
        rankLabel: (r) => r.label,
      );

  setUp(() => celebrated = []);

  AwardRecord record(String id, LocalDate on, int xp) => AwardRecord(
        kind: AwardKind.taskComplete,
        sourceKind: 'task',
        sourceId: id,
        occurredOn: on,
        occurredAtMs: 1000 + on.toString().length,
        xp: xp,
      );

  testWidgets('the login reward is paid once a day', (tester) async {
    final h = await pumpApp(tester, home: const SizedBox());
    await h.write(() => daily(h).run(testToday));
    await h.write(() => daily(h).run(testToday));
    final ledger = await h
        .write(() => h.container.read(rpgAwardRepositoryProvider).ledger());
    expect(ledger.countEffective(AwardKind.dailyLogin), 1);
    await h.dispose();
  });

  testWidgets('the hard-mode sweep costs a life per idle day, once each',
      (tester) async {
    final h = await pumpApp(tester, home: const SizedBox());
    final awarder = h.container.read(rpgAwarderProvider);
    // Hard mode was switched on four days ago and nothing happened since.
    final fourAgo = DateTime(2026, 10, 28, 9);
    final early = RpgAwarderAt(h, fourAgo);
    await h.write(early.switchOn);
    await h.write(awarder.sweepHardMode);
    await h.write(awarder.sweepHardMode);
    final ledger = await h
        .write(() => h.container.read(rpgAwardRepositoryProvider).ledger());
    // Oct 29, 30, 31: three idle days before today (Nov 1).
    expect(ledger.countEffective(AwardKind.lifeLost), 3);
    await h.dispose();
  });

  group('the season end', () {
    final sep15 = LocalDate(2026, 9, 15);

    Future<AppHarness> open(WidgetTester tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      await h.write(() => h.container
          .read(rpgAwardRepositoryProvider)
          .append([record('a', sep15, 100)]));
      return h;
    }

    testWidgets(
        'the first check only records the count: history is not '
        'celebrated', (tester) async {
      final h = await open(tester);
      await h.write(() => daily(h).checkSeasonEnd(testToday));
      expect(celebrated, isEmpty);
      expect(
        await h.write(() =>
            h.container.read(localPreferencesProvider).get(seasonSeenKey)),
        '1',
      );
      await h.dispose();
    });

    testWidgets(
        'a season that closes after that is celebrated once, with its '
        'rank', (tester) async {
      final h = await open(tester);
      await h.write(() =>
          h.container.read(localPreferencesProvider).set(seasonSeenKey, '0'));
      await h.write(() => daily(h).checkSeasonEnd(testToday));
      expect(celebrated, hasLength(1));
      expect(celebrated.single.kind, CelebrationKind.seasonEnded);
      expect(celebrated.single.key, 'season:1');
      // No rival: any XP is 120 percent, Diamond.
      expect(celebrated.single.label, 'Diamond');
      await h.write(() => daily(h).checkSeasonEnd(testToday));
      expect(celebrated, hasLength(1));
      await h.dispose();
    });

    testWidgets('no XP, no season, nothing to celebrate', (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      await h.write(() => daily(h).checkSeasonEnd(testToday));
      expect(celebrated, isEmpty);
      await h.dispose();
    });
  });
}

/// Writes the awarder's hard-mode switch at a past instant.
class RpgAwarderAt {
  RpgAwarderAt(this.h, this.at);

  final AppHarness h;
  final DateTime at;

  Future<void> switchOn() async {
    final awards = h.container.read(rpgAwardRepositoryProvider);
    final ledger = await awards.ledger();
    await awards.append(HardModeRecords.toggled(
      ledger,
      enabled: true,
      on: LocalDate(at.year, at.month, at.day),
      at: at,
    ));
  }
}
