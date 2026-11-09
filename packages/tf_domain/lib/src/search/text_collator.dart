/// Locale-aware ordering of user text for lists, in pure Dart (P9-T05).
///
/// The database stays `BINARY` (`04§5.1.2`: a collation that differs per
/// device would make two devices disagree about an index); anything a person
/// reads in order (task titles, project names, tags) is sorted here, after
/// the query, with a [TextCollator] chosen from the app locale. This is not
/// ICU: it covers what the five shipped locales need and nothing more.
///
/// Rules, by strength:
///
/// 1. Primary: letters compare by alphabet position after [foldText] (case,
///    Latin accents, Arabic tashkeel and letter variants ignored). Spaces and
///    punctuation sort before digits, digits before Latin, Latin before
///    Arabic script, Arabic script before everything else (Cyrillic, CJK, ...).
///    * Spanish: `ñ` is its own letter between `n` and `o` (`nube < ñu < oso`).
///    * Arabic: the 28-letter order (alef, beh, teh, ...). Urdu: the Urdu
///      alphabet order (alef, beh, peh, teh, tteh, ...), including the letters
///      Arabic has not. Other scripts fall back to the code point.
///    * Chinese (and Japanese kanji): Unicode code point order, which is
///      radical and stroke order for the Unified Ideographs block. Pinyin
///      order needs a character table (about 20k entries) and is not bundled
///      (app size, D-14); a later enhancement can supply a `readingOf` hook.
/// 2. Secondary: an accent or mark decides between otherwise equal text
///    (`cafe < café`, `كتاب < كِتاب`).
/// 3. Tertiary: lower case before upper case (`a < A`).
/// 4. Last: the code units, so the order is total and stable.
///
/// [numeric] reads runs of digits as numbers (`task 2 < task 10`).
library;

import 'search_fold.dart';

/// Compares user text the way a reader of one locale expects.
final class TextCollator {
  TextCollator._(this.languageCode, this.numeric, this._alphabet);

  /// A collator for the language of [languageCode] (`en`, `es`, `zh`, `ar`,
  /// `ur`; anything else orders like `en`). A region or script suffix
  /// (`es_MX`, `zh-Hans`) is ignored.
  factory TextCollator.forLanguage(
    String languageCode, {
    bool numeric = false,
  }) {
    final lang = languageCode.split(RegExp('[-_]')).first.toLowerCase();
    return TextCollator._(
      lang,
      numeric,
      switch (lang) {
        'ar' => _arabic,
        _ => _urdu, // Urdu, and other Arabic-script text: the wider alphabet
      },
    );
  }

  /// The language-neutral collator (what English uses).
  static final TextCollator root = TextCollator.forLanguage('en');

  final String languageCode;
  final bool numeric;
  final Map<int, int> _alphabet;

  static final Map<int, int> _arabic = _rank(
    'ابتثجحخدذرز'
    'سشصضطظعغفقک'
    'لمنهوی',
  );

  // Urdu alphabet order, in the folded forms [foldText] produces (kaf U+06A9,
  // yeh U+06CC, heh U+0647), so a typed variant sorts where its letter does.
  static final Map<int, int> _urdu = _rank(
    'ابپتٹثجچحخد'
    'ڈذرڑزژسشصضط'
    'ظعغفقکگلمنں'
    'وهءی',
  );

  static Map<int, int> _rank(String letters) => {
        for (final (i, r) in letters.runes.indexed) r: i,
      };

  /// Negative when [a] sorts before [b], zero only for identical strings.
  int compare(String a, String b) {
    final c = _compareLists(_primary(a), _primary(b));
    if (c != 0) return c;
    final s = _compareLists(_secondary(a), _secondary(b));
    if (s != 0) return s;
    final t = _compareLists(_tertiary(a), _tertiary(b));
    if (t != 0) return t;
    return a.compareTo(b);
  }

  /// [items] sorted by [text] of each (stable for equal keys).
  List<T> sorted<T>(Iterable<T> items, String Function(T) text) {
    final keyed = [
      for (final (i, x) in items.indexed) (_primary(text(x)), text(x), i, x),
    ];
    keyed.sort((p, q) {
      final c = _compareLists(p.$1, q.$1);
      if (c != 0) return c;
      final r = compare(p.$2, q.$2);
      return r != 0 ? r : p.$3.compareTo(q.$3);
    });
    return [for (final k in keyed) k.$4];
  }

  // ── keys ──────────────────────────────────────────────────────────────

  static int _compareLists(List<int> a, List<int> b) {
    final n = a.length < b.length ? a.length : b.length;
    for (var i = 0; i < n; i++) {
      if (a[i] != b[i]) return a[i] < b[i] ? -1 : 1;
    }
    return a.length.compareTo(b.length);
  }

  static const int _digits = 0x100;
  static const int _latin = 0x1000;
  static const int _arabicScript = 0x3000;
  static const int _other = 0x10000;

  List<int> _primary(String s) {
    final out = <int>[];
    final lower = s.toLowerCase();
    final runes = lower.runes.toList(growable: false);
    var i = 0;
    while (i < runes.length) {
      final r = runes[i];
      if (r >= 0x30 && r <= 0x39) {
        if (numeric) {
          var j = i;
          while (j < runes.length && runes[j] >= 0x30 && runes[j] <= 0x39) {
            j++;
          }
          var k = i;
          while (k < j - 1 && runes[k] == 0x30) {
            k++; // leading zeros do not count
          }
          // length first, then the digits: a longer number is a bigger one
          out
            ..add(_digits + 100 + (j - k))
            ..addAll([for (var d = k; d < j; d++) _digits + runes[d] - 0x30]);
          i = j;
          continue;
        }
        out.add(_digits + r - 0x30);
        i++;
        continue;
      }
      i++;
      if (languageCode == 'es' && r == 0xF1) {
        out.add(_latin + ('n'.codeUnitAt(0) - 0x61) * 4 + 2);
        continue;
      }
      for (final f in foldText(String.fromCharCode(r)).runes) {
        out.add(_weight(f));
      }
    }
    return out;
  }

  int _weight(int f) {
    if (f >= 0x61 && f <= 0x7A) return _latin + (f - 0x61) * 4;
    if (f < 0x80) return f; // space, punctuation, symbols: before digits
    if (f >= 0x0600 && f <= 0x06FF) {
      final rank = _alphabet[f];
      return rank != null ? _arabicScript + rank : _arabicScript + 0x100 + f;
    }
    return _other + f;
  }

  /// Marks only: the text with letters folded to their base but each accent or
  /// tashkeel mark kept, so `cafe < café`.
  List<int> _secondary(String s) {
    final out = <int>[];
    for (final r in s.toLowerCase().runes) {
      final folded = foldText(String.fromCharCode(r));
      out.add(folded.length == 1 && folded.runes.first == r ? 0 : r);
    }
    return out;
  }

  /// Case: lower case (0) before upper case (1), position by position.
  List<int> _tertiary(String s) => [
        for (final r in s.runes)
          String.fromCharCode(r).toLowerCase() == String.fromCharCode(r)
              ? 0
              : 1,
      ];
}
