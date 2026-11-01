/// Package-internal. Not exported from `tf_domain.dart`: callers derive ids
/// through `deterministicId` or `legacyId`, never from the root directly.
library;

import 'uuid.dart';

/// The TaskFlow root namespace.
///
/// A fixed, arbitrary UUID. Its only job is to be constant forever: every
/// derived id in the app descends from it, so changing it would change every
/// deterministic id ever computed. It is not a secret and has no meaning.
final Uuid taskflowRootNamespace = Uuid.parse(
  'ed3d5723-2bc1-494e-9091-c85f60138e60',
);
