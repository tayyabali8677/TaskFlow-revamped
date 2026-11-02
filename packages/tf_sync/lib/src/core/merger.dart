/// The merge: the one pure function the convergence argument rests on.
library;

import 'package:tf_domain/tf_domain.dart';

import 'canonical_json.dart';
import 'field_value.dart';
import 'row_state.dart';
import 'schema_descriptor.dart';

/// A Class 6 field was edited on two devices without either seeing the other.
/// The live value is the later one; this record keeps the other so the text is
/// recoverable. It is identified by (table, row, column, lost clock), so a
/// store can ignore a record it already holds.
final class ConflictRecord {
  ConflictRecord({
    required this.table,
    required this.rowId,
    required this.column,
    required this.lostValue,
    required this.lostHlc,
    required this.keptHlc,
  });

  final String table;
  final String rowId;
  final String column;

  /// The value that lost.
  final Object? lostValue;

  /// Clock of the write that produced [lostValue].
  final String lostHlc;

  /// Clock of the write that is live now.
  final String keptHlc;

  /// Device discriminator (16 hex) of the write that lost.
  String get lostDevice => lostHlc.substring(Hlc.encodedLength - 16);

  @override
  bool operator ==(Object other) =>
      other is ConflictRecord &&
      other.table == table &&
      other.rowId == rowId &&
      other.column == column &&
      other.lostHlc == lostHlc &&
      other.keptHlc == keptHlc &&
      canonicalJson(other.lostValue) == canonicalJson(lostValue);

  @override
  int get hashCode => Object.hash(
      table, rowId, column, lostHlc, keptHlc, canonicalJson(lostValue));

  @override
  String toString() =>
      'ConflictRecord($table/$rowId.$column lost ${canonicalJson(lostValue)} '
      '@ $lostHlc, kept @ $keptHlc)';
}

/// Something that should be impossible happened. The merge still produces a
/// deterministic answer; the anomaly says what it had to decide.
enum AnomalyKind {
  /// A money-bearing (immutable) column differs between two copies of a row.
  /// The earliest written value is kept; the other is discarded and reported.
  immutableChanged,

  /// Two different values claim exactly the same clock. Clocks include the
  /// device discriminator, so this means a duplicated device id or a bug. The
  /// value with the smaller canonical JSON is kept, the same on every replica.
  clockCollision,
}

final class MergeAnomaly {
  const MergeAnomaly({
    required this.kind,
    required this.table,
    required this.rowId,
    required this.column,
  });

  final AnomalyKind kind;
  final String table;
  final String rowId;

  /// Column name, or `deleted_at`.
  final String column;

  @override
  bool operator ==(Object other) =>
      other is MergeAnomaly &&
      other.kind == kind &&
      other.table == table &&
      other.rowId == rowId &&
      other.column == column;

  @override
  int get hashCode => Object.hash(kind, table, rowId, column);

  @override
  String toString() => 'MergeAnomaly(${kind.name} $table/$rowId.$column)';
}

/// Result of merging two copies of one row.
final class MergeOutcome {
  MergeOutcome(
      this.state, List<ConflictRecord> conflicts, List<MergeAnomaly> anomalies)
      : conflicts = List.unmodifiable(conflicts),
        anomalies = List.unmodifiable(anomalies);

  /// The merged row.
  final RowState state;

  /// Long text losers to preserve. Empty for almost every merge.
  final List<ConflictRecord> conflicts;

  /// Impossible-but-survived situations, for diagnostics.
  final List<MergeAnomaly> anomalies;
}

/// Merges two copies of the same row, field by field.
///
/// Rules (P2 design spec, 04-SYNC-READINESS section 6):
///
/// * Every field is decided on its own: the higher hlc wins. Edits to
///   different fields of one row therefore both survive.
/// * `deleted_at` is one more field with its own clock. Nothing but a write to
///   `deleted_at` changes it, so a later edit never revives a deleted row and
///   a later explicit revive always does.
/// * Immutable (money-bearing) columns of an append-only row never change: the
///   earliest written value is kept and any disagreement is an anomaly.
/// * Long text columns keep the live value by clock but report the loser of a
///   concurrent edit as a [ConflictRecord]. An edit is concurrent when the
///   winning write did not build on the losing one (`winner.prev != loser.hlc`).
///   A write that skipped an intermediate version looks concurrent too; that
///   only adds a recoverable entry.
/// * Row metadata (`updated_at`, `last_device_id`) comes from the copy whose
///   newest mutable write is newest.
///
/// The result does not depend on argument order or grouping: [merge] is
/// commutative, associative and idempotent. Each field is the extreme of a
/// total order over (clock, canonical value), so picking it is order free.
final class Merger {
  const Merger();

