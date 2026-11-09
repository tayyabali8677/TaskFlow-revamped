/// Searching notes (P5-T12, S-51, S-83).
///
/// Reads the derived FTS5 index `notes_fts` (see `NoteIndexer`). The index uses
/// the trigram tokenizer, so a term of three or more characters matches any
/// substring of a title or of the plain text of a body, case-insensitively,
/// which is also how prefixes are served and the only thing that works for
/// Chinese and Japanese text. Terms of one or two characters cannot use the
/// index; they are answered with `LIKE` over the same table (a scan of at most
/// a few thousand short rows).
///
/// Every result is joined to the live `notes` row, so a deleted note can never
/// be returned even by a stale index entry. Without FTS5 in the SQLite build
/// (or with [forceScan], for tests) the repository scans the bodies instead:
/// slower, same answers.
///
/// Normalisation (P9-T05): the index holds [foldText] of the title and of the
/// body, and every query term is folded the same way, so tashkeel, Arabic and
/// Urdu yeh/kaf/heh variants and Latin accents never decide a match. The text
/// shown (title, snippet, highlights) always comes from the note itself.
///
/// Ranking: `bm25` with the title weighted eight times the body, then most
/// recently edited. Highlights and snippets are computed here from the plain
/// text, not by SQLite, so they are identical on both paths.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'note_folder_repository.dart';
import 'note_indexer.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// One search result.
final class NoteSearchHit {
  const NoteSearchHit({
    required this.note,
    required this.score,
    required this.snippet,
    required this.highlights,
    required this.inTitle,
  });

  final NoteRow note;

  /// Higher is better; comparable only within one result list.
  final double score;

  /// A window of the plain text around the first match (or the start of the
  /// note when only the title matched).
  final String snippet;

  /// `[start, end)` ranges of [snippet] that match the query.
  final List<(int, int)> highlights;

  /// Whether the title contains a term.
  final bool inTitle;
}

/// Searches `notes`.
final class NoteSearchRepository {
  NoteSearchRepository(
    this._db,
    this._sync,
    this._tombstones, {
    NoteIndexer? indexer,
    this.forceScan = false,
  }) : _indexer = indexer ?? NoteIndexer(_db);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;
  final NoteIndexer _indexer;

  /// Always scan bodies instead of using the FTS index (tests the fallback).
  final bool forceScan;

  /// The shortest term the trigram index can serve.
  static const int minIndexedTermLength = 3;

  /// The most terms one query is searched for. A pasted paragraph would
  /// otherwise build an SQL expression SQLite refuses (depth 1000).
  static const int maxTerms = 16;

  /// The longest term kept, in code points.
  static const int maxTermLength = 256;

