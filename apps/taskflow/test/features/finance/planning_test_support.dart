/// Helpers the budgets, savings, debts, receipts and dashboard widget tests
/// share: the `_pump` loop of the transactions tests (a multi-step write needs
/// the real event loop between steps), typing into a labelled field, choosing
/// from a select, opening a row menu, and a ledger-level reader.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';

/// Alternates the real event loop and microtask flushes so a multi-step write
/// finishes before the next read (see the note in the transactions test).
Future<void> pumpAll(WidgetTester tester, AppHarness h) async {
  for (var i = 0; i < 80; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 4)),
    );
    await tester.pump();
  }
  await h.settle();
  await tester.pumpAndSettle();
}

/// A tap that lets a table cell's double-tap window pass, then pumps.
Future<void> tapAndPump(
  WidgetTester tester,
  AppHarness h,
  Finder finder,
) async {
  // A lazy list has not built it yet: scroll the first vertical list down.
  // The biggest one is the page's list (a capped header scrolls too).
  final lists = find
      .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      )
      .evaluate()
      .toList();
  double area(Element e) {
    final box = e.renderObject! as RenderBox;
    return box.size.width * box.size.height;
  }

  lists.sort((a, b) => area(b).compareTo(area(a)));
  final list = find.byWidget(lists.first.widget);
  bool present() {
    try {
      return finder.evaluate().isNotEmpty;
    } on StateError {
      return false;
    }
  }

  for (var i = 0; i < 30 && !present(); i++) {
    await tester.drag(list, const Offset(0, -250));
    await tester.pump();
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pump(const Duration(milliseconds: 400));
  await pumpAll(tester, h);
}

Finder fieldByLabel(String label) => find.byWidgetPredicate(
      (w) =>
          (w is TfTextField && w.semanticLabel == label) ||
          (w is TfSearchField && w.semanticLabel == label),
      description: 'text field "$label"',
    );

Future<void> typeInto(WidgetTester tester, String label, String text) async {
  final field = find.descendant(
    of: fieldByLabel(label),
    matching: find.byType(EditableText),
  );
  await tester.ensureVisible(field.first);
  await tester.pumpAndSettle();
  await tester.enterText(field.first, text);
  await tester.pump();
}

/// Opens the select labelled [label] and chooses [option].
Future<void> pickOption(
  WidgetTester tester,
  AppHarness h,
  String label,
  String option,
) async {
  final select = find.byWidgetPredicate(
    (w) => w is TfSelect<String> && w.semanticLabel == label,
  );
  await tester.ensureVisible(select.last);
  await tester.pumpAndSettle();
  await tester.tap(select.last);
  await pumpAll(tester, h);
  await tester.tap(find.text(option).first);
  await pumpAll(tester, h);
}

/// Opens the actions menu named [label] ("Actions for X") and taps [item].
Future<void> chooseFromMenu(
  WidgetTester tester,
  AppHarness h,
  String label,
  String item,
) async {
  final button = find.byWidgetPredicate(
    (w) => w is TfIconButton && w.semanticLabel == label,
  );
  await tapAndPump(tester, h, button);
  await tapAndPump(tester, h, find.text(item).last);
}

Future<void> tapUndo(WidgetTester tester, AppHarness h) async {
  await tester.tap(find.text('Undo'));
  await pumpAll(tester, h);
}

Future<void> pressKey(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

/// Every account balance by name, straight from the ledger.
Future<Map<String, int>> balancesByName(AppHarness h) async {
  final snap = await h.write(
    () => h.container.read(ledgerReadModelProvider).snapshot(),
  );
  final accounts = await h.write(
    () => h.container.read(accountRepositoryProvider).list(),
  );
  return {
    for (final a in accounts) a.name: snap.ledger.balanceOf(a.id).minorUnits,
  };
}

/// The month of the tests' fixed clock (2026-11-01).
LocalMonth get testMonth => LocalMonth.of(testToday);

/// The text of every `Text` currently built, to look for an invented zero.
Iterable<String> visibleTexts(WidgetTester tester) => [
      for (final w in tester.widgetList<Text>(find.byType(Text)))
        if (w.data != null) w.data!,
    ];
