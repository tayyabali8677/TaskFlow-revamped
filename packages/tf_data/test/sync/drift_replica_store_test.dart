/// The Drift store against the shared ReplicaStore contract, plus what only a
/// real database can show.
library;

import 'package:tf_sync/testing.dart';

import 'support/drift_store_harness.dart';

void main() {
  runReplicaStoreContract('DriftReplicaStore', DriftHarness.open);
}
