import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:taskflow/src/core/undo/undo_service.dart';
import 'package:taskflow/src/features/projects/undo_toaster.dart';
import 'package:tf_data/tf_data.dart';

void main() {
  Future<UndoRefused> refusal(Future<Object?> Function() run) async {
    try {
      await mapRestoreErrors(run);
    } on UndoRefused catch (e) {
      return e;
    }
    fail('expected UndoRefused');
  }

  test('a leftover unique-constraint error becomes UndoRefused', () async {
    final r = await refusal(
      () async => throw SqliteException(
        extendedResultCode: 2067,
        message: 'UNIQUE constraint failed',
      ),
    );
    expect(r.kind, UndoRefusal.changed);
  });

  test('a tag name clash maps to its own refusal', () async {
    final r = await refusal(
      () async => throw RestoreRefused(
        'tags',
        'x',
        reason: RestoreRefusalReason.tagNameTaken,
      ),
    );
    expect(r.kind, UndoRefusal.tagNameTaken);
  });

  test('a double restore is gone, not failed', () async {
    final r = await refusal(() async => throw StateError('not deleted'));
    expect(r.kind, UndoRefusal.gone);
    final service = UndoService();
    final entry =
        service.record(() async => throw const UndoRefused(UndoRefusal.gone));
    expect(await service.undo(entry), UndoResult.gone);
    final e2 = service.record(
      () async => throw const UndoRefused(UndoRefusal.tagNameTaken),
    );
    expect(await service.undo(e2), UndoResult.refusedTagNameTaken);
  });

  test('other errors still fail', () async {
    await expectLater(
      mapRestoreErrors(() async =>
          throw SqliteException(extendedResultCode: 1, message: 'syntax')),
      throwsA(isA<SqliteException>()),
    );
  });
}
