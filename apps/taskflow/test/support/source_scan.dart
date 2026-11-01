/// Shared by the source-scanning tests (architecture boundary, hard-coded text,
/// ARB conventions): comment stripping and the list of app source files.
library;

import 'dart:io';

/// [source] with `//` and `/* */` comments removed, newlines kept so offsets
/// still map to the same line numbers.
String stripComments(String source) {
  return source.replaceAllMapped(
    RegExp(r'/\*[\s\S]*?\*/|//[^\n]*'),
    (m) => m[0]!.replaceAll(RegExp(r'[^\n]'), ''),
  );
}

/// 1-based line number of [offset] in [text].
int lineOf(String text, int offset) =>
    '\n'.allMatches(text.substring(0, offset)).length + 1;

/// Every hand-written `.dart` file under `lib/` as `(path, source)`, paths
/// relative to the app with forward slashes. Generated code (`*.g.dart`,
/// `lib/l10n/gen/`) is left out.
Iterable<(String, String)> appSourceFiles() sync* {
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final path = entity.path.replaceAll(r'\', '/');
    if (path.startsWith('lib/l10n/gen/') || path.endsWith('.g.dart')) continue;
    yield (path, entity.readAsStringSync());
  }
}
