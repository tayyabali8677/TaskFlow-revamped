/// Pseudo-locales generated from the English ARB (P9-T01), for tests that need
/// to see a screen under translation pressure before any translation exists.
///
/// * [PseudoKind.accented] (`en-XA`): every Latin letter becomes an accented
///   one, the text grows by 40%, and the message sits in brackets. A string
///   that is hard-coded shows up as plain ASCII; a string that is cut off
///   loses its closing bracket; a string that overflows grows first.
/// * [PseudoKind.rtl] (`ar-XB`): letters become Arabic letters, the message is
///   wrapped in a right-to-left embedding and brackets, so mirroring and
///   alignment problems are visible without reading Arabic.
///
/// Placeholders, plural and select syntax and apostrophe-quoted spans are
/// never touched, so the pseudo message has the same structure as the
/// original and passes the same checks.
library;

import 'icu_message.dart';

enum PseudoKind { accented, rtl }

const _accentedLower = 'åƀçðéƒĝĥîĵķļɱñöþǫŕšţûṽŵẋýž';
const _accentedUpper = 'ÅƁÇÐÉƑĜĤÎĴĶĹṀÑÖÞǪŔŠŢÛṼŴẊÝŽ';
const _arabicLetters = 'ابتثجحخدذرزسشصضطظعغفقكلمنه';
const _filler = 'ĺôřéɱ ïƥšŭɱ ðôĺôř šïţ åɱéţ ';

/// RIGHT-TO-LEFT EMBEDDING and POP DIRECTIONAL FORMATTING.
const _rle = '\u202B';
const _pdf = '\u202C';

/// The pseudo-localised form of [message].
///
/// [expansion] is the fraction of extra length added to each run of text
/// (0.4 is 40%); the default is 0.4 for [PseudoKind.accented] and 0 for
/// [PseudoKind.rtl], where the point is direction, not length.
String pseudoLocalize(
  String message, {
  PseudoKind kind = PseudoKind.accented,
  double? expansion,
}) {
  final grow = expansion ?? (kind == PseudoKind.accented ? 0.4 : 0.0);
  final body = icuMapText(message, (text) => _mapRun(text, kind, grow));
  return switch (kind) {
    PseudoKind.accented => '[$body]',
    PseudoKind.rtl => '$_rle[$body]$_pdf',
  };
}

/// A whole pseudo ARB: every message of [template] pseudo-localised, with
/// `@@locale` set to [locale] (`en_XA` or `ar_XB` by default). Metadata
/// entries are dropped; translation files do not repeat them.
Map<String, dynamic> pseudoArb(
  Map<String, dynamic> template, {
  PseudoKind kind = PseudoKind.accented,
  String? locale,
  double? expansion,
}) {
  final out = <String, dynamic>{
    '@@locale': locale ?? (kind == PseudoKind.accented ? 'en_XA' : 'ar_XB'),
  };
  for (final entry in template.entries) {
    if (entry.key.startsWith('@')) continue;
    out[entry.key] = pseudoLocalize(
      entry.value as String,
      kind: kind,
      expansion: expansion,
    );
  }
  return out;
}

String _mapRun(String text, PseudoKind kind, double grow) {
  final out = StringBuffer();
  var letters = 0;
  for (final unit in text.runes) {
    final c = String.fromCharCode(unit);
    final lower = unit >= 0x61 && unit <= 0x7A;
    final upper = unit >= 0x41 && unit <= 0x5A;
    if (!lower && !upper) {
      out.write(c);
      continue;
    }
    letters++;
    final index = lower ? unit - 0x61 : unit - 0x41;
    out.write(switch (kind) {
      PseudoKind.accented =>
        lower ? _accentedLower[index] : _accentedUpper[index],
      PseudoKind.rtl => _arabicLetters[index],
    });
  }
  final extra = (letters * grow).ceil();
  if (extra == 0) return out.toString();
  return _insertFiller(out.toString(), extra, kind);
}

/// Adds [extra] characters of filler before any trailing whitespace of
/// [mapped]. Short runs get a run of one letter (a label has no room to
/// wrap); longer ones get words, so wrapping is exercised too.
String _insertFiller(String mapped, int extra, PseudoKind kind) {
  final trimmed = mapped.trimRight();
  final tail = mapped.substring(trimmed.length);
  final String filler;
  if (kind == PseudoKind.rtl) {
    filler = _repeat('ـ', extra);
  } else if (extra < 4) {
    filler = _repeat('ŏ', extra);
  } else {
    final words = _repeat(_filler, extra ~/ _filler.length + 1);
    var f = words.substring(0, extra - 1);
    if (f.endsWith(' ')) f = '${f.substring(0, f.length - 1)}ŏ';
    filler = ' $f';
  }
  return '$trimmed$filler$tail';
}

String _repeat(String s, int times) => List.filled(times, s).join();
