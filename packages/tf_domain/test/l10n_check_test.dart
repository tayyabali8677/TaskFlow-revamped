import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

import '../bin/l10n_check.dart' as cli;

Map<String, dynamic> _en() => {
      '@@locale': 'en',
      'appName': 'TaskFlow',
      'greet': 'Hello {name}',
      '@greet': {
        'placeholders': {
          'name': {'type': 'String'},
        },
      },
      'taskCount': '{count, plural, one{{count} task} other{{count} tasks}}',
      '@taskCount': {
        'placeholders': {
          'count': {'type': 'int'},
        },
      },
      'who': '{g, select, f{She} m{He} other{They}}',
    };

List<String> _errors(List<ArbIssue> issues) => [
      for (final i in issues)
        if (i.error) i.toString()
    ];

void main() {
  group('ICU parser', () {
    test('placeholders, nested plural and select, round trip', () {
      const m = '{n, plural, =0{none} one{{n} of {who}} other{{n, number}}}';
      final nodes = parseIcu(m);
      expect(icuArgNames(nodes), {'n', 'who'});
      expect(icuChoices(nodes).single.keys, ['=0', 'one', 'other']);
      expect(icuToString(nodes), m);
    });
    test('apostrophes: quoted braces are text, lone ones are text', () {
      expect(icuArgNames(parseIcu("Don't use '{x}' or {y}")), {'y'});
      expect(icuArgNames(parseIcu("It''s {z}")), {'z'});
    });
    test('malformed messages throw', () {
      for (final bad in [
        '{count',
        'oops }',
        '{n, plural, one{x}',
        '{n, plural, one{x} one{y}}',
        '{n, plural,}',
        '{}',
      ]) {
        expect(() => parseIcu(bad), throwsA(isA<IcuFormatException>()),
            reason: bad);
      }
    });
  });

  group('checkArbs', () {
    test('a faithful translation is clean', () {
      final ur = {
        '@@locale': 'ur',
        'appName': 'ٹاسک فلو',
        'greet': 'ہیلو {name}',
        'taskCount': '{count, plural, one{{count} کام} other{{count} کام}}',
        'who': '{g, select, f{وہ} m{وہ} other{وہ}}',
      };
      expect(_errors(checkArbs({'en': _en(), 'ur': ur})), isEmpty);
    });

    test('FIXTURE missing key fails', () {
      final es = {'appName': 'TaskFlow', 'greet': 'Hola {name}'};
      final errors = _errors(checkArbs({'en': _en(), 'es': es}));
      expect(errors, contains(contains('taskCount: missing')));
      expect(errors, contains(contains('who: missing')));
    });

    test('missing key is only a warning for a locale still in progress', () {
      final issues = checkArbs(
        {
          'en': _en(),
          'es': {'appName': 'TaskFlow'}
        },
        allowMissingIn: {'es'},
      );
      expect(_errors(issues), isEmpty);
      expect(issues, isNotEmpty);
    });

    test('FIXTURE mismatched placeholder fails', () {
      final es = {
        'appName': 'TaskFlow',
        'greet': 'Hola {nombre}',
        'taskCount':
            '{count, plural, one{{count} tarea} other{{count} tareas}}',
        'who': '{g, select, f{Ella} m{Él} other{Elle}}',
      };
      final errors = _errors(checkArbs({'en': _en(), 'es': es}));
      expect(
          errors, contains(contains('greet: placeholder {name} is missing')));
      expect(errors,
          contains(contains('greet: placeholder {nombre} is not in the')));
    });

    test('FIXTURE a plural flattened to plain text fails', () {
      final es = {
        'appName': 'TaskFlow',
        'greet': 'Hola {name}',
        'taskCount': '{count} tareas',
        'who': '{g, select, f{Ella} m{Él} other{Elle}}',
      };
      final errors = _errors(checkArbs({'en': _en(), 'es': es}));
      expect(errors, contains(contains('plural/select structure differs')));
    });

    test('select cases must match the template', () {
      final es = {
        'appName': 'TaskFlow',
        'greet': 'Hola {name}',
        'taskCount':
            '{count, plural, one{{count} tarea} other{{count} tareas}}',
        'who': '{g, select, f{Ella} other{Elle}}',
      };
      expect(_errors(checkArbs({'en': _en(), 'es': es})),
          contains(contains('select on {g} has cases')));
    });

    test('plural categories follow the language', () {
      Map<String, dynamic> with_(String plural) => {
            'appName': 'x',
            'greet': 'x {name}',
            'taskCount': plural,
            'who': '{g, select, f{x} m{y} other{z}}',
          };
      // Chinese has no "one".
      expect(
        _errors(checkArbs({
          'en': _en(),
          'zh': with_('{count, plural, one{{count}个} other{{count}个}}'),
        })),
        contains(contains('"one", which zh does not have')),
      );
      expect(
        _errors(checkArbs({
          'en': _en(),
          'zh': with_('{count, plural, other{{count}个}}'),
        })),
        isEmpty,
      );
      // Arabic needs its six forms (zero may be =0).
      expect(
        _errors(checkArbs({
          'en': _en(),
          'ar': with_('{count, plural, one{{count} a} other{{count} b}}'),
        })),
        allOf(
          contains(contains('lacks "two"')),
          contains(contains('lacks "few"')),
          contains(contains('lacks "many"')),
        ),
      );
      expect(
        _errors(checkArbs({
          'en': _en(),
          'ar': with_(
            '{count, plural, =0{لا} one{{count} أ} two{{count} ب} few{{count} ج} '
            'many{{count} د} other{{count} هـ}}',
          ),
        })),
        isEmpty,
      );
    });

    test('extra keys, bad syntax, wrong @@locale and metadata drift fail', () {
      final es = {
        '@@locale': 'pt',
        'appName': 'TaskFlow',
        'greet': 'Hola {name',
        'taskCount':
            '{count, plural, one{{count} tarea} other{{count} tareas}}',
        '@taskCount': {
          'placeholders': {
            'count': {'type': 'String'},
          },
        },
        'who': '{g, select, f{Ella} m{Él} other{Elle}}',
        'bonus': 'x',
      };
      final errors = _errors(checkArbs({'en': _en(), 'es': es}));
      expect(errors, contains(contains('@@locale: declares "pt"')));
      expect(errors, contains(contains('bonus: not in the template')));
      expect(errors, contains(contains('greet: IcuFormatException')));
      expect(errors, contains(contains('placeholder {count} has type String')));
    });

    test('unused keys are reported unless allowed', () {
      final issues = checkArbs(
        {'en': _en()},
        used: {'appName', 'greet'},
        allowUnused: {'who'},
      );
      expect(_errors(issues), [
        'error: [en] taskCount: unused: no widget reads it',
      ]);
    });

    test('scanUsedKeys reads l10n.key and AppLocalizations.of, not comments',
        () {
      final used = scanUsedKeys([
        '''
        // l10n.commented
        final a = context.l10n.appName; /* l10n.blocked */
        final b = AppLocalizations.of(context).greet('x');
        import 'package:taskflow/l10n/gen/app_localizations.dart';
        final c = l10n.localeName;
        ''',
      ]);
      expect(used, {'appName', 'greet'});
    });
  });

  group('command line', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('l10n_check_test'));
    tearDown(() => dir.deleteSync(recursive: true));

    void write(String name, Map<String, dynamic> arb) =>
        File('${dir.path}/app_$name.arb').writeAsStringSync(jsonEncode(arb));

    test('exit 0 on a clean directory, 1 on a bad one, 2 on bad usage', () {
      write('en', _en());
      write('es', {
        'appName': 'TaskFlow',
        'greet': 'Hola {name}',
        'taskCount':
            '{count, plural, one{{count} tarea} other{{count} tareas}}',
        'who': '{g, select, f{Ella} m{Él} other{Elle}}',
      });
      final out = StringBuffer();
      expect(cli.runL10nCheck(['--arb-dir', dir.path], out), 0, reason: '$out');

      write('es', {'appName': 'TaskFlow', 'greet': 'Hola {nombre}'});
      final bad = StringBuffer();
      expect(cli.runL10nCheck(['--arb-dir', dir.path], bad), 1);
      expect(bad.toString(), contains('error:'));

      expect(cli.runL10nCheck(const [], StringBuffer()), 2);
      expect(cli.runL10nCheck(['--nope'], StringBuffer()), 2);
    });

    test('--write-pseudo writes both pseudo-locales', () {
      write('en', _en());
      final target = '${dir.path}/pseudo';
      final out = StringBuffer();
      expect(
        cli.runL10nCheck(
            ['--arb-dir', dir.path, '--write-pseudo', target], out),
        0,
        reason: '$out',
      );
      for (final name in ['en_XA', 'ar_XB']) {
        final arb = jsonDecode(File('$target/app_$name.arb').readAsStringSync())
            as Map<String, dynamic>;
        expect(arb['@@locale'], name);
        expect(arb.keys, containsAll(['appName', 'greet', 'taskCount']));
      }
    });
  });
}
