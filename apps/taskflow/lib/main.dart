import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app.dart';
import 'src/bootstrap/bootstrap_gate.dart';
import 'src/core/errors/error_reporter.dart';
import 'src/di/blocker_providers.dart';
import 'src/di/update_providers.dart';
import 'src/di/voice_real.dart';
import 'src/features/onboarding/onboarding_providers.dart';
import 'src/features/progression/progression_lifecycle.dart';
import 'src/features/tour/tour_controller.dart';
import 'src/platform/blocker/android_blocker_platform.dart';
import 'src/platform/updates/update_feed_client.dart';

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
        // The update check's HTTPS GET (P15-T09); tests use a fake.
        updateFeedClientProvider.overrideWithValue(const IoUpdateFeedClient()),
        // Offline voice input with a downloaded model (P15-T10), Android only;
        // off until the person turns it on.
        if (defaultTargetPlatform == TargetPlatform.android) ...[
          ...realVoiceOverrides(),
          // App blocking during focus sessions (P15-T11, D-14); off until the
          // person turns it on and grants the two permissions.
          blockerPlatformProvider.overrideWith((ref) {
            const platform = AndroidBlockerPlatform();
            ref.onDispose(platform.stopEnforcing);
            return platform;
          }),
        ],
        // Daily login, hard-mode sweep, season end and the automation ticker.
        progressionLifecycleEnabledProvider.overrideWithValue(true),
      ],
      child: const BootstrapGate(child: TaskFlowApp()),
    ),
  );
}
