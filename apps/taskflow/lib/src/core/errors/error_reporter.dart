/// Where provider and write errors go: a bounded in-memory log and the debug
/// console. Never the UI.
///
/// A user sees `ErrorBoundary`'s fixed, localised text; the exception and stack
/// trace stay here, for the developer console, tests and a future "copy
/// diagnostics" action. This is the one place raw error text is allowed to
/// exist.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One reported failure.
@immutable
final class ReportedError {
  const ReportedError({
    required this.error,
    required this.stackTrace,
    required this.where,
    required this.at,
  });

  final Object error;
  final StackTrace? stackTrace;

  /// A short developer label: a provider name or a screen, never user text.
  final String where;
  final DateTime at;
}

/// Collects errors. Keeps the newest [capacity] and prints each to the debug
/// console.
class ErrorReporter {
  ErrorReporter({
    this.capacity = 50,
    DateTime Function()? clock,
    void Function(String message)? sink,
  })  : _clock = clock ?? DateTime.now,
        _sink = sink ?? _debugSink;

  /// How many reports are remembered. Older ones are dropped.
  final int capacity;
  final DateTime Function() _clock;
  final void Function(String message) _sink;
  final List<ReportedError> _recent = [];

  static void _debugSink(String message) => debugPrint(message);

  /// Newest last. An unmodifiable copy.
  List<ReportedError> get recent => List.unmodifiable(_recent);

  /// Records [error]. The same error object reported twice in a row (a widget
  /// rebuilding with the same failed `AsyncValue`) is recorded once.
  void report(Object error, StackTrace? stackTrace, {String where = 'app'}) {
    if (_recent.isNotEmpty && identical(_recent.last.error, error)) return;
    _recent.add(
      ReportedError(
        error: error,
        stackTrace: stackTrace,
        where: where,
        at: _clock(),
      ),
    );
    if (_recent.length > capacity) {
      _recent.removeRange(0, _recent.length - capacity);
    }
    _sink('[taskflow] error in $where: $error');
  }

  void clear() => _recent.clear();
}

/// The app's reporter. `main` overrides it with the instance the
/// [ErrorReportingObserver] also uses.
final errorReporterProvider = Provider<ErrorReporter>((ref) => ErrorReporter());

/// Sends every provider failure (a stream or future that errors, a provider
/// that throws) to an [ErrorReporter].
base class ErrorReportingObserver extends ProviderObserver {
  ErrorReportingObserver(this.reporter);

  final ErrorReporter reporter;

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    reporter.report(
      error,
      stackTrace,
      where: context.provider.name ?? context.provider.runtimeType.toString(),
    );
  }
}
