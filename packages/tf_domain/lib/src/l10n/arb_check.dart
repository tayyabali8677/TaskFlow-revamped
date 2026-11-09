/// ARB consistency checks (P9-T01): every translation has the same keys,
/// placeholders and plural/select structure as the template, and no key is
/// dead. Pure Dart so the same code runs from `tool/l10n_check.dart` and from
/// tests.
library;

import 'icu_message.dart';

/// One finding. [error] false is a warning that does not fail the run.
final class ArbIssue {
  const ArbIssue(this.locale, this.key, this.message, {this.error = true});

  final String locale;
  final String key;
  final String message;
  final bool error;

  @override
  String toString() =>
      '${error ? 'error' : 'warning'}: [$locale] ${key.isEmpty ? '' : '$key: '}'
      '$message';
}

/// The plural categories a language uses (CLDR), `other` included. A branch
/// named anything else is a mistake: Chinese has no `one`, Arabic has six.
const pluralCategories = <String, Set<String>>{
  'en': {'one', 'other'},
  'es': {'one', 'many', 'other'},
  'ur': {'one', 'other'},
  'zh': {'other'},
  'ar': {'zero', 'one', 'two', 'few', 'many', 'other'},
};

/// Categories a translation must provide because its language needs them to
/// count correctly. Arabic `zero` is optional: `=0{...}` covers it.
const requiredPluralCategories = <String, Set<String>>{
  'en': {'one', 'other'},
  'es': {'one', 'other'},
  'ur': {'one', 'other'},
  'zh': {'other'},
  'ar': {'one', 'two', 'few', 'many', 'other'},
};

/// Language of an ARB file name `app_<lang>[_<Script|Region>].arb`, or the
/// `@@locale` it declares.
String arbLanguage(String locale) => locale.split(RegExp('[_-]')).first;

/// Compares every translation in [arbs] (locale to decoded ARB) with
/// [template]. [used] is the set of keys the app reads; when given, template
/// keys outside it (and outside [allowUnused]) are reported.
///
/// [allowMissing] downgrades a missing key in a translation to a warning, for
/// a locale that is still being translated.
List<ArbIssue> checkArbs(
  Map<String, Map<String, dynamic>> arbs, {
  String template = 'en',
  Set<String>? used,
  Set<String> allowUnused = const {},
  Set<String> allowMissingIn = const {},
}) {
  final issues = <ArbIssue>[];
  final base = arbs[template];
  if (base == null) {
    return [ArbIssue(template, '', 'the template ARB is missing')];
  }
  final baseKeys = _messageKeys(base);
  final baseParsed = <String, List<IcuNode>>{};
  for (final key in baseKeys) {
    final v = base[key];
    if (v is! String) {
      issues.add(ArbIssue(template, key, 'message is not a string'));
      continue;
    }
    try {
      baseParsed[key] = parseIcu(v);
    } on IcuFormatException catch (e) {
      issues.add(ArbIssue(template, key, e.toString()));
    }
  }

  if (used != null) {
    for (final key in baseKeys) {
      if (!used.contains(key) && !allowUnused.contains(key)) {
        issues.add(ArbIssue(template, key, 'unused: no widget reads it'));
      }
    }
  }

  for (final entry in arbs.entries) {
    final locale = entry.key;
    if (locale == template) continue;
    final arb = entry.value;
    final lang = arbLanguage(locale);
    final declared = arb['@@locale'];
    if (declared != null && declared != locale) {
      issues.add(ArbIssue(
        locale,
        '@@locale',
        'declares "$declared" but the file is for "$locale"',
      ));
    }
    final keys = _messageKeys(arb);
    final missingIsWarning = allowMissingIn.contains(locale);
    for (final key in baseKeys) {
      if (!arb.containsKey(key)) {
        issues.add(ArbIssue(
          locale,
          key,
          'missing (the template has it)',
          error: !missingIsWarning,
        ));
      }
    }
    for (final key in keys) {
      if (!base.containsKey(key)) {
        issues.add(ArbIssue(locale, key, 'not in the template ARB'));
        continue;
      }
      final value = arb[key];
      if (value is! String || value.trim().isEmpty) {
        issues.add(ArbIssue(locale, key, 'empty or not a string'));
        continue;
      }
      final parsedBase = baseParsed[key];
      if (parsedBase == null) continue; // already reported on the template
      List<IcuNode> parsed;
      try {
        parsed = parseIcu(value);
      } on IcuFormatException catch (e) {
        issues.add(ArbIssue(locale, key, e.toString()));
        continue;
      }
      issues.addAll(_compare(locale, lang, key, parsedBase, parsed));
      issues.addAll(_compareMetadata(locale, key, base, arb));
    }
  }
  return issues;
}

Iterable<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@'));

