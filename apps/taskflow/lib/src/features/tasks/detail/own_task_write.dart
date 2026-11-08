/// How a section of the task detail writes to the task row itself.
///
/// Votes and custom field values live in their own tables, but the assignee
/// and story points are columns of the task, so a write moves the task's hlc.
/// The detail panel guards its own writes with the hlc it last saw and shows a
/// "changed elsewhere" banner for a row it did not write. A section therefore
/// never writes the task directly: it hands the write to the panel, which runs
/// it in its serial queue and registers the hlc the write returns as its own.
library;

/// Runs [op] in the panel's write queue. [op] returns the task's new hlc (or
/// null when nothing was written). Throws what [op] throws.
typedef OwnTaskWrite = Future<void> Function(Future<String?> Function() op);
