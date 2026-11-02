/// The energy profile as a live value for the plan and the zone editor.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/time_providers.dart';

/// The stored profile, sorted and free of overlaps, live.
///
/// The first read writes the default profile when the table has never held a
/// zone (`seedDefaultIfEmpty`: a profile the person emptied on purpose stays
/// empty). A failed seed is not an error: the screen then shows what is
/// stored, which is no zones.
final energyProfileProvider = StreamProvider.autoDispose<List<EnergyZone>>(
  (ref) async* {
    final repo = ref.watch(energyZoneRepositoryProvider);
    try {
      await repo.seedDefaultIfEmpty();
    } on Object {
      // Falls through to the stored profile.
    }
    yield* repo.watchProfile();
  },
);
