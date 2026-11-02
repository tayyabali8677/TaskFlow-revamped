/// A comparable fingerprint of a replica's visible state.
library;

import 'package:crypto/crypto.dart' as crypto;

import 'canonical_json.dart';
import 'row_state.dart';

/// SHA-256 over the live rows' values, in (table, id) order.
///
/// Clocks and row metadata are left out on purpose: two replicas that show
/// the user the same data must have the same digest even if their bookkeeping
/// differs. Tombstoned rows are left out too, because garbage collection makes
/// them differ between devices for legitimate reasons.
String stateDigest(Iterable<RowState> rows) {
  final live = rows.where((r) => !r.isDeleted).toList()
    ..sort((a, b) {
      final t = a.table.compareTo(b.table);
      return t != 0 ? t : a.id.compareTo(b.id);
    });
  final out = StringBuffer();
  for (final r in live) {
    out
      ..write(r.table)
      ..write('\n')
      ..write(r.id)
      ..write('\n')
      ..write(canonicalJson({
        for (final e in r.fields.entries) e.key: e.value.value,
      }))
      ..write('\n');
  }
  return crypto.sha256.convert(out.toString().codeUnits).toString();
}
