/// Which fields an edit form should write.
///
/// A form holds a snapshot of the row from the moment it opened. Writing every
/// field back would overwrite what another device (or another screen) changed
/// meanwhile in a field the person never touched. An edit therefore writes
/// only the fields whose form value differs from the snapshot; the repository
/// treats `Value.absent()` as "leave alone".
library;

import 'package:tf_data/tf_data.dart';

/// [now] when it differs from [before] (what the form opened with), else
/// absent.
Value<T> changed<T>(T now, T before) =>
    now == before ? const Value.absent() : Value<T>(now);
