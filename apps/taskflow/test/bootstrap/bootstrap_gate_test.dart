import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/bootstrap/bootstrap_error_screen.dart';
import 'package:taskflow/src/bootstrap/bootstrap_gate.dart';
import 'package:taskflow/src/bootstrap/startup_loading_screen.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:tf_data/tf_data.dart';

void main() {
  testWidgets('shows the child once the database and device are ready', (
    tester,
  ) async {
    final db = TaskFlowDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWith((ref) async => db)],
        child: const BootstrapGate(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text('app', key: Key('app')),
          ),
        ),
      ),
    );
    // ST-04: the launch screen, with a progress bar, while the database opens.
    expect(find.byType(StartupLoadingScreen), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    // The gate also reads the stored module choice and first-run marker
    // (two small queries) before it shows the app.
    for (var i = 0;
        i < 100 && find.byKey(const Key('app')).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }

    expect(find.byKey(const Key('app')), findsOneWidget);
    expect(find.byType(BootstrapErrorScreen), findsNothing);
  });

  testWidgets(
      'a failing database open shows plain words, never the raw '
      'message', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith(
            (ref) => Future<TaskFlowDatabase>.error(
              StateError('disk is on fire'),
            ),
          ),
        ],
        child: const BootstrapGate(child: SizedBox.shrink()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BootstrapErrorScreen), findsOneWidget);
    expect(find.textContaining('disk is on fire'), findsNothing);
    expect(find.text('TaskFlow could not start'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a FileSystemException reaches the error screen promptly', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          databaseProvider.overrideWith(
            (ref) => Future<TaskFlowDatabase>.error(
              const FileSystemException('cannot open', '/x/taskflow.sqlite'),
            ),
          ),
        ],
        child: const BootstrapGate(child: SizedBox.shrink()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(BootstrapErrorScreen), findsOneWidget);
    expect(find.textContaining('cannot open'), findsNothing);
    expect(find.text('TaskFlow could not start'), findsOneWidget);
  });
}
