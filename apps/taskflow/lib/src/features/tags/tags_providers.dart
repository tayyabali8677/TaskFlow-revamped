/// Tag streams.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_data/tf_data.dart';

import '../../di/providers.dart';

part 'tags_providers.g.dart';

/// Every live tag.
@riverpod
Stream<List<TagRow>> tagsAll(Ref ref) =>
    ref.watch(tagRepositoryProvider).watchAll();

/// Usage per tag id (live memberships on live, non-template tasks).
@riverpod
Stream<Map<String, TagUsage>> tagUsage(Ref ref) =>
    ref.watch(tagRepositoryProvider).watchUsageCounts();
