/// A small ICU MessageFormat parser: enough to compare the structure of two
/// translations of one message and to rewrite their text without touching the
/// placeholders (P9-T01).
///
/// What it understands: `{name}`, `{name, type, style}`, and
/// `{name, plural|select|selectordinal, key{...} key{...}}` nested to any
/// depth, with ICU apostrophe quoting in "double optional" mode: `''` is one
/// apostrophe, and an apostrophe directly before `{` or `}` quotes up to the
/// next apostrophe; any other apostrophe is literal.
library;

/// A message that is not well-formed ICU.
final class IcuFormatException implements Exception {
  const IcuFormatException(this.message, this.offset);

  final String message;
  final int offset;

  @override
  String toString() => 'IcuFormatException: $message (at $offset)';
}

sealed class IcuNode {
  const IcuNode();
}

/// Literal text, kept exactly as written (quotes included) so a message can
/// be written back unchanged.
final class IcuText extends IcuNode {
  const IcuText(this.raw);
  final String raw;
}

/// `{name}` or `{name, type, style}`.
final class IcuArg extends IcuNode {
  const IcuArg(this.name, [this.format]);
  final String name;

  /// Everything after the name, for example `date, yMd`; null for `{name}`.
  final String? format;
}

/// `{name, plural, one{...} other{...}}` and the `select` forms.
final class IcuChoice extends IcuNode {
  const IcuChoice(this.name, this.kind, this.branches, [this.offset]);
  final String name;

  /// `plural`, `select` or `selectordinal`.
  final String kind;

  /// Branch key (`one`, `=0`, `other`) to its content, in source order.
  final List<MapEntry<String, List<IcuNode>>> branches;

  /// The `offset:N` of a plural, as written, or null.
  final String? offset;

  Iterable<String> get keys => branches.map((b) => b.key);
}

/// Parses [message]; throws [IcuFormatException] when it is malformed.
List<IcuNode> parseIcu(String message) {
  final p = _Parser(message);
  final nodes = p._nodes(topLevel: true);
  return nodes;
}

/// Every argument name [nodes] uses, branches included.
Set<String> icuArgNames(List<IcuNode> nodes) {
  final names = <String>{};
  void walk(List<IcuNode> list) {
    for (final n in list) {
      switch (n) {
        case IcuText():
          break;
        case IcuArg():
          names.add(n.name);
        case IcuChoice():
          names.add(n.name);
          for (final b in n.branches) {
            walk(b.value);
          }
      }
    }
  }

  walk(nodes);
  return names;
}

/// Every plural and select in [nodes], depth first, in source order.
List<IcuChoice> icuChoices(List<IcuNode> nodes) {
  final out = <IcuChoice>[];
  void walk(List<IcuNode> list) {
    for (final n in list) {
      if (n is IcuChoice) {
        out.add(n);
        for (final b in n.branches) {
          walk(b.value);
        }
      }
    }
  }

  walk(nodes);
  return out;
}

/// Writes [nodes] back as ICU text.
String icuToString(List<IcuNode> nodes) {
  final out = StringBuffer();
  for (final n in nodes) {
    switch (n) {
      case IcuText():
        out.write(n.raw);
      case IcuArg():
        out.write(
            n.format == null ? '{${n.name}}' : '{${n.name}, ${n.format}}');
      case IcuChoice():
        out.write('{${n.name}, ${n.kind},');
        if (n.offset != null) out.write(' offset:${n.offset}');
        for (final b in n.branches) {
          out.write(' ${b.key}{${icuToString(b.value)}}');
        }
        out.write('}');
    }
  }
  return out.toString();
}

/// Rewrites every run of literal text with [transform], leaving placeholders,
/// plural and select syntax, and quoted spans alone. [transform] receives the
/// unquoted text only.
String icuMapText(String message, String Function(String text) transform) {
  final nodes = parseIcu(message);

  List<IcuNode> map(List<IcuNode> list) => [
        for (final n in list)
          switch (n) {
            IcuText() => IcuText(_mapUnquoted(n.raw, transform)),
            IcuArg() => n,
            IcuChoice() => IcuChoice(
                n.name,
                n.kind,
                [for (final b in n.branches) MapEntry(b.key, map(b.value))],
                n.offset,
              ),
          },
      ];

  return icuToString(map(nodes));
}

