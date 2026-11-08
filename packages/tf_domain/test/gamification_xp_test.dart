import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  final oracle = jsonDecode(
    File('test/oracle/gamification_oracle.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  group('oracle parity with the old app functions', () {
    test('account level curve matches xpToLevel and xpForNextLevel', () {
      final rows = (oracle['xp'] as List).cast<Map<String, dynamic>>();
      expect(rows.length, greaterThan(150));
      for (final r in rows) {
        final xp = r['xp'] as int;
        expect(xpToLevel(xp), r['level'], reason: 'level at $xp xp');
        final p = xpProgress(xp);
        expect(p.level, r['level'], reason: 'progress level at $xp');
        expect(p.current, r['current'], reason: 'current at $xp');
        expect(p.needed, r['needed'], reason: 'needed at $xp');
      }
    });

    test('stat level curve matches statLevel and statProgress', () {
      final rows = (oracle['stat'] as List).cast<Map<String, dynamic>>();
      for (final r in rows) {
        final xp = r['xp'] as int;
        expect(statLevel(xp), r['level'], reason: 'stat level at $xp');
        final p = statProgress(xp);
        expect(p.current, r['current'], reason: 'stat current at $xp');
        expect(p.needed, r['needed'], reason: 'stat needed at $xp');
      }
    });

    test('season ranks match rankForRatio', () {
      for (final r in (oracle['rank'] as List).cast<Map<String, dynamic>>()) {
        final ratio = (r['ratio'] as num).toDouble();
        expect(rankForRatio(ratio).label, r['rank'], reason: 'ratio $ratio');
      }
    });

    test('category to stat matches statForCategory', () {
      for (final r
          in (oracle['category'] as List).cast<Map<String, dynamic>>()) {
        expect(
          statForCategory(r['category'] as String?).dbValue,
          r['stat'],
          reason: 'category ${r['category']}',
        );
      }
    });
  });

  group('level boundaries', () {
    test('known thresholds', () {
      expect(xpToLevel(0), 1);
      expect(xpToLevel(49), 1);
      expect(xpToLevel(50), 2);
      expect(xpToLevel(149), 2);
      expect(xpToLevel(150), 3);
      expect(xpToLevel(299), 3);
      expect(xpToLevel(300), 4);
      expect(xpToLevel(500), 5);
      expect(xpToLevel(750), 6);
    });

    test('capped at 100 and stat capped at 99', () {
      expect(xpToLevel(10000000), maxLevel);
      expect(statLevel(10000000), maxStatLevel);
    });

    test('negative input reads as level 1 with zero progress', () {
      expect(xpToLevel(-5), 1);
      expect(xpProgress(-5).current, 0);
    });

    test('fraction is clamped to 0..1', () {
      expect(xpProgress(25).fraction, 0.5);
      expect(xpProgress(0).fraction, 0);
    });
  });

  group('table values and stat awards', () {
    test('XP table is the old XP_TABLE', () {
      expect(XpTable.taskComplete, 10);
      expect(XpTable.taskCompleteOnTime, 15);
      expect(XpTable.habitComplete, 5);
      expect(XpTable.streakDay, 10);
      expect(
        [XpTable.streak7, XpTable.streak30, XpTable.streak100],
        [50, 200, 500],
      );
      expect(XpTable.sprintComplete, 80);
      expect(XpTable.goalKrProgress, 20);
      expect(XpTable.focusSession, 5);
      expect(XpTable.focus1h, 20);
      expect(XpTable.dailyLogin, 5);
      expect(XpTable.weeklyChallenge, 100);
      expect([XpTable.combo5, XpTable.combo10], [25, 75]);
      expect(XpTable.badgeEarned, 10);
    });

    test('focus stat XP is max(2, round(mins / 5))', () {
      expect(focusStatXp(0), 2);
      expect(focusStatXp(5), 2);
      expect(focusStatXp(10), 2);
      expect(focusStatXp(25), 5);
      expect(focusStatXp(27), 5);
      expect(focusStatXp(28), 6);
      expect(focusStatXp(90), 18);
    });

    test('RpgStat db values round trip', () {
      for (final s in RpgStat.values) {
        expect(RpgStat.tryFromDb(s.dbValue), s);
      }
      expect(RpgStat.tryFromDb('nope'), isNull);
    });
  });
}
