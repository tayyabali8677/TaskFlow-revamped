/// "Today's note" (S-04): the one note per calendar day.
///
/// The note is found by its **title**, the local date in ISO form
/// (`2026-11-15`), inside a top-level folder named [dailyFolderName]. The title
/// is the same text in every language and every date format on purpose: it is
/// the key, so changing the app language or the number format can never make a
/// second note for the same day. Both are created on first use and found
/// afterwards, so asking twice (a double tap, the palette and the Today link,
/// two devices that synced) opens the same note.
///
/// Everything goes through the note repositories. Creating offers an Undo that
/// is **guarded**: it runs only while the note still carries the clock the
/// create stamped (nobody typed in it, moved it or renamed it), and then
/// removes the note and, when this call made the folder, the empty folder.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// The folder the daily notes live in. Stored data, not interface text: it is
/// not translated, so the folder is found again in any language.
const String dailyFolderName = 'Daily'; // l10n-ignore: stored folder name

/// The title of the note for [day]: ISO `yyyy-mm-dd`.
String dailyNoteTitle(LocalDate day) => day.toString();

/// What [DailyNoteService.findOrCreate] did.
final class DailyNoteOutcome {
  const DailyNoteOutcome({
    required this.note,
    required this.created,
    this.createdFolder,
  });

  final NoteRow note;

  /// False when the note already existed.
  final bool created;

  /// The folder this call created, if it did.
  final NoteFolderData? createdFolder;
}

class DailyNoteService {
  DailyNoteService(this._notes, this._folders);

  final NoteRepository _notes;
  final NoteFolderRepository _folders;

  /// Calls for the same day that overlap share one run, so two quick taps make
  /// one note.
  final Map<LocalDate, Future<DailyNoteOutcome>> _inFlight = {};

  Future<DailyNoteOutcome> findOrCreate(LocalDate day) {
    final running = _inFlight[day];
    if (running != null) return running;
    final run = _findOrCreate(day);
    _inFlight[day] = run;
    return run.whenComplete(() => _inFlight.remove(day));
  }

  Future<DailyNoteOutcome> _findOrCreate(LocalDate day) async {
    final title = dailyNoteTitle(day);
    var folder = await _dailyFolder();
    if (folder != null) {
      final existing = await _noteIn(folder.id, title);
      if (existing != null) {
        return DailyNoteOutcome(note: existing, created: false);
      }
    }
    NoteFolderData? madeFolder;
    if (folder == null) {
      madeFolder = folder = await _folders.create(name: dailyFolderName);
    }
    final note = await _notes.create(title: title, folderId: folder.id);
    return DailyNoteOutcome(
      note: note,
      created: true,
      createdFolder: madeFolder,
    );
  }

  /// The top-level "Daily" folder (the oldest when sync made two).
  Future<NoteFolderData?> _dailyFolder() async {
    final all = await _folders.list();
    final matches = [
      for (final f in all)
        if (f.parentId == null &&
            f.name.trim().toLowerCase() == dailyFolderName.toLowerCase())
          f,
    ]..sort((a, b) => a.id.compareTo(b.id));
    return matches.isEmpty ? null : matches.first;
  }

  /// The note called [title] in [folderId] (the oldest when sync made two).
  Future<NoteRow?> _noteIn(String folderId, String title) async {
    final rows = await _notes.list(
      filter: NoteFilter(folderId: folderId),
      sort: NoteSort.created,
      descending: false,
      pinnedFirst: false,
    );
    for (final n in rows) {
      if (n.title.trim() == title) return n;
    }
    return null;
  }

  /// Whether the note a create made is still exactly as the create left it.
  Future<bool> untouched(DailyNoteOutcome outcome) async {
    final note = await _notes.find(outcome.note.id);
    if (note == null || note.hlc != outcome.note.hlc) return false;
    final folder = outcome.createdFolder;
    if (folder != null) {
      final now = await _folders.find(folder.id);
      if (now == null || now.hlc != folder.hlc) return false;
    }
    return true;
  }

  /// Removes what [outcome] created. Call only after [untouched] said yes.
  Future<void> undoCreate(DailyNoteOutcome outcome) async {
    await _notes.delete(outcome.note.id);
    final folder = outcome.createdFolder;
    if (folder != null) await _folders.delete(folder.id);
  }
}
