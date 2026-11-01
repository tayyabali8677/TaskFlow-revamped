import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app.dart';
import 'src/bootstrap/bootstrap_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      // A failed bootstrap must reach the error screen at once; Riverpod's
      // default retries Exceptions (SqliteException, FileSystemException) with
      // backoff, which would show a spinner for ~30s first.
      retry: (retryCount, error) => null,
      child: const BootstrapGate(child: TaskFlowApp()),
    ),
  );
}
