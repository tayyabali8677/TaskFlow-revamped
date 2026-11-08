/// What a database or file-system failure means for a person, recognised
/// without showing any of its text.
///
/// SQLite and the operating system word these failures in many ways (and Drift
/// wraps them), so the check reads the error's description for the few phrases
/// and result-code names that mean "the file is damaged" or "there is no room
/// left". The description is only read here, never shown: callers put their
/// own plain-language text on screen.
library;

/// The disk or the database has no room left, so no write can succeed.
bool isStorageFullError(Object error) {
  final text = '$error'.toLowerCase();
  return text.contains('database or disk is full') ||
      text.contains('sqlite_full') ||
      text.contains('no space left on device') ||
      text.contains('not enough space on the disk') ||
      text.contains('disk full') ||
      text.contains('errno = 28') ||
      text.contains('errno = 112');
}

/// The file is there but SQLite cannot read it as a database.
bool isCorruptDatabaseError(Object error) {
  final text = '$error'.toLowerCase();
  return text.contains('database disk image is malformed') ||
      text.contains('file is not a database') ||
      text.contains('file is encrypted or is not a database') ||
      text.contains('malformed database schema') ||
      text.contains('sqlite_corrupt') ||
      text.contains('sqlite_notadb');
}

/// How a failure to open the database at launch is presented.
enum StartupProblem { corrupt, storageFull, other }

StartupProblem classifyStartupError(Object error) {
  if (isStorageFullError(error)) return StartupProblem.storageFull;
  if (isCorruptDatabaseError(error)) return StartupProblem.corrupt;
  return StartupProblem.other;
}
