/// The honest backup-age notice (P13-T03): when it shows, what it says, and
/// that Not now keeps it away for a week. Dates come from a fixed clock.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart'
    show onboardingCompletedKey;
import 'package:taskflow/src/features/settings/data_backup/backup_age_notice.dart';
import 'package:taskflow/src/features/settings/data_backup/backup_controller.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../support/pump_app.dart';

final _today = LocalDate(2026, 11, 20);

BackupAgeNotice? _notice({
  LocalDate? last,
  LocalDate? setUp,
  LocalDate? dismissed,
  bool synced = false,
}) =>
    backupAgeNotice(
      today: _today,
      lastSuccess: last,
      setUpOn: setUp,
      dismissedOn: dismissed,
      synced: synced,
    );

Future<AppHarness> _pump(
  WidgetTester tester, {
  LocalDate? last,
  Map<String, String> prefs = const {},
}) =>
    pumpApp(
      tester,
      now: DateTime(2026, 11, 20, 9),
      seed: (s) async {
        final store = await s.container.read(preferenceStoreProvider.future);
        for (final e in prefs.entries) {
          await store.set(e.key, e.value);
        }
      },
      overrides: [
        backupStatusProvider.overrideWith(
          (ref) async => BackupStatus(
            autoEnabled: false,
            lastSuccess: last,
            lastFailure: null,
          ),
        ),
      ],
      home: const Scaffold(body: BackupAgeBanner()),
    );

void main() {
  group('when it shows', () {
    test('a backup younger than a week says nothing', () {
      expect(_notice(last: LocalDate(2026, 11, 14)), isNull); // 6 days
      expect(_notice(last: _today), isNull);
    });

    test('a week or more says the true age', () {
      expect(_notice(last: LocalDate(2026, 11, 13)), (days: 7, synced: false));
      expect(
        _notice(last: LocalDate(2026, 10, 1), synced: true),
        (days: 50, synced: true),
      );
    });

    test('no backup: only once setup is a week old', () {
      expect(_notice(), isNull, reason: 'setup date unknown');
      expect(_notice(setUp: LocalDate(2026, 11, 15)), isNull);
      expect(
        _notice(setUp: LocalDate(2026, 11, 13)),
        (days: null, synced: false),
      );
    });

    test('Not now keeps it away for a week, then it may come back', () {
      final last = LocalDate(2026, 10, 1);
      expect(_notice(last: last, dismissed: LocalDate(2026, 11, 14)), isNull);
      expect(
          _notice(last: last, dismissed: LocalDate(2026, 11, 13)), isNotNull);
      // A clock moved backwards stays quiet.
      expect(_notice(last: last, dismissed: LocalDate(2026, 11, 25)), isNull);
    });
  });

  group('on screen', () {
    testWidgets('says the age and where the data is, with a backup button',
        (tester) async {
      final h = await _pump(tester, last: LocalDate(2026, 11, 8));
      await h.settle();
      expect(
        find.text('Last backup 12 days ago. Your data is only on this device.'),
        findsOneWidget,
      );
      expect(find.text('Back up now'), findsOneWidget);
      // No urgency words, no countdown.
      for (final word in ['lose', 'risk', 'hurry', 'left', '!']) {
        expect(find.textContaining(word), findsNothing, reason: word);
      }
      // Announced when it appears.
      final live = tester
          .widgetList<Semantics>(find.ancestor(
            of: find.byKey(const ValueKey('backup-age-notice')),
            matching: find.byType(Semantics),
          ))
          .any((s) => s.properties.liveRegion ?? false);
      expect(live, isTrue);
      await h.dispose();
    });

    testWidgets('no backup a week after setup', (tester) async {
      final h = await _pump(
        tester,
        prefs: {onboardingCompletedKey: '2026-11-01T09:00:00.000Z'},
      );
      await h.settle();
      expect(
        find.text('No backup yet. Your data is only on this device.'),
        findsOneWidget,
      );
      await h.dispose();
    });

    testWidgets('Not now hides it and remembers the day', (tester) async {
      final h = await _pump(tester, last: LocalDate(2026, 11, 1));
      await h.settle();
      expect(find.byKey(const ValueKey('backup-age-notice')), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Not now'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.byKey(const ValueKey('backup-age-notice')), findsNothing);
      final store = await tester
          .runAsync(() => h.container.read(preferenceStoreProvider.future));
      expect(
        await tester.runAsync(() => store!.get(backupNoticeDismissedKey)),
        '2026-11-20',
      );
      await h.dispose();
    });

    testWidgets('a recent backup shows nothing', (tester) async {
      final h = await _pump(tester, last: LocalDate(2026, 11, 19));
      await h.settle();
      expect(find.byKey(const ValueKey('backup-age-notice')), findsNothing);
      await h.dispose();
    });
  });
}
