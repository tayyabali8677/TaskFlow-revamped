// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tags_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every live tag.

@ProviderFor(tagsAll)
final tagsAllProvider = TagsAllProvider._();

/// Every live tag.

final class TagsAllProvider extends $FunctionalProvider<
        AsyncValue<List<TagRow>>, List<TagRow>, Stream<List<TagRow>>>
    with $FutureModifier<List<TagRow>>, $StreamProvider<List<TagRow>> {
  /// Every live tag.
  TagsAllProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'tagsAllProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$tagsAllHash();

  @$internal
  @override
  $StreamProviderElement<List<TagRow>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<TagRow>> create(Ref ref) {
    return tagsAll(ref);
  }
}

String _$tagsAllHash() => r'79313db36eeb04073450e8322a3c307040fa9b8c';

/// Usage per tag id (live memberships on live, non-template tasks).

@ProviderFor(tagUsage)
final tagUsageProvider = TagUsageProvider._();

/// Usage per tag id (live memberships on live, non-template tasks).

final class TagUsageProvider extends $FunctionalProvider<
        AsyncValue<Map<String, TagUsage>>,
        Map<String, TagUsage>,
        Stream<Map<String, TagUsage>>>
    with
        $FutureModifier<Map<String, TagUsage>>,
        $StreamProvider<Map<String, TagUsage>> {
  /// Usage per tag id (live memberships on live, non-template tasks).
  TagUsageProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'tagUsageProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$tagUsageHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, TagUsage>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Map<String, TagUsage>> create(Ref ref) {
    return tagUsage(ref);
  }
}

String _$tagUsageHash() => r'8f4eacc8c4bbcc3aeee80f5b4c68f3134329e6cc';
