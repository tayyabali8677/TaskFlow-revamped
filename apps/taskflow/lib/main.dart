import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app.dart';
import 'src/bootstrap/bootstrap_gate.dart';
import 'src/core/errors/error_reporter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final reporter = ErrorReporter();
  runApp(
    ProviderScope(
      // A failed bootstrap must reach the error screen at once; Riverpod's
      // default retries Exceptions (SqliteException, FileSystemException) with
      // backoff, which would show a spinner for ~30s first.
      retry: (retryCount, error) => null,
      // Provider failures go to the reporter (developer console, bounded
      // log), never to the UI: ErrorBoundary shows fixed, localised text.
      observers: [ErrorReportingObserver(reporter)],
      overrides: [errorReporterProvider.overrideWithValue(reporter)],
      child: const BootstrapGate(child: TaskFlowApp()),
    ),
  );
}
