/// Area streams.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_data/tf_data.dart';

import '../../di/providers.dart';

part 'areas_providers.g.dart';

/// Areas with their project and open-task counts, in display order.
@riverpod
Stream<List<AreaWithCounts>> areasWithCounts(Ref ref) =>
    ref.watch(areaRepositoryProvider).watchWithCounts();

/// Every live area, flat (pickers).
@riverpod
Stream<List<AreaRow>> areasAll(Ref ref) =>
    ref.watch(areaRepositoryProvider).watchAll();

/// One area, or null when missing or deleted.
@riverpod
AsyncValue<AreaRow?> areaById(Ref ref, String id) => ref
    .watch(areasAllProvider)
    .whenData((all) => all.where((a) => a.id == id).firstOrNull);
