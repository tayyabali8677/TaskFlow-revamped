/// Repositories of the notes, reading list and templates features (P5).
///
/// Kept apart from `providers.dart` and `life_providers.dart` so parallel lanes
/// do not edit the same file. Like them, this is a place that may read the
/// database provider: widgets receive the repositories, never the database.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'life_providers.dart';
import 'providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

/// Note folders (S-53).
final noteFolderRepositoryProvider = Provider<NoteFolderRepository>(
  (ref) => NoteFolderRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Notes: bodies, metadata and tags.
final noteRepositoryProvider = Provider<NoteRepository>(
  (ref) => NoteRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Version history of notes (S-54).
final noteVersionRepositoryProvider = Provider<NoteVersionRepository>(
  (ref) => NoteVersionRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Links between notes and tasks, and backlinks.
final noteLinkRepositoryProvider = Provider<NoteLinkRepository>(
  (ref) => NoteLinkRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Full-text search over notes.
final noteSearchRepositoryProvider = Provider<NoteSearchRepository>(
  (ref) => NoteSearchRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// The reading list (S-57).
final readingRepositoryProvider = Provider<ReadingRepository>(
  (ref) => ReadingRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
    ref.watch(taskRepositoryProvider),
  ),
);

/// Task and project templates (S-16, S-34).
final templateRepositoryProvider = Provider<TemplateRepository>(
  (ref) => TemplateRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Applies a template in one transaction.
final templateApplierProvider = Provider<TemplateApplier>(
  (ref) => TemplateApplier(
    _db(ref),
    ref.watch(templateRepositoryProvider),
    ref.watch(taskRepositoryProvider),
    ref.watch(projectRepositoryProvider),
    ref.watch(milestoneRepositoryProvider),
    ref.watch(noteRepositoryProvider),
  ),
);
