/// Task numbers.
///
/// Data keeps `<prefix>-<n>`, where the prefix is two characters derived from
/// the device (tf_data's `TaskNumberAllocator`: first two characters of the
/// device discriminator, upper-cased), so two devices never mint the same
/// number. The UI shows `TASK-<n>` and hides the prefix.
library;

final class TaskNumber implements Comparable<TaskNumber> {
  TaskNumber(this.number, {String? prefix}) : prefix = prefix?.toUpperCase() {
    if (number < 1) {
      throw ArgumentError.value(number, 'number', 'must be at least 1');
    }
    final p = this.prefix;
    if (p != null && !_prefixPattern.hasMatch(p)) {
      throw ArgumentError.value(prefix, 'prefix', 'must be two letters/digits');
    }
  }

  /// Parses the stored form (`A3-42`), the displayed form (`TASK-42`) or a
  /// bare legacy number (`42`). Returns null for anything else.
  static TaskNumber? tryParse(String text) {
    final s = text.trim();
    final bare = int.tryParse(s);
    if (bare != null && _digits.hasMatch(s)) {
      return bare >= 1 ? TaskNumber(bare) : null;
    }
    final match = _full.firstMatch(s);
    if (match == null) return null;
    final n = int.parse(match.group(2)!);
    if (n < 1) return null;
    final prefix = match.group(1)!.toUpperCase();
    return prefix == 'TASK' ? TaskNumber(n) : TaskNumber(n, prefix: prefix);
  }

  factory TaskNumber.parse(String text) =>
      tryParse(text) ?? (throw FormatException('Not a task number', text));

  static final RegExp _digits = RegExp(r'^\d+$');
  static final RegExp _full = RegExp(r'^([A-Za-z0-9]{2}|TASK|task)-(\d+)$');
  static final RegExp _prefixPattern = RegExp(r'^[A-Z0-9]{2}$');

  /// Device prefix, upper-case, or null for a displayed/legacy number.
  final String? prefix;
  final int number;

  /// The stored form, `A3-42`. Without a prefix this is just the display
  /// form, because a prefix-less number must never be written to the database.
  String get data => prefix == null ? display : '$prefix-$number';

  /// What the UI shows: `TASK-42`.
  String get display => 'TASK-$number';

  @override
  int compareTo(TaskNumber other) => number != other.number
      ? number.compareTo(other.number)
      : (prefix ?? '').compareTo(other.prefix ?? '');

  @override
  bool operator ==(Object other) =>
      other is TaskNumber && other.prefix == prefix && other.number == number;

  @override
  int get hashCode => Object.hash(prefix, number);

  @override
  String toString() => data;
}
