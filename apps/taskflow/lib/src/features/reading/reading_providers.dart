/// Live data of the reading list (S-57), one provider per part so a part that
/// fails or is slow does not take the others down: the queue totals can be
/// unavailable while the items still show.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/notes_providers.dart';

/// What the reading screen is looking at: a status, a priority, a tag and a
/// sort. Null means "any".
final class ReadingView {
  const ReadingView({
    this.status,
    this.priority,
    this.tagId,
    this.sort = ReadingSort.added,
  });

  final ReadingStatus? status;
  final Priority? priority;
  final String? tagId;
  final ReadingSort sort;

  /// Newest first and most urgent first would both read "descending"; the
  /// repository's own order handles priority, so only the dates and the
  /// estimate run newest or longest first.
  bool get descending => sort == ReadingSort.added;

  bool get hasFilter => status != null || priority != null || tagId != null;

  ReadingView copyWith({
    Object? status = _keep,
    Object? priority = _keep,
    Object? tagId = _keep,
    ReadingSort? sort,
  }) =>
      ReadingView(
        status:
            identical(status, _keep) ? this.status : status as ReadingStatus?,
        priority:
            identical(priority, _keep) ? this.priority : priority as Priority?,
        tagId: identical(tagId, _keep) ? this.tagId : tagId as String?,
        sort: sort ?? this.sort,
      );

  @override
  bool operator ==(Object other) =>
      other is ReadingView &&
      other.status == status &&
      other.priority == priority &&
      other.tagId == tagId &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(status, priority, tagId, sort);
}

const Object _keep = Object();

/// The screen's filters, kept for the session.
final class ReadingViewController extends Notifier<ReadingView> {
  @override
  ReadingView build() => const ReadingView();

  void setStatus(ReadingStatus? status) =>
      state = state.copyWith(status: status);
  void setPriority(Priority? priority) =>
      state = state.copyWith(priority: priority);
  void setTag(String? tagId) => state = state.copyWith(tagId: tagId);
  void setSort(ReadingSort sort) => state = state.copyWith(sort: sort);
  void clear() => state = ReadingView(sort: state.sort);
}

final readingViewProvider =
    NotifierProvider<ReadingViewController, ReadingView>(
  ReadingViewController.new,
);

/// Every live item (the source of the counts and the "is there anything"
/// question).
final allReadingProvider = StreamProvider.autoDispose<List<ReadingItemRow>>(
  (ref) => ref.watch(readingRepositoryProvider).watchList(),
);

/// The items a view shows, live.
final readingItemsProvider =
    StreamProvider.autoDispose.family<List<ReadingItemRow>, ReadingView>(
  (ref, view) => ref.watch(readingRepositoryProvider).watchList(
        status: view.status,
        priority: view.priority,
        tagId: view.tagId,
        sort: view.sort,
        descending: view.descending,
      ),
);

/// Counts per status and the estimated time left, re-read when any item
/// changes.
final readingQueueProvider = FutureProvider.autoDispose<ReadingQueue>((ref) {
  ref.watch(allReadingProvider);
  return ref.watch(readingRepositoryProvider).queue();
});

/// An item's tags; a failure here is the row's own and the row still shows.
final readingTagsProvider =
    FutureProvider.autoDispose.family<List<TagRow>, String>((ref, id) {
  ref.watch(allReadingProvider);
  return ref.watch(readingRepositoryProvider).tagsOf(id);
});