/// Applies [transform] to the parts of [raw] that are not inside an
/// apostrophe quote.
String _mapUnquoted(String raw, String Function(String) transform) {
  final out = StringBuffer();
  final plain = StringBuffer();
  void flush() {
    if (plain.isEmpty) return;
    out.write(transform(plain.toString()));
    plain.clear();
  }

  var i = 0;
  while (i < raw.length) {
    final c = raw[i];
    if (c == "'") {
      if (i + 1 < raw.length && raw[i + 1] == "'") {
        flush();
        out.write("''");
        i += 2;
        continue;
      }
      if (i + 1 < raw.length && (raw[i + 1] == '{' || raw[i + 1] == '}')) {
        flush();
        final end = raw.indexOf("'", i + 1);
        final stop = end == -1 ? raw.length : end + 1;
        out.write(raw.substring(i, stop));
        i = stop;
        continue;
      }
    }
    plain.write(c);
    i++;
  }
  flush();
  return out.toString();
}

final class _Parser {
  _Parser(this.s);

  final String s;
  int i = 0;

  List<IcuNode> _nodes({required bool topLevel}) {
    final nodes = <IcuNode>[];
    final text = StringBuffer();
    void flush() {
      if (text.isEmpty) return;
      nodes.add(IcuText(text.toString()));
      text.clear();
    }

    while (i < s.length) {
      final c = s[i];
      if (c == "'") {
        if (i + 1 < s.length && s[i + 1] == "'") {
          text.write("''");
          i += 2;
          continue;
        }
        if (i + 1 < s.length && (s[i + 1] == '{' || s[i + 1] == '}')) {
          final end = s.indexOf("'", i + 1);
          if (end == -1) {
            throw IcuFormatException('unterminated apostrophe quote', i);
          }
          text.write(s.substring(i, end + 1));
          i = end + 1;
          continue;
        }
        text.write(c);
        i++;
      } else if (c == '{') {
        flush();
        nodes.add(_argument());
      } else if (c == '}') {
        if (topLevel) throw IcuFormatException('unmatched "}"', i);
        break;
      } else {
        text.write(c);
        i++;
      }
    }
    flush();
    return nodes;
  }

  IcuNode _argument() {
    final open = i;
    i++; // {
    final name = _word();
    if (name.isEmpty) throw IcuFormatException('placeholder has no name', open);
    _space();
    if (_peek == '}') {
      i++;
      return IcuArg(name);
    }
    if (_peek != ',') {
      throw IcuFormatException('expected "," or "}" after {$name', i);
    }
    i++;
    _space();
    final kind = _word();
    _space();
    if (kind == 'plural' || kind == 'select' || kind == 'selectordinal') {
      if (_peek != ',') {
        throw IcuFormatException('expected "," after "$kind"', i);
      }
      i++;
      return _choice(name, kind, open);
    }
    // {name, number} / {name, date, yMd}: keep the rest verbatim.
    final start = open + 1 + name.length;
    var depth = 1;
    var j = i;
    while (j < s.length && depth > 0) {
      if (s[j] == '{') depth++;
      if (s[j] == '}') depth--;
      j++;
    }
    if (depth != 0)
      throw IcuFormatException('unclosed placeholder {$name', open);
    final rest =
        s.substring(start, j - 1).replaceFirst(RegExp(r'^\s*,\s*'), '');
    i = j;
    return IcuArg(name, rest.trim());
  }

  IcuNode _choice(String name, String kind, int open) {
    _space();
    String? offset;
    if (s.startsWith('offset:', i)) {
      i += 'offset:'.length;
      offset = _word();
      _space();
    }
    final branches = <MapEntry<String, List<IcuNode>>>[];
    while (true) {
      _space();
      if (i >= s.length) {
        throw IcuFormatException('unclosed $kind for {$name', open);
      }
      if (_peek == '}') {
        i++;
        break;
      }
      final key = _selector();
      if (key.isEmpty) throw IcuFormatException('expected a $kind key', i);
      _space();
      if (_peek != '{') {
        throw IcuFormatException('expected "{" after "$key"', i);
      }
      i++;
      final content = _nodes(topLevel: false);
      if (_peek != '}') {
        throw IcuFormatException('unclosed branch "$key"', i);
      }
      i++;
      if (branches.any((b) => b.key == key)) {
        throw IcuFormatException('duplicate branch "$key"', i);
      }
      branches.add(MapEntry(key, content));
    }
    if (branches.isEmpty) {
      throw IcuFormatException('$kind has no branches', open);
    }
    return IcuChoice(name, kind, branches, offset);
  }

  String? get _peek => i < s.length ? s[i] : null;

  void _space() {
    while (i < s.length && ' \t\r\n'.contains(s[i])) {
      i++;
    }
  }

  String _word() {
    final start = i;
    while (i < s.length && RegExp(r'[A-Za-z0-9_$.\-]').hasMatch(s[i])) {
      i++;
    }
    return s.substring(start, i);
  }

  String _selector() {
    final start = i;
    while (i < s.length && !' \t\r\n{}'.contains(s[i])) {
      i++;
    }
    return s.substring(start, i);
  }
}
