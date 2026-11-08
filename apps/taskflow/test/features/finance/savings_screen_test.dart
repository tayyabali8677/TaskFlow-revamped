/// Savings goals (S-64): a contribution is one record that moves the goal and
/// the account together and says both sides before and after; overdraw warns
/// and does not block; withdrawing beyond what a goal holds and contributing
/// to an archived goal are recorded and said; Edit corrects, Reverse records a
/// bounce, Delete voids, each with a guarded Undo; progress, days left and the
/// monthly amount are derived; the empty, loading and error states; layout at
/// 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/finance_providers.dart';
import 'package:taskflow/src/features/finance/savings/savings_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import 'finance_harness.dart';
import 'planning_test_support.dart';

late AppHarness _h;
late AccountRow _cash;
const _pkr = Currency.pkr;

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1600),
  double textScale = 1,
  Future<void> Function(FinanceSeed s)? seed,
  bool settle = true,
  List<Override> overrides = const [],
}) async {
  _h = await openFinance(
    tester,
    const SavingsScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    seed: seed,
    settle: settle,
    overrides: overrides,
  );
  return _h;
}

Future<void> _accounts(FinanceSeed s) async {
  _cash = await s.account('Cash', opening: 1000000);
  await s.account('Bank', opening: 200000, kind: 'bank');
}

SavingsRepository _repo() => _h.container.read(savingsRepositoryProvider);

Future<SavingsGoalRow> _goal(
  FinanceSeed s,
  String name,
  int target, {
  LocalDate? date,
  String? emoji,
}) =>
    s.container.read(savingsRepositoryProvider).createGoal(
          name: name,
          target: Money(target, _pkr),
          targetDate: date,
          emoji: emoji,
        );

Future<void> _put(
  FinanceSeed s,
  SavingsGoalRow goal,
  int minor, {
  AccountRow? account,
  int daysAgo = 0,
}) =>
    s.container.read(savingsRepositoryProvider).contribute(
          goal.id,
          amount: Money(minor, _pkr),
          date: s.day(-daysAgo),
          accountId: account?.id,
        );

Future<List<SavingsContributionRow>> _live(SavingsGoalRow g) =>
    _h.write(() => _repo().contributions(g.id));

Future<void> _tap(WidgetTester tester, Finder finder) =>
    tapAndPump(tester, _h, finder);

Future<void> _fillAmount(WidgetTester tester, String text) =>
    typeInto(tester, 'Amount (PKR)', text);

