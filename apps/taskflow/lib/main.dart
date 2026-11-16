import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app.dart';
import 'src/bootstrap/bootstrap_gate.dart';
import 'src/core/errors/error_reporter.dart';
import 'src/features/onboarding/onboarding_providers.dart';
import 'src/features/progression/progression_lifecycle.dart';
import 'src/features/tour/tour_controller.dart';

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
      overrides: [
        errorReporterProvider.overrideWithValue(reporter),
        // First run opens setup (skippable); tests leave this off.
        onboardingEnabledProvider.overrideWithValue(true),
        // After setup, offer the guided tour once; tests leave this off.
        tourOfferEnabledProvider.overrideWithValue(true),
        // Daily login, hard-mode sweep, season end and the automation ticker.
        progressionLifecycleEnabledProvider.overrideWithValue(true),
      ],
      child: const BootstrapGate(child: TaskFlowApp()),
    ),
  );
}
