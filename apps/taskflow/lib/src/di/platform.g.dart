// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'platform.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The platform kind of this run. Override in tests to pick a shell.

@ProviderFor(platformKind)
final platformKindProvider = PlatformKindProvider._();

/// The platform kind of this run. Override in tests to pick a shell.

final class PlatformKindProvider
    extends $FunctionalProvider<TfPlatformKind, TfPlatformKind, TfPlatformKind>
    with $Provider<TfPlatformKind> {
  /// The platform kind of this run. Override in tests to pick a shell.
  PlatformKindProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'platformKindProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$platformKindHash();

  @$internal
  @override
  $ProviderElement<TfPlatformKind> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TfPlatformKind create(Ref ref) {
    return platformKind(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TfPlatformKind value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TfPlatformKind>(value),
    );
  }
}

String _$platformKindHash() => r'b5211ceba7b60992929cc64b32b91fcd904b5678';
