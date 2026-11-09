import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations.dart';
import 'package:taskflow/l10n/gen/app_localizations_es.dart';

/// Spanish (P9-T03). Machine translation, unreviewed (D-02): these tests pin
/// the structure (plural forms, placeholders, typed confirmation words), not
/// the wording.
void main() {
  final es = AppLocalizationsEs();
  const counts = [0, 1, 2, 3, 11, 100];

  test('Spanish is a supported locale and keeps the product name', () {
    expect(AppLocalizations.supportedLocales, contains(const Locale('es')));
    expect(es.localeName, 'es');
    expect(es.appName, 'TaskFlow');
  });

  test('the ARB declares es and has no keys the template lacks', () {
    final en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
        as Map<String, dynamic>;
    final arb = jsonDecode(File('lib/l10n/app_es.arb').readAsStringSync())
        as Map<String, dynamic>;
    expect(arb['@@locale'], 'es');
    final enKeys = {
      for (final k in en.keys)
        if (!k.startsWith('@')) k
    };
    final esKeys = {
      for (final k in arb.keys)
        if (!k.startsWith('@')) k
    };
    expect(esKeys, enKeys);
  });

  test('plural: one for 1, other for 0, 2, 3, 11 and 100', () {
    String forCount(int n) => es.todayTaskCount(n);
    expect({
      for (final n in counts) n: forCount(n)
    }, {
      0: '0 tareas',
      1: '1 tarea',
      2: '2 tareas',
      3: '3 tareas',
      11: '11 tareas',
      100: '100 tareas',
    });
  });

  test('plural with an explicit =0 branch reads differently for 0', () {
    // wellStreakValue: =0 / one / other
    expect({
      for (final n in counts) n: es.wellStreakValue(n)
    }, {
      0: 'Aún no hay',
      1: '1 día',
      2: '2 días',
      3: '3 días',
      11: '11 días',
      100: '100 días',
    });
  });

  test('plural: the converted one branch (was =1 in English) works', () {
    // sizeBytes was =1{1 byte} other{...} in the template.
    expect({
      for (final n in counts) n: es.sizeBytes(n)
    }, {
      0: '0 bytes',
      1: '1 byte',
      2: '2 bytes',
      3: '3 bytes',
      11: '11 bytes',
      100: '100 bytes',
    });
  });

  test('plural: nested placeholders in a sentence keep both counts', () {
    expect(
      [for (final n in counts) es.navInboxCount(n)],
      [
        '0 tareas en la bandeja de entrada',
        '1 tarea en la bandeja de entrada',
        '2 tareas en la bandeja de entrada',
        '3 tareas en la bandeja de entrada',
        '11 tareas en la bandeja de entrada',
        '100 tareas en la bandeja de entrada',
      ],
    );
    expect(es.tasklistDueInDays(1), 'En 1 día');
    expect(es.tasklistDueInDays(11), 'En 11 días');
    expect(es.tasklistDueOverdue(1), '1 día de atraso');
    expect(es.tasklistDueOverdue(0), '0 días de atraso');
  });

  test('plural: two counts in one message are resolved independently', () {
    expect(
      es.importConfirmBody(1, 3),
      contains('1 registro nuevo'),
    );
    expect(es.importConfirmBody(1, 3), contains('3 registros actualizados'));
    expect(es.importConfirmBody(0, 1), contains('1 registro actualizado'));
  });

  test('no Spanish plural branch uses a category the language lacks', () {
    final arb = jsonDecode(File('lib/l10n/app_es.arb').readAsStringSync())
        as Map<String, dynamic>;
    final bad = RegExp(r'\b(zero|two|few)\{');
    final offenders = [
      for (final e in arb.entries)
        if (e.value is String && bad.hasMatch(e.value as String)) e.key,
    ];
    expect(offenders, isEmpty);
  });

  test('typed confirmation words are typeable in Spanish', () {
    // The dialogs compare the trimmed, lower-cased input with the word, so the
    // word must be lower case, one word and plain letters a user can type.
    for (final word in [es.restoreConfirmWord, es.rprogResetPhrase]) {
      expect(word, word.toLowerCase());
      expect(word, matches(RegExp(r'^[a-zñáéíóúü]+$')));
    }
    expect(es.restoreConfirmWord, 'restaurar');
    expect(es.rprogResetPhrase, 'reiniciar');
    // The prompts quote the same word.
    expect(es.restoreDialogTypePrompt(es.restoreConfirmWord),
        contains('"restaurar"'));
    expect(es.rprogResetField, contains('"${es.rprogResetPhrase}"'));
  });

  test('placeholders and formats pass through untouched', () {
    expect(es.sizeMegabytes('12.5'), '12.5 MB');
    expect(es.settingsVersionRow('1.2.3'), 'Versión 1.2.3');
    expect(
        es.spikeScheduled('9:05', 2), 'Programado para 9:05. Pendientes: 2.');
    expect(es.rpgXpGain(40), '+40 XP');
    expect(es.reviewPercent(50), '50%');
  });

  test('select messages keep their English-keyed cases', () {
    expect(es.reviewChange('up', 12), '12% más que la semana pasada');
    expect(es.reviewChange('down', 12), '12% menos que la semana pasada');
    expect(es.reviewChange('same', 0), 'Igual que la semana pasada');
  });
}
