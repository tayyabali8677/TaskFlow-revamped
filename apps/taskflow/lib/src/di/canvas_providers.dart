/// Repositories and live queries behind the canvas screens: the timeline and
/// roadmap, the mind map, the dependency graph, the whiteboard and the
/// knowledge graph (P7-T09, T10, T11, T15, T16).
///
/// Like `providers.dart` this is a place that may read the database provider;
/// widgets receive repositories and plain values, never the database.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

/// Relations between tasks (blocked by, parent of).
final taskRelationRepositoryProvider = Provider<TaskRelationRepository>(
  (ref) => TaskRelationRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

final whiteboardRepositoryProvider = Provider<WhiteboardRepository>(
  (ref) => WhiteboardRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

final noteGraphReaderProvider = Provider<NoteGraphReader>(
  (ref) => NoteGraphReader(_db(ref)),
);

/// An edge as the repository reports it: (from, to).
typedef TaskEdge = ({String from, String to});

/// `blocked_by` edges: `from` is blocked by `to`.
final blockedByEdgesProvider = StreamProvider.autoDispose<List<TaskEdge>>(
  (ref) => ref.watch(taskRelationRepositoryProvider).watchEdges('blocked_by'),
);

/// `parent_of` edges: `from` is the parent of `to`.
final parentOfEdgesProvider = StreamProvider.autoDispose<List<TaskEdge>>(
  (ref) => ref.watch(taskRelationRepositoryProvider).watchEdges('parent_of'),
);

/// Live tasks with any date, open and closed; one project's when [projectId]
/// is given.
final datedTasksProvider =
    StreamProvider.autoDispose.family<List<TaskRow>, String?>(
  (ref, projectId) =>
      ref.watch(taskRepositoryProvider).watchDated(projectId: projectId),
);

/// Every live task of a project, open and closed, for its dependency graph.
final projectGraphTasksProvider =
    StreamProvider.autoDispose.family<List<TaskRow>, String?>(
  (ref, projectId) => ref.watch(taskRepositoryProvider).watchForProject(
        projectId,
        filter: const TaskFilter(includeClosed: true),
      ),
);

/// A family key for a set of task ids: sorted and joined, so the same set
/// is the same provider (a `List` argument would be a new provider on every
/// build).
String taskIdsKey(Iterable<String> ids) =>
    (ids.toSet().toList()..sort()).join(',');

List<String> _idsOf(String key) => key.isEmpty ? const [] : key.split(',');

/// Subtask progress (0..1) of the tasks in [key] (see [taskIdsKey]), for the
/// fill of a bar.
final subtaskFractionsProvider = FutureProvider.autoDispose
    .family<Map<String, double>, String>((ref, key) async {
  final progress =
      await ref.watch(subtaskRepositoryProvider).progressForTasks(_idsOf(key));
  return {for (final e in progress.entries) e.key: e.value.fraction};
});

/// The checklist items of the tasks in [key], by task id, live enough: it
/// re-reads when the key changes.
final checklistsProvider = FutureProvider.autoDispose
    .family<Map<String, List<SubtaskRow>>, String>((ref, key) =>
        ref.watch(subtaskRepositoryProvider).listForTasks(_idsOf(key)));

/// The notes, tasks and links of the knowledge graph, live.
final noteGraphSnapshotProvider = StreamProvider.autoDispose<NoteGraphSnapshot>(
  (ref) => ref.watch(noteGraphReaderProvider).watchSnapshot(),
);

/// The whiteboards, newest edit first, live.
final whiteboardBoardsProvider =
    StreamProvider.autoDispose<List<WhiteboardRow>>(
  (ref) => ref.watch(whiteboardRepositoryProvider).watchBoards(),
);

/// The elements of one board, back to front, live.
final whiteboardElementsProvider =
    StreamProvider.autoDispose.family<List<WhiteboardElementRow>, String>(
  (ref, boardId) =>
      ref.watch(whiteboardRepositoryProvider).watchElements(boardId),
);
