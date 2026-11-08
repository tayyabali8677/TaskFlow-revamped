/// When a note gets a version snapshot, and which old ones to thin out.
///
/// Versions are append-only facts (class 2) and also where the loser of a
/// concurrent edit is kept (class 6), so the policy errs toward keeping.
///
/// ### Snapshot rule
///
/// Snapshot when the body **changed** since the newest version, and at least
/// one of:
///
/// - there is no version yet, or the newest is older than [snapshotInterval]
///   (5 minutes);
/// - at least [snapshotChangedChars] (400) characters of text changed;
/// - the reason is `manual` or `pre_restore` (the user asked, or restore must
///   be reversible: S-54);
///
/// A `conflict_loser` is always kept when it differs from the newest version:
/// that is the "nothing is ever lost" guarantee.
///
/// "Characters changed" is measured on the derived plain text, as the larger
/// of the removed and the inserted run after trimming the common prefix and
/// suffix. Replacing 400 characters with 400 different ones counts 400, not
/// 800. A formatting-only change leaves the plain text alone (0 characters)
/// and so only snapshots by time or by request.
///
/// ### Retention (run by a maintenance job, never on the save path)
///
/// 1. Versions older than [thinAfter] (30 days) are thinned to the newest one
///    per calendar day.
/// 2. Of what remains, at most [maxVersions] (100) newest are kept.
/// 3. `conflict_loser` versions are exempt from both and not counted: they
///    are rare, and they are the user's own writing.
///
/// Days are cut at [utcOffsetMinutes] from UTC (default 0) so the result is
/// reproducible on every device; pass the device offset for local days.
library;

import 'note_document.dart';
import 'delta_text.dart';

enum VersionReason {
  autosave('autosave'),
  manual('manual'),
  preRestore('pre_restore'),
  conflictLoser('conflict_loser');

  const VersionReason(this.dbValue);
  final String dbValue;

  static VersionReason fromDb(String value) => values.firstWhere(
    (r) => r.dbValue == value,
    orElse: () =>
        throw ArgumentError.value(value, 'value', 'unknown version reason'),
  );
}

/// The newest stored version of a note, as the policy needs to see it.
final class LastVersion {
  const LastVersion({required this.savedAt, required this.body});

  /// Unix milliseconds.
  final int savedAt;
  final String body;
}

/// A stored version, for retention.
final class VersionStub {
  const VersionStub({
    required this.id,
    required this.savedAt,
    required this.reason,
  });

  final String id;

  /// Unix milliseconds.
  final int savedAt;
  final VersionReason reason;
}

abstract final class VersionPolicy {
  static const Duration snapshotInterval = Duration(minutes: 5);
  static const int snapshotChangedChars = 400;
  static const int maxVersions = 100;
  static const Duration thinAfter = Duration(days: 30);

  /// Whether saving [newBody] at [nowMillis] should also write a version.
  static bool shouldSnapshot({
    required String newBody,
    required int nowMillis,
    required VersionReason reason,
    LastVersion? last,
    String format = bodyFormatDeltaV1,
  }) {
    if (last != null && last.body == newBody) return false;
    if (last == null) return true;
    if (reason == VersionReason.manual ||
        reason == VersionReason.preRestore ||
        reason == VersionReason.conflictLoser) {
      return true;
    }
    if (nowMillis - last.savedAt > snapshotInterval.inMilliseconds) {
      return true;
    }
    return changedChars(last.body, newBody, format: format) >=
        snapshotChangedChars;
  }

  /// The size of the edit between two bodies; see the library comment.
  static int changedChars(
    String before,
    String after, {
    String format = bodyFormatDeltaV1,
  }) {
    final a =
        (NoteDocument.tryParse(before, format: format) ??
                NoteDocument.fromPlainText(before))
            .plainText
            .runes
            .toList(growable: false);
    final b =
        (NoteDocument.tryParse(after, format: format) ??
                NoteDocument.fromPlainText(after))
            .plainText
            .runes
            .toList(growable: false);
    var prefix = 0;
    while (prefix < a.length && prefix < b.length && a[prefix] == b[prefix]) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < a.length - prefix &&
        suffix < b.length - prefix &&
        a[a.length - 1 - suffix] == b[b.length - 1 - suffix]) {
      suffix++;
    }
    final removed = a.length - prefix - suffix;
    final inserted = b.length - prefix - suffix;
    return removed > inserted ? removed : inserted;
  }

  /// The ids to tombstone, oldest first, given every stored version of one
  /// note.
  static List<String> planRetention(
    Iterable<VersionStub> versions, {
    required int nowMillis,
    int utcOffsetMinutes = 0,
  }) {
    final cutoff = nowMillis - thinAfter.inMilliseconds;
    int order(VersionStub a, VersionStub b) {
      final bySaved = b.savedAt.compareTo(a.savedAt); // newest first
      return bySaved != 0 ? bySaved : b.id.compareTo(a.id);
    }

    final candidates =
        versions.where((v) => v.reason != VersionReason.conflictLoser).toList()
          ..sort(order);

    final remove = <String>{};
    final keptDays = <int>{};
    final survivors = <VersionStub>[];
    for (final v in candidates) {
      if (v.savedAt >= cutoff) {
        survivors.add(v);
        continue;
      }
      final day = _dayNumber(v.savedAt, utcOffsetMinutes);
      if (keptDays.add(day)) {
        survivors.add(v);
      } else {
        remove.add(v.id);
      }
    }
    for (var i = maxVersions; i < survivors.length; i++) {
      remove.add(survivors[i].id);
    }

    final removed = candidates.where((v) => remove.contains(v.id)).toList()
      ..sort((a, b) => order(b, a)); // oldest first
    return [for (final v in removed) v.id];
  }

  static int _dayNumber(int millis, int offsetMinutes) {
    final shifted = millis + offsetMinutes * 60000;
    // Floor division so pre-epoch values land on the earlier day.
    return (shifted - shifted % Duration.millisecondsPerDay) ~/
        Duration.millisecondsPerDay;
  }
}
