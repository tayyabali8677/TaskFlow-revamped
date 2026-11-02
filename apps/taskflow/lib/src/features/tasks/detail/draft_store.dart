/// Unsaved text from a task detail that could not be written, kept in memory
/// by task id so it outlives the panel that held it.
///
/// The rule: text the person typed is never lost silently. When the detail
/// closes (a pop, a drawer close, a destination switch) while its notes or
/// title cannot be saved (the write failed, the task changed elsewhere, the
/// task was deleted), the text is parked here, a toast says so, and the next
/// time that task's detail opens it offers to restore or discard it.
///
/// Session-only on purpose: it is a safety net for the gap between a failed
/// write and the person's next look, not a second copy of the data.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Why the text is parked.
enum DraftReason { saveFailed, conflict, taskDeleted }

/// One task's parked text. A null field was not being edited.
@immutable
final class ParkedText {
  const ParkedText({this.title, this.notes, required this.reason});

  final String? title;
  final String? notes;
  final DraftReason reason;

  bool get isEmpty => title == null && notes == null;

  /// This draft minus the fields that were saved ([title], [notes] non-null),
  /// or null when nothing is left.
  ParkedText? without(String? savedTitle, String? savedNotes) {
    final left = ParkedText(
      title: savedTitle != null ? null : title,
      notes: savedNotes != null ? null : notes,
      reason: reason,
    );
    return left.isEmpty ? null : left;
  }

  /// This draft with [newer] laid over it (a field present in [newer] wins).
  ParkedText merge(ParkedText newer) => ParkedText(
        title: newer.title ?? title,
        notes: newer.notes ?? notes,
        reason: newer.reason,
      );
}

/// In-memory drafts by task id. Notifies when a draft is added or removed.
class ParkedTextStore extends ChangeNotifier {
  final Map<String, ParkedText> _drafts = {};

  ParkedText? of(String taskId) => _drafts[taskId];

  bool get isEmpty => _drafts.isEmpty;

  /// Parks [draft] for [taskId], laid over any draft already parked there.
  /// Returns what is now stored (pass it to [clearIfSame] once the text is
  /// saved), or null for an empty draft.
  ParkedText? keep(String taskId, ParkedText draft) {
    if (draft.isEmpty) return null;
    final old = _drafts[taskId];
    final stored = old == null ? draft : old.merge(draft);
    _drafts[taskId] = stored;
    notifyListeners();
    return stored;
  }

  /// Removes the draft of [taskId] (restored, discarded or saved).
  void clear(String taskId) {
    if (_drafts.remove(taskId) != null) notifyListeners();
  }

  /// A parked text was saved. If [stored] (what [keep] returned) is still the
  /// parked draft it is replaced by [remaining] (what was parked before and
  /// was not saved), or removed. A draft parked since by anything else is left
  /// alone.
  void resolve(String taskId, ParkedText? stored, {ParkedText? remaining}) {
    if (stored == null || !identical(_drafts[taskId], stored)) return;
    if (remaining == null) {
      clear(taskId);
    } else {
      _drafts[taskId] = remaining;
      notifyListeners();
    }
  }
}

/// The app's one draft store.
final parkedTextStoreProvider = Provider<ParkedTextStore>((ref) {
  final store = ParkedTextStore();
  ref.onDispose(store.dispose);
  return store;
});