List<ArbIssue> _compare(
  String locale,
  String lang,
  String key,
  List<IcuNode> en,
  List<IcuNode> tr,
) {
  final issues = <ArbIssue>[];
  final enArgs = icuArgNames(en);
  final trArgs = icuArgNames(tr);
  for (final name in enArgs.difference(trArgs)) {
    issues.add(ArbIssue(locale, key, 'placeholder {$name} is missing'));
  }
  for (final name in trArgs.difference(enArgs)) {
    issues.add(ArbIssue(
        locale,
        key,
        'placeholder {$name} is not in the '
        'template'));
  }

  // Plural and select structure: the same variables, of the same kind.
  String sig(IcuChoice c) => '${c.name}:${c.kind}';
  final enChoices = icuChoices(en);
  final trChoices = icuChoices(tr);
  final enSigs = enChoices.map(sig).toList()..sort();
  final trSigs = trChoices.map(sig).toList()..sort();
  if (enSigs.join('|') != trSigs.join('|')) {
    issues.add(ArbIssue(
      locale,
      key,
      'plural/select structure differs: template has '
      '[${enSigs.join(', ')}], translation has [${trSigs.join(', ')}]',
    ));
  }

  final allowed = pluralCategories[lang];
  final required = requiredPluralCategories[lang];
  for (final c in trChoices) {
    final keys = c.keys.toList();
    if (!keys.contains('other')) {
      issues.add(ArbIssue(
          locale,
          key,
          '${c.kind} on {${c.name}} has no '
          '"other" branch'));
    }
    if (c.kind == 'select') {
      // Select cases are meaning, not grammar: they must match the template.
      final match =
          enChoices.where((e) => e.name == c.name && e.kind == 'select');
      if (match.isNotEmpty) {
        final a = match.first.keys.toSet();
        final b = keys.toSet();
        if (a.length != b.length || !a.containsAll(b)) {
          issues.add(ArbIssue(
            locale,
            key,
            'select on {${c.name}} has cases {${b.join(', ')}}, the template '
            'has {${a.join(', ')}}',
          ));
        }
      }
    } else if (c.kind == 'plural' && allowed != null) {
      for (final k in keys) {
        if (!k.startsWith('=') && !allowed.contains(k)) {
          issues.add(ArbIssue(
            locale,
            key,
            'plural on {${c.name}} uses "$k", which $lang does not have '
            '(valid: ${allowed.join(', ')})',
          ));
        }
      }
      for (final k in required!) {
        if (!keys.contains(k)) {
          issues.add(ArbIssue(
            locale,
            key,
            'plural on {${c.name}} lacks "$k", which $lang needs',
          ));
        }
      }
    }
  }
  return issues;
}

/// A translation file may repeat `@key` metadata; if it does, its
/// placeholders must be the template's.
List<ArbIssue> _compareMetadata(
  String locale,
  String key,
  Map<String, dynamic> base,
  Map<String, dynamic> arb,
) {
  final meta = arb['@$key'];
  if (meta is! Map) return const [];
  final tr = meta['placeholders'];
  if (tr is! Map) return const [];
  final en =
      (base['@$key'] is Map ? (base['@$key'] as Map)['placeholders'] : null);
  final enNames = en is Map ? en.keys.toSet() : <dynamic>{};
  final trNames = tr.keys.toSet();
  if (enNames.length != trNames.length || !enNames.containsAll(trNames)) {
    return [
      ArbIssue(
        locale,
        key,
        '@$key declares placeholders {${trNames.join(', ')}}, the template '
        'declares {${enNames.join(', ')}}',
      ),
    ];
  }
  final issues = <ArbIssue>[];
  for (final name in trNames) {
    final a = (en as Map)[name];
    final b = tr[name];
    final at = a is Map ? a['type'] : null;
    final bt = b is Map ? b['type'] : null;
    if (at != bt) {
      issues.add(ArbIssue(
        locale,
        key,
        'placeholder {$name} has type $bt, the template has $at',
      ));
    }
  }
  return issues;
}

/// The message keys the app reads: `l10n.key` and
/// `AppLocalizations.of(context).key` in [sources], comments removed. Same
/// patterns as `l10n_conventions_test.dart`.
Set<String> scanUsedKeys(Iterable<String> sources) {
  final reads = RegExp(
    r'(?<![/\w])l10n\.([a-z][A-Za-z0-9]*)'
    r'|AppLocalizations\.of\([^)]*\)\.([a-z][A-Za-z0-9]*)',
  );
  final used = <String>{};
  for (final source in sources) {
    final code = source
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .replaceAll(RegExp(r'(?<!:)//[^\n]*'), '');
    for (final m in reads.allMatches(code)) {
      used.add(m.group(1) ?? m.group(2)!);
    }
  }
  used.remove('localeName');
  return used;
}
