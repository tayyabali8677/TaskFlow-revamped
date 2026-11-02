/// TaskFlow sync core: wire model, segment codec and the field-level merge.
///
/// Pure Dart. Depends on `tf_domain` only; no Drift, no Flutter, and no IO
/// outside the codec's gzip.
library;

// Part of the descriptor API, so callers need not import tf_domain for it.
export 'package:tf_domain/tf_domain.dart' show SyncClass;
export 'src/codec/aead_cipher.dart';
export 'src/codec/cipher.dart';
export 'src/codec/segment.dart';
export 'src/codec/segment_codec.dart';
export 'src/core/canonical_json.dart';
export 'src/core/derive.dart';
export 'src/core/digest.dart';
export 'src/core/engine.dart';
export 'src/core/gc_policy.dart';
export 'src/core/handshake.dart';
export 'src/core/field_value.dart';
export 'src/core/merger.dart';
export 'src/core/peer_meta.dart';
export 'src/core/replica_store.dart';
export 'src/core/row_state.dart';
export 'src/core/schema_descriptor.dart';
export 'src/core/skew_guard.dart';
export 'src/core/unique_resolver.dart';
export 'src/transport/mailbox.dart';
export 'src/transport/pairing.dart';
