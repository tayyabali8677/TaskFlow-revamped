/// Deterministic ids for the P3 time tables.
///
/// Both derive from one namespace owned by this package rather than from the
/// domain's `NaturallyKeyedTable` list: neither is keyed by two columns of its
/// own row (a session's id includes the install that recorded it, a default
/// energy zone's is keyed by its start), so neither fits that registry.
///
/// **Frozen.** Changing the namespace or any key format changes every id
/// already written, on every device, so the same fact would exist twice after
/// the next sync.
library;

import 'package:tf_domain/tf_domain.dart';

final Uuid _timeNamespace = Uuid.parse('b5b6d6c4-3f0e-4c1e-9d5a-6e1d2f6a7c10');

/// The id of the focus session [recordId] (a `FocusRecord.id`) recorded by
/// [device].
///
/// Deterministic so replaying a restart's restore any number of times writes
/// one row, and device-scoped so two installs can never give different
/// sessions the same id.
String focusSessionId(DeviceId device, String recordId) =>
    Uuid.v5(_timeNamespace, 'focus_sessions|$device|$recordId').toString();

/// The id of the default energy zone that starts at [startMinute].
///
/// Every install seeds the same three rows, so two devices that each seeded
/// the default profile before their first sync merge as one profile instead of
/// six overlapping zones.
String defaultEnergyZoneId(int startMinute) =>
    Uuid.v5(_timeNamespace, 'energy_zones.default|$startMinute').toString();