  MergeOutcome merge(RowState a, RowState b, TableDescriptor table) {
    if (!table.enabled) {
      throw StateError('Table "${table.name}" does not sync');
    }
    if (a.table != table.name || b.table != table.name) {
      throw ArgumentError(
        'Rows of ${a.table} and ${b.table} given for table ${table.name}',
      );
    }
    if (a.id != b.id) {
      throw ArgumentError('Row ids differ: ${a.id} and ${b.id}');
    }

    final conflicts = <ConflictRecord>[];
    final anomalies = <MergeAnomaly>[];

    final names = {...a.fields.keys, ...b.fields.keys}.toList()..sort();
    final fields = <String, FieldValue>{};
    for (final c in names) {
      final fa = a.fields[c];
      final fb = b.fields[c];
      if (fa == null) {
        fields[c] = fb!;
      } else if (fb == null) {
        fields[c] = fa;
      } else {
        fields[c] = _mergeField(
          table: table,
          rowId: a.id,
          column: c,
          x: fa,
          y: fb,
          immutable: table.isImmutable(c),
          longText: table.isLongText(c),
          conflicts: conflicts,
          anomalies: anomalies,
        );
      }
    }

    final deletedAt = _mergeField(
      table: table,
      rowId: a.id,
      column: 'deleted_at',
      x: a.deletedAt,
      y: b.deletedAt,
      immutable: false,
      longText: false,
      conflicts: conflicts,
      anomalies: anomalies,
    );

    final from = _newer(a, b, table) ? a : b;
    return MergeOutcome(
      RowState(
        table: a.table,
        id: a.id,
        fields: fields,
        deletedAt: deletedAt,
        updatedAt: from.updatedAt,
        lastDeviceId: from.lastDeviceId,
      ),
      conflicts,
      anomalies,
    );
  }

  /// Which copy supplies the row metadata: the one with the newest mutable
  /// write, then the larger `updated_at`, then the larger device id.
  bool _newer(RowState a, RowState b, TableDescriptor table) {
    final ha = _mutableHlc(a, table);
    final hb = _mutableHlc(b, table);
    final byClock = ha.compareTo(hb);
    if (byClock != 0) return byClock > 0;
    if (a.updatedAt != b.updatedAt) return a.updatedAt > b.updatedAt;
    return a.lastDeviceId.compareTo(b.lastDeviceId) >= 0;
  }

  /// Newest clock over everything except immutable columns, which can be
  /// rejected by a merge and so must not decide whose metadata survives.
  String _mutableHlc(RowState r, TableDescriptor table) {
    var newest = r.deletedAt.hlc;
    for (final e in r.fields.entries) {
      if (table.isImmutable(e.key)) continue;
      if (e.value.hlc.compareTo(newest) > 0) newest = e.value.hlc;
    }
    return newest;
  }

  FieldValue _mergeField({
    required TableDescriptor table,
    required String rowId,
    required String column,
    required FieldValue x,
    required FieldValue y,
    required bool immutable,
    required bool longText,
    required List<ConflictRecord> conflicts,
    required List<MergeAnomaly> anomalies,
  }) {
    final sameValue = x.canonicalValue == y.canonicalValue;
    final byClock = x.hlc.compareTo(y.hlc);

    if (byClock == 0 && sameValue) {
      // The same write seen twice. Keep the later "prev" so merging a delta
      // that lacks it with one that has it is lossless and order free.
      return FieldValue(x.value, x.hlc, prev: _laterPrev(x.prev, y.prev));
    }

    if (immutable) {
      // The earliest write is the original fact; ties by canonical value.
      // Re-stating the same value under a later clock is harmless.
      if (!sameValue) {
        anomalies.add(
          MergeAnomaly(
            kind: AnomalyKind.immutableChanged,
            table: table.name,
            rowId: rowId,
            column: column,
          ),
        );
      }
      if (byClock != 0) return byClock < 0 ? x : y;
      return x.canonicalValue.compareTo(y.canonicalValue) <= 0 ? x : y;
    }

    if (byClock == 0) {
      anomalies.add(
        MergeAnomaly(
          kind: AnomalyKind.clockCollision,
          table: table.name,
          rowId: rowId,
          column: column,
        ),
      );
      return x.canonicalValue.compareTo(y.canonicalValue) <= 0 ? x : y;
    }

    final winner = byClock > 0 ? x : y;
    final loser = byClock > 0 ? y : x;
    if (longText && !sameValue && winner.prev != loser.hlc) {
      conflicts.add(
        ConflictRecord(
          table: table.name,
          rowId: rowId,
          column: column,
          lostValue: loser.value,
          lostHlc: loser.hlc,
          keptHlc: winner.hlc,
        ),
      );
    }
    return winner;
  }

  String? _laterPrev(String? p, String? q) {
    if (p == null) return q;
    if (q == null) return p;
    return p.compareTo(q) >= 0 ? p : q;
  }
}
