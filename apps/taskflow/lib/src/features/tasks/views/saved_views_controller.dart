/// The saved views of this device, loaded from and written to the device
/// preference store (see `saved_view.dart` for the format and why it is not a
/// synced table).
///
/// Every change is written first and published second: when the store fails
/// the call throws, the list on screen is unchanged and the caller reports it
/// (`runWrite`), so a view never looks saved when it is not. Changes are
/// applied to the latest list, one at a time, so two quick taps cannot lose
/// each other.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show PreferenceStore;
import 'package:tf_domain/tf_domain.dart';

import '../../../di/data_providers.dart' show preferenceStoreProvider;
import '../task_list_state.dart';
import 'saved_view.dart';

class SavedViewsController extends AsyncNotifier<SavedViews> {
  Future<void> _queue = Future<void>.value();
  PreferenceStore? _store;

  @override
  Future<SavedViews> build() async {
    try {
      final store = await ref.watch(preferenceStoreProvider.future);
      _store = store;
      return SavedViews.decode(await store.get(savedViewsKey));
    } on Object {
      // A store that cannot be read means no views, never a broken Tasks list.
      return const SavedViews();
    }
  }

  Future<SavedViews> _current() async => state.value ?? await future;

  /// Runs [change] on the latest list after earlier changes finished, writes
  /// the result and then publishes it. Returns what [change] returned.
  Future<T> _apply<T>(
    (SavedViews, T) Function(SavedViews current) change,
  ) {
    final done = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        final (next, result) = change(await _current());
        final PreferenceStore store =
            _store ?? await ref.read(preferenceStoreProvider.future);
        await store.set(savedViewsKey, next.encode());
        state = AsyncData(next);
        done.complete(result);
      } on Object catch (error, stack) {
        done.completeError(error, stack);
      }
    });
    return done.future;
  }

  /// Saves the current list settings as [name]. Returns the check outcome;
  /// nothing is written unless it is [SavedViewNameCheck.ok].
  Future<({SavedViewNameCheck check, SavedView? view})> save(
    String name, {
    required TaskListPrefs prefs,
    required TaskListFilters filters,
  }) =>
      _apply((current) {
        final check = current.checkName(name);
        if (check != SavedViewNameCheck.ok) {
          return (current, (check: check, view: null));
        }
        final view = SavedView.capture(
          id: Uuid.v7().toString(),
          name: name,
          prefs: prefs,
          filters: filters,
        );
        return (current.added(view), (check: check, view: view));
      });

  Future<SavedViewNameCheck> rename(String id, String name) =>
      _apply((current) {
        if (current.byId(id) == null) {
          return (current, SavedViewNameCheck.ok);
        }
        final check = current.checkName(name, exceptId: id);
        if (check != SavedViewNameCheck.ok) return (current, check);
        return (current.renamed(id, name), check);
      });

  /// Removes view [id]; returns it and its place for Undo, or null when it was
  /// already gone.
  Future<({SavedView view, int index})?> delete(String id) => _apply((current) {
        final index = current.views.indexWhere((v) => v.id == id);
        if (index < 0) return (current, null);
        final view = current.views[index];
        return (current.removed(id), (view: view, index: index));
      });

  /// Undo of [delete]: puts [view] back at [index] unless a view with its id
  /// or name exists meanwhile or the list is full. Returns whether it did.
  Future<bool> restore(SavedView view, int index) => _apply((current) {
        if (current.byId(view.id) != null ||
            current.checkName(view.name) != SavedViewNameCheck.ok) {
          return (current, false);
        }
        return (current.inserted(view, index), true);
      });
}

final savedViewsProvider =
    AsyncNotifierProvider<SavedViewsController, SavedViews>(
  SavedViewsController.new,
);
