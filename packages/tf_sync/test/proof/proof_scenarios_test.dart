/// The real-device scenarios are the headless scenarios (P2-T18): the same
/// data runs on three simulated devices and must give the documented result,
/// the runbook embeds the same text, and `verify` flags an altered digest.
library;

import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_sync/proof.dart';
import 'package:tf_sync/testing.dart';

import '../../bin/conflict_script.dart' as script;

SimWorld world() => SimWorld(
      SimConfig(
        deviceCount: 3,
        driver: EngineDriver.factory(),
        resolvesDuplicates: true,
        maxClockOffsetMs: 0,
        maxDriftPpm: 0,
      ),
      seed: 1,
    );

(String, String) target(String entity) {
  final i = entity.indexOf(':');
  final kind = entity.substring(0, i);
  return (kind == 'task' ? 'tasks' : 'tags', entity.substring(i + 1));
}

Future<void> sync(SimWorld w) async {
  for (var r = 0; r < 4; r++) {
    w.time.advance(1000);
    for (final d in w.devices) {
      await d.sync();
    }
  }
}

Future<void> apply(SimWorld w, ProofStep s) async {
  final a = s.action;
  if (a == null) return;
  final dev = {'A': 0, 'B': 1, 'C': 2}[s.device]!;
  final (table, id) = target(a.entity);
  final op = switch (a.kind) {
    'create' => CreateOp(dev, table, id, a.values),
    'edit' => EditOp(dev, table, id, a.values),
    _ => DeleteOp(dev, table, id),
  };
  await w.device(dev).exec(op);
  w.time.advance(10000);
}

void main() {
  for (final s in proofScenarios) {
    test('scenario ${s.id} gives the documented result', () async {
      final w = world();
      for (final step in s.setup) {
        await apply(w, step);
      }
      await sync(w);
      w.network.offline
        ..add(w.device(0).id)
        ..add(w.device(1).id);
      for (final step in s.offline) {
        await apply(w, step);
      }
      w.network.offline.clear();
      await sync(w);

      expect(await checkConvergence(w), isEmpty);
      for (var i = 0; i < 3; i++) {
        for (final e in s.expected) {
          final reason = 'device $i: ${e.text}';
          if (e.liveCount != null) {
            final rows = await w.device(i).store.readAll();
            final n = rows
                .where((r) =>
                    r.table == 'tags' &&
                    !r.isDeleted &&
                    r.fields[e.field]!.value == e.value)
                .length;
            expect(n, e.liveCount, reason: reason);
            continue;
          }
          if (e.entity == null) continue;
          final (table, id) = target(e.entity!);
          final row = (await w.device(i).store.read(table, id))!;
          if (e.deleted != null) {
            expect(row.isDeleted, e.deleted, reason: reason);
          } else {
            expect(row.fields[e.field]!.value, e.value, reason: reason);
          }
        }
      }
    });
  }

  test('every scenario states an expectation and has offline steps', () {
    for (final s in proofScenarios) {
      expect(s.expected, isNotEmpty, reason: s.id);
      expect(s.offline, isNotEmpty, reason: s.id);
    }
  });

  test('the runbook embeds the generated steps verbatim', () {
    final doc = File('../../docs/runbooks/p2-sync-proof.md').readAsStringSync();
    expect(doc, contains(renderProofMarkdown()));
    expect(doc, contains(renderCommonStepsMarkdown()));
  });

  group('verify', () {
    DigestReport report(String id, String digest, {int tasks = 3}) =>
        DigestReport(
          deviceId: id,
          label: 'dev $id',
          platform: 'windows',
          digest: digest,
          liveRows: {'tasks': tasks},
          exportedAtMs: 1,
        );

    test('identical data matches', () {
      expect(
        DigestReport.compare([
          report('a', 'x'),
          report('b', 'x'),
          report('c', 'x'),
        ]),
        isEmpty,
      );
    });

    test('a deliberately altered digest is flagged', () {
      final p = DigestReport.compare([
        report('a', 'x'),
        report('b', 'x'),
        report('c', 'y', tasks: 2),
      ]);
      expect(p, hasLength(1));
      expect(p.single, contains('tasks 3 vs 2'));
    });

    test('the same device twice and a single report are refused', () {
      expect(DigestReport.compare([report('a', 'x'), report('a', 'x')]).single,
          contains('same device'));
      expect(DigestReport.compare([report('a', 'x')]), hasLength(1));
    });

    test('a report round trips and junk is rejected', () {
      final r = report('a', 'x');
      expect(DigestReport.decode(r.encode()).digest, 'x');
      expect(() => DigestReport.decode('{}'), throwsFormatException);
      expect(() => DigestReport.decode('nope'), throwsFormatException);
    });

    test('the command exits 0 on a match and 1 on a mismatch', () {
      final dir = Directory.systemTemp.createTempSync('proof');
      addTearDown(() => dir.deleteSync(recursive: true));
      String write(String n, DigestReport r) {
        final f = File('${dir.path}/$n.json')..writeAsStringSync(r.encode());
        return f.path;
      }

      final a = write('a', report('a', 'x'));
      final b = write('b', report('b', 'x'));
      final c = write('c', report('c', 'z'));
      final out = StringBuffer();
      expect(script.run(['verify', a, b], out, StringBuffer()), 0);
      expect(out.toString(), startsWith('MATCH'));
      final out2 = StringBuffer();
      expect(script.run(['verify', a, b, c], out2, StringBuffer()), 1);
      expect(out2.toString(), startsWith('MISMATCH'));
      expect(script.run(['verify', a], StringBuffer(), StringBuffer()), 2);
      expect(script.run(['steps'], out, StringBuffer()), 0);
    });
  });
}
