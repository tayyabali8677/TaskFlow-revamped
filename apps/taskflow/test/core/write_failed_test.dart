import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/errors/error_reporter.dart';
import 'package:taskflow/src/core/feedback/write_failed.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/overlay_helpers.dart';
import '../support/pump_app.dart';

/// A checkbox-like row: shows [checked], flips it at once (optimistic), then
/// writes through [runWrite].
class _Row extends ConsumerStatefulWidget {
  const _Row({required this.write, this.revert, this.message});

  final Future<void> Function() write;
  final void Function()? revert;
  final String? message;

  @override
  ConsumerState<_Row> createState() => _RowState();
}

class _RowState extends ConsumerState<_Row> {
  bool checked = false;
  bool? result;

  Future<void> _toggle() async {
    setState(() => checked = true); // optimistic
    final ok = await runWrite(
      context,
      ref,
      write: widget.write,
      revert: () {
        widget.revert?.call();
        if (mounted) setState(() => checked = false);
      },
      message: widget.message,
      where: 'row',
    );
    result = ok;
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(checked ? 'done' : 'open'),
          TfButton.primary(label: 'Complete', onPressed: _toggle),
        ],
      );
}

void main() {
  testWidgets('success keeps the optimistic state and shows nothing',
      (tester) async {
    await pumpApp(tester, home: _Row(write: () async {}));
    await tapLabel(tester, 'Complete');
    expect(find.text('done'), findsOneWidget);
    expectNoToast('That change could not be saved. It was put back.');
  });

  testWidgets(
      'failure reverts, toasts in words, hides the exception, and '
      'reports it', (tester) async {
    final reporter = ErrorReporter(sink: (_) {}, debugMode: true);
    await pumpApp(
      tester,
      overrides: [errorReporterProvider.overrideWithValue(reporter)],
      home: _Row(
        write: () async => throw StateError('UNIQUE constraint failed: tasks'),
      ),
    );
    await tapLabel(tester, 'Complete');

    expect(find.text('open'), findsOneWidget, reason: 'reverted');
    expectToast('That change could not be saved. It was put back.');
    expect(find.textContaining('UNIQUE'), findsNothing);
    expect(find.textContaining('StateError'), findsNothing);
    expect(reporter.recent.single.where, 'row');
    expect(reporter.recent.single.errorType, 'StateError');
  });

  testWidgets('revert runs before the toast and a custom message wins',
      (tester) async {
    final order = <String>[];
    await pumpApp(
      tester,
      home: _Row(
        write: () async => throw StateError('x'),
        revert: () => order.add('revert'),
        message: 'Could not complete the task.',
      ),
    );
    await tapLabel(tester, 'Complete');
    order.add(
        'toast-visible:${find.text('Could not complete the task.').evaluate().isNotEmpty}');

    expect(order, ['revert', 'toast-visible:true']);
  });

  testWidgets('a throwing revert is reported and does not mask the failure',
      (tester) async {
    final reporter = ErrorReporter(sink: (_) {}, debugMode: true);
    await pumpApp(
      tester,
      overrides: [errorReporterProvider.overrideWithValue(reporter)],
      home: _Row(
        write: () async => throw StateError('write'),
        revert: () => throw ArgumentError('revert'),
      ),
    );
    await tapLabel(tester, 'Complete');

    expectToast('That change could not be saved. It was put back.');
    expect(
      reporter.recent.map((e) => e.where),
      containsAll(['row.revert', 'row']),
    );
  });
}
