/// Deterministic ids for the P5 tables whose rows are identified by what they
/// say rather than by when they were made: the three membership tables and the
/// built-in templates.
///
/// A membership id derived from its pair means two devices that tag the same
/// note offline write the same row (one row after the merge, and removing then
/// adding again revives the same row). Built-in templates are seeded by every
/// device; deterministic ids make those seeds one row, not one per device.
///
/// **Frozen.** Changing the namespace or a key format changes every id already
/// written on every device, so the same fact would exist twice after the next
/// sync.
library;

import 'package:tf_domain/tf_domain.dart';

final Uuid _notesNamespace = Uuid.parse('7b1d2c9e-5a43-4e08-9d6f-2c8a1e7f3b55');

String _v5(String table, List<String> key) {
  for (final part in key) {
    if (part.isEmpty || part.contains('|')) {
      throw ArgumentError.value(key, 'key', 'a part is empty or contains "|"');
    }
  }
  return Uuid.v5(_notesNamespace, '$table|${key.join('|')}').toString();
}

/// The membership of [tagId] on the note [noteId].
String noteTagId(String noteId, String tagId) =>
    _v5('note_tags', [noteId, tagId]);

/// The link between the note [noteId] and the task [taskId].
String noteTaskLinkId(String noteId, String taskId) =>
    _v5('note_task_links', [noteId, taskId]);

/// The membership of [tagId] on the reading item [itemId].
String readingItemTagId(String itemId, String tagId) =>
    _v5('reading_item_tags', [itemId, tagId]);

/// The built-in template with the stable [key] (`weekly-review`).
String builtinTemplateId(String key) => _v5('templates', ['builtin', key]);

/// Item number [position] (from 0) of the built-in template [key].
String builtinTemplateItemId(String key, int position) =>
    _v5('template_items', ['builtin', key, '$position']);
