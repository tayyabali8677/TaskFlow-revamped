/// Device identity, implementing `docs/specs/04-SYNC-READINESS.md` section 4.2.
library;

import 'uuid.dart';

/// One install of TaskFlow.
///
/// Generated on first launch, stored in the local-only `device` table, and
/// never changed. Every mutation records the device that made it, which is what
/// makes "which device wrote this" answerable once sync exists. Reissuing it
/// would orphan every row already stamped with the old value, so there is
/// deliberately no way to regenerate one.
final class DeviceId implements Comparable<DeviceId> {
  const DeviceId._(this.uuid);

  /// A new identity for a fresh install.
  factory DeviceId.generate() => DeviceId._(Uuid.v7());

  /// Rehydrates a stored identity.
  factory DeviceId.parse(String value) => DeviceId._(Uuid.parse(value));

  /// Wraps an existing UUID.
  const DeviceId.of(this.uuid);

  final Uuid uuid;

  /// The 16-hex-character discriminator [Hlc] embeds as its tie-break.
  ///
  /// This is the low 64 bits of [uuid]: 62 random bits plus the two fixed
  /// variant bits, so the first character is always one of `8`, `9`, `a` or
  /// `b`. That costs two bits of spread and nothing else, because the
  /// discriminator only has to be *stable and distinct*, never uniform. The
  /// high 64 bits are deliberately not used: in a v7 UUID they are mostly a
  /// timestamp, so two devices first launched in the same millisecond would
  /// share almost all of them.
  String get hlcDiscriminator {
    final bytes = uuid.bytes;
    final buffer = StringBuffer();
    for (var i = 8; i < 16; i++) {
      buffer.write(bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  @override
  int compareTo(DeviceId other) => uuid.compareTo(other.uuid);

  @override
  bool operator ==(Object other) => other is DeviceId && other.uuid == uuid;

  @override
  int get hashCode => uuid.hashCode;

  @override
  String toString() => uuid.toString();
}
