/// Deterministic clocks for writes that every replica computes the same way.
library;

import 'package:tf_domain/tf_domain.dart';

import 'field_value.dart';
import 'row_state.dart';

/// The clock just after [clock]: same device part, counter plus one (carrying
/// into the millisecond on overflow). A pure function of its input.
String succClock(String clock) {
  final h = Hlc.parse(clock);
  if (h.counter < 0xFFFF) {
    return Hlc(millis: h.millis, counter: h.counter + 1, deviceId: h.deviceId)
        .toString();
  }
  return Hlc(millis: h.millis + 1, counter: 0, deviceId: h.deviceId).toString();
}

/// Wall millis encoded in a clock.
int clockMillis(String clock) => int.parse(clock.substring(0, 12), radix: 16);

/// Device discriminator of a clock.
String clockDevice(String clock) => clock.substring(Hlc.encodedLength - 16);

/// The `deleted_at` value of a row that lost a duplicate merge (the epoch: no
/// person deletes a row at time zero). Old enough to be garbage collected as
/// soon as every active peer has seen it.
const int mergedAwayMarker = 0;

/// [row] tombstoned by a write every replica derives identically.
///
/// With [parentTombstone] (the orphan guard) the row takes a copy of its
/// parent's `deleted_at` when that is newer than the row's own. A subtree
/// delete stamps every descendant with the parent's clock and value, so the
/// copy equals the real write and replicas that derive it, and replicas that
/// receive the real one, hold the same state. When the row's own `deleted_at`
/// is already newer (it was created or revived after the parent's delete) or
/// there is no parent (a unique-key loser), the tombstone is the clock just
/// after the row's own `deleted_at`.
///
/// Either way the result depends only on the row's `deleted_at` field and the
/// parent's, never on the row's other fields, so replicas that derive it at
/// different moments agree.
///
/// With [mergedAway] (a unique-key loser) the tombstone's value is
/// [mergedAwayMarker] instead of a time, so every device can tell "this row
/// lost a duplicate merge" from "a person deleted it". A merge tombstone is
/// applied only once the surviving row is here, because the dependants of the
/// loser have to be carried over to it first.
RowState derivedTombstone(
  RowState row, {
  FieldValue? parentTombstone,
  bool mergedAway = false,
}) {
  final FieldValue d;
  final int at;
  final String dev;
  if (parentTombstone != null &&
      parentTombstone.hlc.compareTo(row.deletedAt.hlc) > 0) {
    d = FieldValue(
      parentTombstone.value,
      parentTombstone.hlc,
      prev: row.deletedAt.hlc,
    );
    at = parentTombstone.value! as int;
    dev = clockDevice(parentTombstone.hlc);
  } else {
    final c = succClock(row.deletedAt.hlc);
    d = FieldValue(
      mergedAway ? mergedAwayMarker : clockMillis(c),
      c,
      prev: row.deletedAt.hlc,
    );
    at = clockMillis(c);
    dev = clockDevice(c);
  }
  return RowState(
    table: row.table,
    id: row.id,
    fields: row.fields,
    deletedAt: d,
    updatedAt: at,
    lastDeviceId: dev,
  );
}
