// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'areas_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Areas with their project and open-task counts, in display order.

@ProviderFor(areasWithCounts)
final areasWithCountsProvider = AreasWithCountsProvider._();

/// Areas with their project and open-task counts, in display order.

final class AreasWithCountsProvider extends $FunctionalProvider<
        AsyncValue<List<AreaWithCounts>>,
        List<AreaWithCounts>,
        Stream<List<AreaWithCounts>>>
    with
        $FutureModifier<List<AreaWithCounts>>,
        $StreamProvider<List<AreaWithCounts>> {
  /// Areas with their project and open-task counts, in display order.
  AreasWithCountsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'areasWithCountsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$areasWithCountsHash();

  @$internal
  @override
  $StreamProviderElement<List<AreaWithCounts>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<AreaWithCounts>> create(Ref ref) {
    return areasWithCounts(ref);
  }
}

String _$areasWithCountsHash() => r'e67368963869cf24ec84d4247cc30790f44e7237';

/// Every live area, flat (pickers).

@ProviderFor(areasAll)
final areasAllProvider = AreasAllProvider._();

/// Every live area, flat (pickers).

final class AreasAllProvider extends $FunctionalProvider<
        AsyncValue<List<AreaRow>>, List<AreaRow>, Stream<List<AreaRow>>>
    with $FutureModifier<List<AreaRow>>, $StreamProvider<List<AreaRow>> {
  /// Every live area, flat (pickers).
  AreasAllProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'areasAllProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$areasAllHash();

  @$internal
  @override
  $StreamProviderElement<List<AreaRow>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<AreaRow>> create(Ref ref) {
    return areasAll(ref);
  }
}

String _$areasAllHash() => r'd73fd0577ec5292bc8add740527988cfd90f134e';

/// One area, or null when missing or deleted.

@ProviderFor(areaById)
final areaByIdProvider = AreaByIdFamily._();

/// One area, or null when missing or deleted.

final class AreaByIdProvider extends $FunctionalProvider<
    AsyncValue<AreaRow?>,
    AsyncValue<AreaRow?>,
    AsyncValue<AreaRow?>> with $Provider<AsyncValue<AreaRow?>> {
  /// One area, or null when missing or deleted.
  AreaByIdProvider._(
      {required AreaByIdFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'areaByIdProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$areaByIdHash();

  @override
  String toString() {
    return r'areaByIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<AreaRow?>> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AsyncValue<AreaRow?> create(Ref ref) {
    final argument = this.argument as String;
    return areaById(
      ref,
      argument,
    );
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<AreaRow?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<AreaRow?>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AreaByIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$areaByIdHash() => r'ddee2ce4e3f19b482c7e8a7d7c93c697dbe8be59';

/// One area, or null when missing or deleted.

final class AreaByIdFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<AreaRow?>, String> {
  AreaByIdFamily._()
      : super(
          retry: null,
          name: r'areaByIdProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// One area, or null when missing or deleted.

  AreaByIdProvider call(
    String id,
  ) =>
      AreaByIdProvider._(argument: id, from: this);

  @override
  String toString() => r'areaByIdProvider';
}
