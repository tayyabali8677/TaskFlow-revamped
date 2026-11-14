/// A test-only localisation delegate for the pseudo-locales (P9-T06).
///
/// `flutter gen-l10n` only loads locales that have an ARB in the app, and the
/// pseudo-locales of `tool/l10n_check.dart --write-pseudo` must not become
/// selectable languages. So the generated `AppLocalizationsPseudo` (see
/// `tool/gen_pseudo_l10n.dart`) returns every English string transformed on the
/// way out, and [PseudoDelegate] serves it in place of the real delegate.
///
/// * `en-XA` ([PseudoKind.accented]): letters accented, 40% longer, in
///   brackets (a cut-off string loses its closing bracket).
/// * `ar-XB` ([PseudoKind.rtl]): letters Arabic, right-to-left embedding; the
///   app is mounted with an Arabic locale so the layout mirrors.
library;

import 'package:flutter/widgets.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:tf_domain/tf_domain.dart' show PseudoKind;

import 'pseudo_l10n.g.dart';

export 'package:tf_domain/tf_domain.dart' show PseudoKind;

const _accentedLower = 'åƀçðéƒĝĥîĵķļɱñöþǫŕšţûṽŵẋýž';
const _accentedUpper = 'ÅƁÇÐÉƑĜĤÎĴĶĹṀÑÖÞǪŔŠŢÛṼŴẊÝŽ';
const _arabicLetters = 'ابتثجحخدذرزسشصضطظعغفقكلمنه';
const _filler = 'ĺôřéɱ ïƥšŭɱ ðôĺôř šïţ åɱéţ ';

/// Transforms an already formatted message (placeholders are filled in, so
/// there is no ICU syntax left to protect).
String pseudoText(String text, PseudoKind kind) {
  final out = StringBuffer();
  var letters = 0;
  for (final r in text.runes) {
    final c = String.fromCharCode(r);
    final lower = c.codeUnitAt(0) - 0x61;
    final upper = c.codeUnitAt(0) - 0x41;
    if (r < 128 && lower >= 0 && lower < 26) {
      letters++;
      out.write(kind == PseudoKind.accented
          ? _accentedLower[lower]
          : _arabicLetters[lower]);
    } else if (r < 128 && upper >= 0 && upper < 26) {
      letters++;
      out.write(kind == PseudoKind.accented
          ? _accentedUpper[upper]
          : _arabicLetters[upper]);
    } else {
      out.write(c);
    }
  }
  if (kind == PseudoKind.accented) {
    final extra = (letters * 0.4).ceil();
    final filler = StringBuffer(' ');
    while (filler.length < extra) {
      filler.write(_filler);
    }
    return '[$out${filler.toString().substring(0, extra == 0 ? 0 : extra)}]';
  }
  return '${String.fromCharCode(0x202B)}[$out]${String.fromCharCode(0x202C)}';
}

/// Serves [AppLocalizationsPseudo] for any locale.
class PseudoDelegate extends LocalizationsDelegate<AppLocalizations> {
  const PseudoDelegate(this.kind);

  final PseudoKind kind;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) async => AppLocalizationsPseudo(
        (text, _) => pseudoText(text, kind),
        kind == PseudoKind.rtl,
      );

  @override
  bool shouldReload(PseudoDelegate old) => old.kind != kind;
}

/// The delegates of the app with the real strings swapped for the pseudo ones.
List<LocalizationsDelegate<dynamic>> pseudoDelegates(PseudoKind kind) => [
      PseudoDelegate(kind),
      ...AppLocalizations.localizationsDelegates.skip(1),
    ];
