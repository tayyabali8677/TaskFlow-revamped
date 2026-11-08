import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

ExporterSpec _spec(String id, ExportFormat f, {String group = 'g'}) =>
    ExporterSpec(
      id: id,
      format: f,
      group: group,
      build: (ctx) async => ExportArtifact(
        fileName: '$id.${f.extension}',
        mimeType: f.mimeType,
        bytes: Uint8List(0),
        recordCount: 0,
      ),
    );

void main() {
  group('registry', () {
    test('keeps registration order and finds by id, group and format', () {
      final r = ExporterRegistry([
        _spec('a', ExportFormat.json, group: 'x'),
        _spec('b', ExportFormat.csv, group: 'y'),
        _spec('c', ExportFormat.csv, group: 'y'),
      ]);
      expect(r.all.map((s) => s.id), ['a', 'b', 'c']);
      expect(r['b']!.id, 'b');
      expect(r['nope'], isNull);
      expect(r.inGroup('y').map((s) => s.id), ['b', 'c']);
      expect(r.ofFormat(ExportFormat.json).map((s) => s.id), ['a']);
    });

    test('a duplicate id is refused', () {
      final r = ExporterRegistry([_spec('a', ExportFormat.json)]);
      expect(
        () => r.register(_spec('a', ExportFormat.ics)),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('the list cannot be changed from outside', () {
      final r = ExporterRegistry([_spec('a', ExportFormat.json)]);
      expect(
        () => r.all.add(_spec('b', ExportFormat.json)),
        throwsUnsupportedError,
      );
    });
  });

  group('cancellation and progress', () {
    test('throwIfCancelled throws only after cancel', () {
      final c = ExportCancellation();
      c.throwIfCancelled();
      c.cancel();
      expect(c.isCancelled, isTrue);
      expect(c.throwIfCancelled, throwsA(isA<ExportCancelled>()));
    });

    test('fraction is clamped and null without a total', () {
      expect(const ExportProgress(done: 1, total: 4).fraction, 0.25);
      expect(const ExportProgress(done: 9, total: 4).fraction, 1);
      expect(const ExportProgress(done: 0, total: 0).fraction, isNull);
    });

    test('a context reports to its listener', () {
      final seen = <ExportProgress>[];
      ExportContext(
        now: DateTime(2026),
        onProgress: seen.add,
      ).report(2, 5, 'tasks');
      expect(
        seen.single,
        const ExportProgress(done: 2, total: 5, stage: 'tasks'),
      );
    });
  });

  group('artifact and names', () {
    test('zero records is empty', () {
      final a = ExportArtifact(
        fileName: 'x',
        mimeType: 'text/csv',
        bytes: Uint8List(3),
        recordCount: 0,
      );
      expect(a.isEmpty, isTrue);
    });

    test('file names carry the local date and the extension', () {
      final now = DateTime(2026, 3, 5, 23, 59);
      expect(
        exportFileName('tasks', ExportFormat.csv, now),
        'taskflow-tasks-2026-03-05.csv',
      );
      expect(
        exportFileName('schedule', ExportFormat.ics, now),
        'taskflow-schedule-2026-03-05.ics',
      );
      expect(
        exportFileName('data', ExportFormat.json, now),
        'taskflow-data-2026-03-05.json',
      );
    });

    test('formats know their mime types', () {
      expect(ExportFormat.ics.mimeType, 'text/calendar');
      expect(ExportFormat.csv.mimeType, 'text/csv');
      expect(ExportFormat.json.mimeType, 'application/json');
    });
  });
}
