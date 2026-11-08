/// A line diff of two plain texts, for comparing a saved version with the
/// current note or with another version (S-54). Pure Dart.
///
/// Common leading and trailing lines are peeled off first, then the middle is
/// matched by longest common subsequence. When the middle is too big for that
/// to be cheap, it is reported as one removed block and one added block
/// instead of freezing the screen.
library;

enum DiffKind { same, added, removed }

final class DiffLine {
  const DiffLine(this.kind, this.text);

  final DiffKind kind;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is DiffLine && other.kind == kind && other.text == text;

  @override
  int get hashCode => Object.hash(kind, text);

  @override
  String toString() => '${switch (kind) {
        DiffKind.same => ' ',
        DiffKind.added => '+',
        DiffKind.removed => '-',
      }}$text';
}

/// Largest middle (lines of [from] times lines of [to]) matched exactly.
const int maxDiffCells = 4000000;

/// The lines that turn [from] into [to].
List<DiffLine> diffLines(String from, String to) {
  final a = from.isEmpty ? <String>[] : from.split('\n');
  final b = to.isEmpty ? <String>[] : to.split('\n');
  var start = 0;
  while (start < a.length && start < b.length && a[start] == b[start]) {
    start++;
  }
  var endA = a.length;
  var endB = b.length;
  while (endA > start && endB > start && a[endA - 1] == b[endB - 1]) {
    endA--;
    endB--;
  }
  final out = <DiffLine>[
    for (var i = 0; i < start; i++) DiffLine(DiffKind.same, a[i]),
  ];
  final midA = a.sublist(start, endA);
  final midB = b.sublist(start, endB);
  if (midA.length * midB.length > maxDiffCells) {
    out
      ..addAll(midA.map((l) => DiffLine(DiffKind.removed, l)))
      ..addAll(midB.map((l) => DiffLine(DiffKind.added, l)));
  } else {
    out.addAll(_lcs(midA, midB));
  }
  for (var i = endA; i < a.length; i++) {
    out.add(DiffLine(DiffKind.same, a[i]));
  }
  return out;
}

List<DiffLine> _lcs(List<String> a, List<String> b) {
  final n = a.length;
  final m = b.length;
  if (n == 0) return [for (final l in b) DiffLine(DiffKind.added, l)];
  if (m == 0) return [for (final l in a) DiffLine(DiffKind.removed, l)];
  // table[i][j]: length of the LCS of a[i..] and b[j..].
  final table = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      table[i][j] = a[i] == b[j]
          ? table[i + 1][j + 1] + 1
          : (table[i + 1][j] >= table[i][j + 1]
              ? table[i + 1][j]
              : table[i][j + 1]);
    }
  }
  final out = <DiffLine>[];
  var i = 0;
  var j = 0;
  while (i < n && j < m) {
    if (a[i] == b[j]) {
      out.add(DiffLine(DiffKind.same, a[i]));
      i++;
      j++;
    } else if (table[i + 1][j] >= table[i][j + 1]) {
      out.add(DiffLine(DiffKind.removed, a[i++]));
    } else {
      out.add(DiffLine(DiffKind.added, b[j++]));
    }
  }
  while (i < n) {
    out.add(DiffLine(DiffKind.removed, a[i++]));
  }
  while (j < m) {
    out.add(DiffLine(DiffKind.added, b[j++]));
  }
  return out;
}

/// Whether [lines] contain any change.
bool hasChanges(List<DiffLine> lines) =>
    lines.any((l) => l.kind != DiffKind.same);
