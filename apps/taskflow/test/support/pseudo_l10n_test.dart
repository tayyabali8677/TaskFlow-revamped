import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'pseudo_l10n.dart';

void main() {
  test('the generated pseudo localisations cover every English message', () {
    final en =
        File('lib/l10n/gen/app_localizations_en.dart').readAsStringSync();
    final pseudo = File('test/support/pseudo_l10n.g.dart').readAsStringSync();
    Set<String> names(String src, RegExp re) =>
        {for (final m in re.allMatches(src)) m[1]!};
    final enNames = {
      ...names(en, RegExp(r'^  String get (\w+) =>', multiLine: true)),
      ...names(en, RegExp(r'^  String (\w+)\(', multiLine: true)),
    };
    final pseudoNames = {
      ...names(pseudo, RegExp(r'String get (\w+) =>')),
      ...names(pseudo, RegExp(r'@override\s+String (\w+)\(')),
    };
    expect(enNames.difference(pseudoNames), isEmpty,
        reason: 'run `dart tool/gen_pseudo_l10n.dart`');
  });

  test('pseudoText grows accented text 40% and brackets it', () {
    final out = pseudoText('Inbox today', PseudoKind.accented);
    expect(out, startsWith('['));
    expect(out, endsWith(']'));
    expect(out.length, greaterThan('Inbox today'.length * 1.4));
    expect(out, isNot(contains('Inbox')));
  });

  test('pseudoText embeds right-to-left text', () {
    final out = pseudoText('Inbox', PseudoKind.rtl);
    expect(out, startsWith(String.fromCharCode(0x202B)));
    expect(out, endsWith(String.fromCharCode(0x202C)));
  });
}
