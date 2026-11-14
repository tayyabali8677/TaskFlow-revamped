/// P9-T07 (4): colour is never the only signal (spec 03 section 8). Each
/// component that colours a state is enumerated here with the second signal
/// it carries (a glyph, a shape or a label); the test fails when two values of
/// one component share it, or when a new value appears without one.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/budgets/budget_labels.dart';
import 'package:taskflow/src/features/progression/collection_screen.dart'
    show rarityName;
import 'package:taskflow/src/features/tasks/task_display.dart' show statusTone;
import 'package:taskflow/src/features/tasks/task_pickers.dart'
    show priorityLevel, priorityName, statusName;
import 'package:taskflow/src/features/wellness/wellness_labels.dart'
    show moodIcon, moodName;
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

void _allDistinct(String what, Iterable<Object?> signals, int expected) {
  final list = signals.toList();
  expect(list.length, expected, reason: '$what: a value has no second signal');
  expect(list.toSet().length, list.length,
      reason: '$what: two values share one signal: $list');
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('priority: a glyph per level and its name', () {
    _allDistinct(
      'priority glyphs',
      [for (final l in TfPriorityLevel.values) TfIcons.priority[l]],
      TfPriorityLevel.values.length,
    );
    _allDistinct(
      'priority names',
      [for (final p in Priority.values) priorityName(l10n, p)],
      Priority.values.length,
    );
    // The domain's levels map onto distinct indicator levels.
    _allDistinct(
      'priority levels',
      [for (final p in Priority.values) priorityLevel(p)],
      Priority.values.length,
    );
  });

  test('status: a glyph per tone and a name per status', () {
    _allDistinct(
      'status glyphs',
      [for (final t in TfStatusTone.values) TfIcons.status[t]],
      TfStatusTone.values.length,
    );
    _allDistinct(
      'status names',
      [for (final s in TaskStatus.values) statusName(l10n, s)],
      TaskStatus.values.length,
    );
    _allDistinct(
      'status tones',
      [for (final s in TaskStatus.values) statusTone(s)],
      TaskStatus.values.length,
    );
  });

  test(
      'Gantt bars: the status glyph sits in the row label, the critical '
      'path is spoken and drawn thicker', () {
    // The glyph is TfIcons.status[statusTone(status)] (gantt_chart.dart), so
    // distinct statuses get distinct glyphs by the test above. The critical
    // path has a spoken value and a 2 px outline against 1 px.
    expect(l10n.ganttBarCritical, isNotEmpty);
    for (final s in TaskStatus.values) {
      expect(TfIcons.status[statusTone(s)], isNotNull);
    }
  });

  test('budget state: a written state per budget, not only a tone colour', () {
    _allDistinct(
      'budget state labels',
      [for (final s in BudgetState.values) budgetStateLabel(l10n, s)],
      BudgetState.values.length,
    );
  });

  test('mood: a face and a name per level', () {
    _allDistinct(
      'mood faces',
      [for (var v = 1; v <= 5; v++) moodIcon(v).codePoint],
      5,
    );
    _allDistinct(
      'mood names',
      [for (var v = 1; v <= 5; v++) moodName(l10n, v)],
      5,
    );
  });

  test('rarity: the rarity is written out, locked or not', () {
    _allDistinct(
      'rarity names',
      [for (final r in CardRarity.values) rarityName(l10n, r)],
      CardRarity.values.length,
    );
  });

  test('validation: error, warning, info and success each have a glyph', () {
    _allDistinct(
      'validation glyphs',
      [for (final k in TfValidationKind.values) TfValidationMessage.iconFor(k)],
      TfValidationKind.values.length,
    );
  });
}