  static final RegExp _controls =
      RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F]');

  /// The terms of [query]: control characters (a NUL ends an SQLite string)
  /// read as spaces, split on whitespace, lower-cased, de-duplicated, at most
  /// [maxTerms] of at most [maxTermLength] code points.
  static List<String> termsOf(String query) {
    final clean = query.replaceAll(_controls, ' ');
    final out = <String>{};
    for (final t in clean.trim().toLowerCase().split(RegExp(r'\s+'))) {
      if (t.isEmpty) continue;
      final runes = t.runes.toList(growable: false);
      out.add(runes.length > maxTermLength
          ? String.fromCharCodes(runes.sublist(0, maxTermLength))
          : t);
      if (out.length == maxTerms) break;
    }
    return out.toList();
  }

  /// [termsOf] with every term passed through [foldText] (what the index
  /// holds); terms that fold to nothing (a lone diacritic) are dropped.
  static List<String> foldedTermsOf(String query) {
    final out = <String>{};
    for (final t in termsOf(query)) {
      final f = foldText(t);
      if (f.isNotEmpty) out.add(f);
    }
    return out.toList();
  }

  /// Every spelling of [term] (at most two code points) with each character
  /// in lower or upper case. SQLite's `LIKE` folds only ASCII, so a short term
  /// in another script (`é`, `пр`) is matched against these.
  static List<String> caseVariants(String term) {
    var out = <String>[''];
    for (final r in term.runes) {
      final c = String.fromCharCode(r);
      final forms = {c, c.toLowerCase(), c.toUpperCase()};
      out = [
        for (final prefix in out)
          for (final form in forms) '$prefix$form',
      ];
    }
    return out;
  }

  /// Notes matching every term of [query], best first, at most [limit]. A
  /// blank query returns nothing (it is not "everything"). [folderId] and
  /// [tagId] narrow the search like the list filters do.
  Future<List<NoteSearchHit>> search(
    String query, {
    int limit = 20,
    String? folderId,
    bool includeSubfolders = false,
    String? tagId,
  }) async {
    final terms = foldedTermsOf(query);
    if (terms.isEmpty || limit <= 0) return const [];
    final allowed = await _allowedFolders(folderId, includeSubfolders);
    final rows = forceScan || !await _indexer.ftsAvailable
        ? await _scan(terms, tagId, allowed)
        : await _indexed(terms, tagId, allowed, limit);
    rows.sort((a, b) {
      final c = b.score.compareTo(a.score);
      if (c != 0) return c;
      final u = b.note.updatedAt.compareTo(a.note.updatedAt);
      return u != 0 ? u : a.note.id.compareTo(b.note.id);
    });
    return rows.take(limit).toList(growable: false);
  }

  /// Notes for a `[[` link picker: titles that start with [query] first, then
  /// titles that contain it, then (for a blank query) the most recently
  /// edited. Not the full-text index: this is a title lookup.
  Future<List<NoteRow>> pickByTitle(
    String query, {
    int limit = 10,
    String? excludeId,
  }) async {
    // Folded in Dart: SQLite's lower() and LIKE know only ASCII, so a title
    // such as "École" or "Привет" would never match what was typed.
    final q = query.trim().toLowerCase();
    final candidates = await _db.customSelect(
      'SELECT id, title FROM notes WHERE deleted_at IS NULL '
      'AND (? IS NULL OR id <> ?) ORDER BY updated_at DESC, id',
      variables: [Variable<String>(excludeId), Variable<String>(excludeId)],
      readsFrom: {_db.notes},
    ).get();
    final starts = <String>[];
    final contains = <String>[];
    for (final r in candidates) {
      final title = r.read<String>('title').toLowerCase();
      if (q.isEmpty || title.startsWith(q)) {
        starts.add(r.read<String>('id'));
      } else if (title.contains(q)) {
        contains.add(r.read<String>('id'));
      }
    }
    final ids = [...starts, ...contains].take(limit).toList();
    if (ids.isEmpty) return const [];
    final rows = await _db.customSelect(
      'SELECT * FROM notes WHERE id IN (${List.filled(ids.length, '?').join(', ')})',
      variables: [for (final id in ids) Variable<String>(id)],
      readsFrom: {_db.notes},
    ).get();
    final byId = {
      for (final r in rows) r.read<String>('id'): _db.notes.map(r.data),
    };
    return [for (final id in ids) byId[id]!];
  }

  // ── the indexed path ────────────────────────────────────────────────────

  Future<List<NoteSearchHit>> _indexed(
    List<String> terms,
    String? tagId,
    Set<String>? allowed,
    int limit,
  ) async {
    final long = [
      for (final t in terms)
        if (t.runes.length >= minIndexedTermLength) t,
    ];
    final short = [
      for (final t in terms)
        if (t.runes.length < minIndexedTermLength) t,
    ];
    final where = <String>['n.deleted_at IS NULL'];
    final vars = <Variable<Object>>[];
    if (long.isNotEmpty) {
      where.add('notes_fts MATCH ?');
      vars.add(Variable<String>(
        long.map((t) => '"${t.replaceAll('"', '""')}"').join(' AND '),
      ));
    }
    for (final t in short) {
      // The index text is folded and lower-cased in Dart, so the term is
      // matched as it is; only `%`, `_` and the backslash need escaping.
      final like = '%${_escapeLike(t)}%';
      where.add("(notes_fts.title LIKE ? ESCAPE '\\' "
          "OR notes_fts.body LIKE ? ESCAPE '\\')");
      vars
        ..add(Variable<String>(like))
        ..add(Variable<String>(like));
    }
    _scope(where, vars, tagId, allowed);
    final rank = long.isEmpty ? '0.0' : 'bm25(notes_fts, 8.0, 1.0)';
    // The order is decided here and only the best [limit] rows leave SQLite
    // (a common word matches thousands of notes; their text and snippets are
    // not needed): a title that contains a term first, then relevance.
    final inTitle = terms.map((_) => 'instr(notes_fts.title, ?) > 0');
    final titleVars = [for (final t in terms) Variable<String>(t)];
    final rows = await _db.customSelect(
      'SELECT n.*, $rank AS rank FROM notes_fts JOIN notes n ON n.id = notes_fts.note_id '
      'WHERE ${where.join(' AND ')} '
      'ORDER BY (${inTitle.join(' OR ')}) DESC, $rank, n.updated_at DESC, '
      'n.id LIMIT ?',
      variables: [...vars, ...titleVars, Variable<int>(limit)],
      readsFrom: {_db.notes, _db.noteTags},
    ).get();
    return [
      for (final r in rows)
        _hitOf(
          _db.notes.map(r.data),
          terms,
          // bm25 is negative, more negative is better.
          -r.read<double>('rank'),
        ),
    ];
  }

  // ── the scanning path ───────────────────────────────────────────────────

  Future<List<NoteSearchHit>> _scan(
    List<String> terms,
    String? tagId,
    Set<String>? allowed,
  ) async {
    final where = <String>['n.deleted_at IS NULL'];
    final vars = <Variable<Object>>[];
    _scope(where, vars, tagId, allowed);
    final rows = await _db.customSelect(
      'SELECT n.* FROM notes n WHERE ${where.join(' AND ')}',
      variables: vars,
      readsFrom: {_db.notes, _db.noteTags},
    ).get();
    final out = <NoteSearchHit>[];
    for (final r in rows) {
      final note = _db.notes.map(r.data);
      final plain = NoteIndexer.documentOf(note).plainText;
      final title = foldText(note.title);
      final body = foldText(plain);
      if (terms.every((t) => title.contains(t) || body.contains(t))) {
        out.add(_hit(note, note.title, plain, terms, 0));
      }
    }
    return out;
  }

  // ── shared ──────────────────────────────────────────────────────────────

  void _scope(
    List<String> where,
    List<Variable<Object>> vars,
    String? tagId,
    Set<String>? allowed,
  ) {
    if (tagId != null) {
      where.add('n.id IN (SELECT note_id FROM note_tags '
          'WHERE tag_id = ? AND deleted_at IS NULL)');
      vars.add(Variable<String>(tagId));
    }
    if (allowed != null) {
      if (allowed.isEmpty) {
        where.add('0');
      } else {
        where.add(
            'n.folder_id IN (${List.filled(allowed.length, '?').join(', ')})');
        vars.addAll([for (final id in allowed) Variable<String>(id)]);
      }
    }
  }

  Future<Set<String>?> _allowedFolders(
      String? folderId, bool subfolders) async {
    if (folderId == null) return null;
    final tree = await NoteFolderRepository(_db, _sync, _tombstones).tree();
    if (!tree.contains(folderId)) return const {};
    return {folderId, if (subfolders) ...tree.descendants(folderId)};
  }

  NoteSearchHit _hitOf(NoteRow note, List<String> terms, double bm25) => _hit(
        note,
        note.title,
        NoteIndexer.documentOf(note).plainText,
        terms,
        bm25,
      );

  /// [terms] are folded; [title] and [plain] are the note's own text.
  NoteSearchHit _hit(
    NoteRow note,
    String title,
    String plain,
    List<String> terms,
    double bm25,
  ) {
    final foldedTitle = foldText(title);
    final inTitle = terms.any(foldedTitle.contains);
    final (snippet, highlights) = _snippet(plain, terms);
    // Title hits outrank body hits whatever the index said; the rest of the
    // order is the index's.
    return NoteSearchHit(
      note: note,
      score: (inTitle ? 1000 : 0) + bm25,
      snippet: snippet,
      highlights: highlights,
      inTitle: inTitle,
    );
  }

  static (String, List<(int, int)>) _snippet(String plain, List<String> terms) {
    final text = plain.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return ('', const []);
    final folded = foldWithOffsets(text);
    final pattern = RegExp(terms.map(RegExp.escape).join('|'));
    // Matches are found in the folded text and mapped back to the original.
    final matches = <(int, int)>[
      for (final m in pattern.allMatches(folded.text))
        if (m.end > m.start) folded.sourceRange(m.start, m.end),
    ];
    const before = 24;
    const after = 80;
    var start = 0;
    if (matches.isNotEmpty && matches.first.$1 > before) {
      start = matches.first.$1 - before;
    }
    var end = start + before + after;
    if (end > text.length) end = text.length;
    // Never cut a surrogate pair in half.
    if (start > 0 && _isLowSurrogate(text.codeUnitAt(start))) start--;
    if (end < text.length && _isLowSurrogate(text.codeUnitAt(end))) end--;
    final window = text.substring(start, end);
    final prefix = start > 0 ? '…' : '';
    final suffix = end < text.length ? '…' : '';
    final highlights = <(int, int)>[
      for (final m in matches)
        if (m.$1 >= start && m.$2 <= end)
          (prefix.length + m.$1 - start, prefix.length + m.$2 - start),
    ];
    return ('$prefix$window$suffix', highlights);
  }

  static bool _isLowSurrogate(int unit) => unit >= 0xDC00 && unit <= 0xDFFF;

  static String _escapeLike(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');
}