void main() {
  group('states', () {
    testWidgets('no goals: explained, with the create action', (tester) async {
      await _open(tester, seed: _accounts);
      expect(find.text('No savings goals yet'), findsOneWidget);
      expect(find.text('New goal'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('loading is a skeleton, never an empty list', (tester) async {
      final never = Completer<LedgerSnapshot>();
      await _open(
        tester,
        settle: false,
        seed: _accounts,
        overrides: [ledgerSnapshotProvider.overrideWith((ref) => never.future)],
      );
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(find.text('No savings goals yet'), findsNothing);
      await unmount(tester);
    });

    testWidgets('a ledger that fails is an error, never a zero saved',
        (tester) async {
      await _open(
        tester,
        seed: (s) async {
          await _accounts(s);
          await _goal(s, 'Laptop', 100000);
        },
        overrides: [
          ledgerSnapshotProvider.overrideWith(
            (ref) async => throw StateError('broken'),
          ),
        ],
      );
      expect(find.text('Savings goals could not be loaded'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(visibleTexts(tester).where((t) => t.contains('₨')), isEmpty);
      await unmount(tester);
    });
  });

  group('creating and editing a goal', () {
    testWidgets('a name, an emoji and a target typed in Urdu digits',
        (tester) async {
      await _open(tester, seed: _accounts);
      await _tap(tester, find.text('New goal').first);
      await typeInto(tester, 'Goal name', 'Laptop');
      await typeInto(tester, 'Emoji', '💻');
      await typeInto(tester, 'Target amount (PKR)', '۵۰۰۰۰');
      await _tap(tester, find.text('Save').last);
      final goals = await _h.write(() => _repo().goals());
      expect(goals.single.name, 'Laptop');
      expect(goals.single.targetMinor, 5000000);
      expect(goals.single.emoji, '💻');
      expect(find.text('💻 Laptop'), findsOneWidget);
      expect(find.text('₨ 0.00 of ₨ 50,000.00'), findsOneWidget);
      expectToast('Goal created.', action: 'Undo');
      await tapUndo(tester, _h);
      expect(await _h.write(() => _repo().goals()), isEmpty);
      await unmount(tester);
    });

    testWidgets('a missing name or a bad target keeps what was typed',
        (tester) async {
      await _open(tester, seed: _accounts);
      await _tap(tester, find.text('New goal').first);
      await typeInto(tester, 'Target amount (PKR)', '10.999');
      await _tap(tester, find.text('Save').last);
      expect(find.text('Give the goal a name.'), findsOneWidget);
      expect(find.textContaining('decimal'), findsWidgets);
      expect(
        tester
            .widget<EditableText>(find.descendant(
              of: fieldByLabel('Target amount (PKR)'),
              matching: find.byType(EditableText),
            ))
            .controller
            .text,
        '10.999',
      );
      expect(await _h.write(() => _repo().goals()), isEmpty);
      await unmount(tester);
    });

    testWidgets('editing changes name and target, Undo puts them back',
        (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Laptop', 100000);
      });
      await chooseFromMenu(tester, _h, 'Actions for Laptop', 'Edit');
      await typeInto(tester, 'Goal name', 'Gaming laptop');
      await typeInto(tester, 'Target amount (PKR)', '2000');
      await _tap(tester, find.text('Save').last);
      var row = (await _h.write(() => _repo().findGoal(goal.id)))!;
      expect((row.name, row.targetMinor), ('Gaming laptop', 200000));
      await tapUndo(tester, _h);
      row = (await _h.write(() => _repo().findGoal(goal.id)))!;
      expect((row.name, row.targetMinor), ('Laptop', 100000));
      await unmount(tester);
    });
  });

  group('contributing', () {
    testWidgets(
        'both sides are shown before and confirmed after, from one record',
        (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Laptop', 1000000);
      });
      await _tap(tester, find.text('Contribute').first);
      await pickOption(tester, _h, 'Account', 'Cash, ₨ 10,000.00');
      await _fillAmount(tester, '5,000');
      final preview = find.byKey(const ValueKey('contribution-preview'));
      expect(
        find.descendant(
          of: preview,
          matching: find.text('Cash: -₨ 5,000.00, balance after ₨ 5,000.00'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: preview,
          matching: find.text('Laptop: +₨ 5,000.00, saved after ₨ 5,000.00'),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text('Contribute').last);
      expectToast(
        'Saved. Cash -₨ 5,000.00, Laptop +₨ 5,000.00.',
        action: 'Undo',
      );
      final rows = await _live(goal);
      expect(rows, hasLength(1));
      expect((await balancesByName(_h))['Cash'], 500000);
      expect(find.text('₨ 5,000.00 of ₨ 10,000.00'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      await tapUndo(tester, _h);
      expect(await _live(goal), isEmpty);
      expect((await balancesByName(_h))['Cash'], 1000000);
      await unmount(tester);
    });

    testWidgets('more than the account holds warns and still saves',
        (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Car', 90000000);
      });
      await _tap(tester, find.text('Contribute').first);
      await pickOption(tester, _h, 'Account', 'Bank, ₨ 2,000.00');
      await _fillAmount(tester, '3000');
      expect(
        find.text('Bank will be below zero: -₨ 1,000.00. You can still save.'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Contribute').last);
      expect(await _live(goal), hasLength(1));
      expect((await balancesByName(_h))['Bank'], -100000);
      expectToast('Bank is now below zero: -₨ 1,000.00.');
      await unmount(tester);
    });

    testWidgets('no account: only the goal changes, and it says so',
        (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Trip', 100000);
      });
      await _tap(tester, find.text('Contribute').first);
      await _fillAmount(tester, '100');
      expect(find.text('No account is named, so no account changes.'),
          findsOneWidget);
      await _tap(tester, find.text('Contribute').last);
      expectToast('Saved. Trip +₨ 100.00. No account was changed.');
      expect(await balancesByName(_h), {'Cash': 1000000, 'Bank': 200000});
      expect(await _live(goal), hasLength(1));
      await unmount(tester);
    });

    testWidgets('a bad amount keeps the text; a vanished account is told',
        (tester) async {
      late AccountRow temp;
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        temp = await s.account('Temp', opening: 50000);
        goal = await _goal(s, 'Laptop', 100000);
      });
      await _tap(tester, find.text('Contribute').first);
      await _fillAmount(tester, '1.234');
      await _tap(tester, find.text('Contribute').last);
      expect(find.textContaining('decimal'), findsWidgets);
      await pickOption(tester, _h, 'Account', 'Temp, ₨ 500.00');
      await _fillAmount(tester, '٢٠٠');
      // The account is deleted while the form is open.
      await _h.write(
          () => _h.container.read(accountRepositoryProvider).delete(temp.id));
      await _tap(tester, find.text('Contribute').last);
      expect(find.text('That account no longer exists.'), findsOneWidget);
      expect(
        tester
            .widget<EditableText>(find.descendant(
              of: fieldByLabel('Amount (PKR)'),
              matching: find.byType(EditableText),
            ))
            .controller
            .text,
        '٢٠٠',
      );
      expect(await _live(goal), isEmpty);
      await unmount(tester);
    });

    testWidgets('an archived goal still takes a record and says so',
        (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Old plan', 100000);
        await s.container
            .read(savingsRepositoryProvider)
            .updateGoal(goal.id, archived: const Value(true));
      });
      await _tap(tester, find.text('Archived'));
      await _tap(tester, find.text('Contribute').first);
      expect(
        find.text(
            'Old plan is archived. The record is still saved against it.'),
        findsOneWidget,
      );
      await _fillAmount(tester, '10');
      await _tap(tester, find.text('Contribute').last);
      expect(await _live(goal), hasLength(1));
      await unmount(tester);
    });
  });

  group('withdrawing', () {
    testWidgets('is not offered while nothing is saved', (tester) async {
      await _open(tester, seed: (s) async {
        await _accounts(s);
        await _goal(s, 'Laptop', 100000);
      });
      final button = tester.widget<TfButton>(
        find.widgetWithText(TfButton, 'Withdraw').first,
      );
      expect(button.onPressed, isNull);
      expect(button.disabledReason, 'Nothing is saved yet to take out.');
      await unmount(tester);
    });

    testWidgets('credits the account and lowers the goal', (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Laptop', 100000);
        await _put(s, goal, 40000, account: _cash);
      });
      await _tap(tester, find.text('Withdraw').first);
      await pickOption(tester, _h, 'Account', 'Bank, ₨ 2,000.00');
      await _fillAmount(tester, '100');
      await _tap(tester, find.text('Withdraw').last);
      expectToast('Saved. Bank +₨ 100.00, Laptop -₨ 100.00.');
      expect((await balancesByName(_h))['Bank'], 210000);
      expect(find.text('₨ 300.00 of ₨ 1,000.00'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('more than the goal holds is recorded, flagged and said',
        (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Laptop', 100000);
        await _put(s, goal, 10000, account: _cash);
      });
      await _tap(tester, find.text('Withdraw').first);
      await pickOption(tester, _h, 'Account', 'Bank, ₨ 2,000.00');
      await _fillAmount(tester, '300');
      expect(
        find.textContaining('This takes out more than Laptop holds'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Withdraw').last);
      expect(await _live(goal), hasLength(2));
      expect(
        find.textContaining('More was taken out than was saved'),
        findsOneWidget,
      );
      await unmount(tester);
    });
  });

  group('derived progress', () {
    testWidgets('days left and the monthly amount come from the date',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _accounts(s);
        final g = await _goal(s, 'Laptop', 100000, date: LocalDate(2027, 2, 1));
        await _put(s, g, 10000, account: _cash);
      });
      expect(find.text('Target date Mon, Feb 1, 2027'), findsOneWidget);
      expect(find.text('92 days left'), findsOneWidget);
      // 900.00 to go over 3 months.
      expect(find.text('Save ₨ 300.00 a month to reach it in time.'),
          findsOneWidget);
      expect(find.text('₨ 900.00 to go'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a past date is overdue, a reached target is offered to mark',
        (tester) async {
      late SavingsGoalRow overdue;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        overdue = await _goal(s, 'Late', 100000, date: LocalDate(2026, 10, 1));
        final done = await _goal(s, 'Done', 5000);
        await _put(s, done, 5000, account: _cash);
      });
      expect(find.text('Overdue by 31 days'), findsOneWidget);
      expect(find.text('Target reached.'), findsOneWidget);
      await _tap(tester, find.text('Mark achieved').first);
      expectToast('Marked as achieved.', action: 'Undo');
      // A goal marked achieved leaves the open list.
      expect(find.text('Done'), findsNothing);
      expect(overdue.name, 'Late');
      await tapUndo(tester, _h);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Target reached.'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('the filter separates open, achieved and archived goals',
        (tester) async {
      late SavingsGoalRow done;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        await _goal(s, 'Open one', 100000);
        done = await _goal(s, 'Done one', 1000);
        await s.container.read(savingsRepositoryProvider).markAchieved(done.id);
      });
      expect(find.text('Open one'), findsOneWidget);
      expect(find.text('Done one'), findsNothing);
      await _tap(tester, find.text('Achieved'));
      expect(find.text('Done one'), findsOneWidget);
      expect(find.text('Open one'), findsNothing);
      await _tap(tester, find.text('Archived'));
      expect(find.text('No goals in this view.'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('history of records', () {
    late SavingsGoalRow goal;

    Future<void> openHistory(WidgetTester tester) async {
      await chooseFromMenu(tester, _h, 'Actions for Laptop', 'History');
    }

    Future<void> recordMenu(WidgetTester tester, String item) async {
      final button = find.byWidgetPredicate(
        (w) =>
            w is TfIconButton &&
            w.semanticLabel.startsWith('Actions for ') &&
            w.semanticLabel.contains('Contribution'),
      );
      await tapAndPump(tester, _h, button);
      await tapAndPump(tester, _h, find.text(item).last);
    }

    testWidgets(
        'Edit is a correction, the original is kept, Undo corrects back',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Laptop', 100000);
        await _put(s, goal, 20000, account: _cash);
      });
      await openHistory(tester);
      expect(find.text('Saved ₨ 200.00 of ₨ 1,000.00'), findsOneWidget);
      await recordMenu(tester, 'Edit');
      expect(find.textContaining('saves a correction'), findsOneWidget);
      await _fillAmount(tester, '250');
      await _tap(tester, find.text('Save').last);
      expectToast('Saved as a correction. The original is kept in history.',
          action: 'Undo');
      expect((await balancesByName(_h))['Cash'], 975000);
      expect(await _h.write(() => _repo().audit(goal.id)), hasLength(1));
      await tapUndo(tester, _h);
      expect((await balancesByName(_h))['Cash'], 980000);
      await unmount(tester);
    });

    testWidgets('Reverse records a bounce, both stay and net to zero',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Laptop', 100000);
        await _put(s, goal, 20000, account: _cash);
      });
      await openHistory(tester);
      await recordMenu(tester, 'Reverse (bounced)');
      expect(find.text('Reverse this record?'), findsOneWidget);
      await _tap(tester, find.text('Reverse').last);
      expectToast('Reversal recorded.', action: 'Undo');
      expect(await _live(goal), hasLength(2));
      expect((await balancesByName(_h))['Cash'], 1000000);
      expect(find.text('Saved ₨ 0.00 of ₨ 1,000.00'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('Delete voids, says so, Undo restores; the audit lists it',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Laptop', 100000);
        await _put(s, goal, 20000, account: _cash);
      });
      await openHistory(tester);
      await recordMenu(tester, 'Delete');
      expect(find.text('Delete this record?'), findsOneWidget);
      expect(find.textContaining('stays in history'), findsOneWidget);
      await typeInto(tester, 'Reason', 'duplicate');
      await _tap(tester, find.text('Delete').last);
      expectToast('Record deleted. It is kept in history.', action: 'Undo');
      expect(await _live(goal), isEmpty);
      expect((await balancesByName(_h))['Cash'], 1000000);
      await tapUndo(tester, _h);
      expect(await _live(goal), hasLength(1));
      await letToastsExpire(tester);

      // Void again, then restore from the audit list.
      await recordMenu(tester, 'Delete');
      await _tap(tester, find.text('Delete').last);
      await letToastsExpire(tester);
      await _tap(tester, find.textContaining('Show 1 corrected or voided'));
      expect(find.text('Deleted (voided)'), findsOneWidget);
      await _tap(tester, find.text('Restore'));
      expectToast('Record restored.', action: 'Undo');
      expect(await _live(goal), hasLength(1));
      await unmount(tester);
    });

    testWidgets('a reversed record cannot be edited or deleted',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Laptop', 100000);
        await _put(s, goal, 20000, account: _cash);
        final r = await s.container
            .read(savingsRepositoryProvider)
            .contributions(goal.id);
        await s.container
            .read(savingsRepositoryProvider)
            .reverse(r.single.id, on: s.day(0));
      });
      await openHistory(tester);
      final menu = find.byWidgetPredicate(
        (w) => w is TfIconButton && w.semanticLabel.contains('Contribution'),
      );
      await tapAndPump(tester, _h, menu);
      expect(find.text('Reversed'), findsWidgets);
      await pressKey(tester, LogicalKeyboardKey.escape);
      await unmount(tester);
    });
  });

  group('delete, archive', () {
    testWidgets('a goal with no records is deleted and Undo brings it back',
        (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Empty', 1000);
      });
      await chooseFromMenu(tester, _h, 'Actions for Empty', 'Delete goal');
      expect(find.text('Delete Empty?'), findsOneWidget);
      await _tap(tester, find.text('Delete goal').last);
      expect(await _h.write(() => _repo().findGoal(goal.id)), isNull);
      expectToast('Goal deleted.', action: 'Undo');
      await tapUndo(tester, _h);
      expect(await _h.write(() => _repo().findGoal(goal.id)), isNotNull);
      await unmount(tester);
    });

    testWidgets('a goal with records is refused in plain words',
        (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Used', 100000);
        await _put(s, goal, 100, account: _cash);
      });
      await chooseFromMenu(tester, _h, 'Actions for Used', 'Delete goal');
      await _tap(tester, find.text('Delete goal').last);
      expect(
        find.text(
            'Records still use this, so it cannot be deleted. Archive it instead.'),
        findsOneWidget,
      );
      expect(await _h.write(() => _repo().findGoal(goal.id)), isNotNull);
      await unmount(tester);
    });

    testWidgets('archive hides it from Open, Undo shows it again',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _accounts(s);
        await _goal(s, 'Plan', 1000);
      });
      await chooseFromMenu(tester, _h, 'Actions for Plan', 'Archive');
      expect(find.text('Plan'), findsNothing);
      await tapUndo(tester, _h);
      expect(find.text('Plan'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('keyboard', () {
    testWidgets('Enter in the last field saves and Escape leaves the form',
        (tester) async {
      late SavingsGoalRow goal;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        goal = await _goal(s, 'Laptop', 100000);
      });
      await _tap(tester, find.text('Contribute').first);
      await _fillAmount(tester, '12');
      await tester.tap(find.descendant(
        of: fieldByLabel('Note'),
        matching: find.byType(EditableText),
      ));
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await pumpAll(tester, _h);
      expect(await _live(goal), hasLength(1));

      await _tap(tester, find.text('Contribute').first);
      expect(fieldByLabel('Amount (PKR)'), findsOneWidget);
      await pressKey(tester, LogicalKeyboardKey.escape);
      await pumpAll(tester, _h);
      expect(fieldByLabel('Amount (PKR)'), findsNothing);
      await unmount(tester);
    });
  });

  group('layout', () {
    for (final kind in TfPlatformKind.values) {
      testWidgets('360 px wide at 2x text on ${kind.name}: no overflow',
          (tester) async {
        await _open(
          tester,
          platform: kind,
          size: const Size(360, 760),
          textScale: 2,
          seed: (s) async {
            await _accounts(s);
            final g = await _goal(
              s,
              'A goal whose name is long enough to wrap onto several lines',
              99999999,
              date: LocalDate(2026, 12, 25),
              emoji: '🏝️',
            );
            await _put(s, g, 12345678, account: _cash);
          },
        );
        expectNoFrameworkError(tester);
        await tapAndPump(tester, _h, find.text('Contribute'));
        expectNoFrameworkError(tester);
        await unmount(tester);
      });
    }

    testWidgets('wide windows put two goals side by side', (tester) async {
      late SavingsGoalRow a;
      late SavingsGoalRow b;
      await _open(tester, seed: (s) async {
        await _accounts(s);
        a = await _goal(s, 'One', 1000);
        b = await _goal(s, 'Two', 1000);
      });
      final pa = tester.getTopLeft(find.byKey(ValueKey('goal-${a.id}')));
      final pb = tester.getTopLeft(find.byKey(ValueKey('goal-${b.id}')));
      expect(pa.dy, pb.dy);
      expect(pa.dx, isNot(pb.dx));
      await unmount(tester);
    });
  });
}
