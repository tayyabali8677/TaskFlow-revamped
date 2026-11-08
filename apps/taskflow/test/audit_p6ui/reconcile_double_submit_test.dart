/// P6 UI audit: Enter pressed twice in the reconcile reason field records one
/// adjustment, not two (two adjustments would move the balance twice).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/features/finance/accounts/accounts_screen.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/finance/finance_harness.dart';
import '../features/finance/planning_test_support.dart';

void main() {
  testWidgets('a double Enter records one adjustment', (tester) async {
    final h = await openFinance(
      tester,
      const AccountsScreen(),
      seed: (s) async {
        await s.account('Cash', opening: 100000);
      },
    );
    await chooseFromMenu(tester, h, 'Actions for Cash', 'Reconcile');
    await typeInto(tester, 'Balance shown by the bank or wallet', '1,020.00');
    final reason = find.descendant(
      of: find.byWidgetPredicate(
        (w) =>
            w is TfTextField && w.semanticLabel == 'Reason for the adjustment',
      ),
      matching: find.byType(EditableText),
    );
    await tester.tap(reason);
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await pumpAll(tester, h);
    final tx = await h.write(
      () => h.container.read(transactionRepositoryProvider).listLive(),
    );
    expect(tx, hasLength(1), reason: 'the adjustment was recorded twice');
    await unmount(tester);
  });
}
