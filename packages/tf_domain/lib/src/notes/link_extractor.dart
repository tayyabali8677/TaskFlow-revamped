/// Finding what a note points at.
///
/// Targets are `taskflow://note/<id>` and `taskflow://task/<id>`. They come
/// from three places, in document order, de-duplicated:
///
/// 1. `link` attributes whose value is a `taskflow://` address;
/// 2. link-card embeds (`{"insert": {"note": "<id>"}}` and `task`);
/// 3. a `taskflow://` address typed or pasted into the text.
///
/// Backlinks and the task-link count are derived from this, never stored.
library;

import 'delta_text.dart';

final RegExp _address = RegExp(
  r'taskflow://(note|task)/([A-Za-z0-9][A-Za-z0-9_-]*)',
  caseSensitive: false,
);

/// The outgoing links of a note.
final class NoteLinks {
  const NoteLinks({required this.refs, required this.urls});

  /// Notes and tasks, in order of first appearance, no duplicates.
  final List<NoteRef> refs;

  /// External `http`, `https` and `mailto` links, in order, no duplicates.
  final List<String> urls;

  List<String> get noteIds => [
        for (final r in refs)
          if (r.kind == 'note') r.id,
      ];

  List<String> get taskIds => [
        for (final r in refs)
          if (r.kind == 'task') r.id,
      ];

  static const empty = NoteLinks(refs: [], urls: []);
}

/// Parses one `taskflow://` address. Null when [address] is not one.
NoteRef? parseNoteAddress(String address) {
  final match = _address.matchAsPrefix(address.trim());
  if (match == null) return null;
  final rest = address.trim().substring(match.end);
  // Allow a trailing query or fragment, nothing else.
  if (rest.isNotEmpty && !rest.startsWith('?') && !rest.startsWith('#')) {
    return null;
  }
  return NoteRef(match.group(1)!.toLowerCase(), match.group(2)!);
}

/// Extracts the links from already-parsed [blocks].
NoteLinks extractLinks(List<NoteBlock> blocks) {
  final refs = <NoteRef>{};
  final urls = <String>{};

  void addRef(NoteRef ref) => refs.add(ref);

  for (final block in blocks) {
    for (final href in block.hrefs) {
      final ref = parseNoteAddress(href);
      if (ref != null) {
        addRef(ref);
      } else if (_isExternal(href)) {
        urls.add(href.trim());
      }
    }
    block.refs.forEach(addRef);
    for (final match in _address.allMatches(block.text)) {
      addRef(NoteRef(match.group(1)!.toLowerCase(), match.group(2)!));
    }
  }
  return NoteLinks(
      refs: List.unmodifiable(refs), urls: List.unmodifiable(urls));
}

bool _isExternal(String href) {
  final lower = href.trim().toLowerCase();
  return lower.startsWith('http://') ||
      lower.startsWith('https://') ||
      lower.startsWith('mailto:');
}
