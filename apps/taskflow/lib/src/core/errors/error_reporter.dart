/// Where provider and write errors go: a bounded in-memory log and the debug
/// console. Never the UI.
///
/// Raw exception text can contain SQL with bound user text (Drift and SQLite
/// messages do), so it is treated as sensitive:
///  * in release builds only the failing area and the exception's type reach
///    the console, never its message;
///  * the in-memory log keeps the type and, in debug builds only, a truncated
///    message; it never keeps the exception object or the stack trace;
///  * [ErrorReporter.recent] must never be exported, shared or shown as-is.
///    A future "copy diagnostics" action must build its own, reviewed output.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'storage_errors.dart';

/// One reported failure, reduced to what is safe to keep.
@immutable
final class ReportedError {
  const ReportedError({
    required this.errorType,
    required this.message,
    required this.where,
    required this.at,
  });

  /// The exception's runtime type, for example `SqliteException`.
  final String errorType;

  /// The exception text, truncated, in debug builds; empty in release builds.
  final String message;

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
    bool? debugMode,
  })  : _clock = clock ?? DateTime.now,
        _sink = sink ?? _consoleSink,
        _debugMode = debugMode ?? kDebugMode;

  /// How many reports are remembered. Older ones are dropped.
  final int capacity;

  /// Longest message kept (debug builds).
  static const int maxMessageLength = 300;

  final DateTime Function() _clock;
  final void Function(String message) _sink;
  final bool _debugMode;
  final List<ReportedError> _recent = [];
  int? _lastIdentity;

  static void _consoleSink(String message) => debugPrint(message);

  /// Raised when a reported failure was "the device is out of space" (ST-07).
  /// The app-wide notice listens; [clearStorageFull] lowers it once a write
  /// has worked again.
  final ValueNotifier<bool> storageFull = ValueNotifier<bool>(false);

  void clearStorageFull() => storageFull.value = false;

  /// Newest last. An unmodifiable copy. Not for export (see the library doc).
  List<ReportedError> get recent => List.unmodifiable(_recent);

  /// Records [error]. The same error object reported twice in a row (a widget
  /// rebuilding with the same failed `AsyncValue`) is recorded once. The stack
  /// trace is accepted so callers do not have to drop it, but it is not kept.
  void report(Object error, StackTrace? stackTrace, {String where = 'app'}) {
    // Read before the repeat check: after the flag is cleared, the same
    // failure happening again must raise it again.
    if (isStorageFullError(error)) storageFull.value = true;
    final identity = identityHashCode(error);
    if (_recent.isNotEmpty && _lastIdentity == identity) return;
    _lastIdentity = identity;

    final type = error.runtimeType.toString();
    var message = '';
    if (_debugMode) {
      message = error.toString();
      if (message.length > maxMessageLength) {
        message = '${message.substring(0, maxMessageLength)}...';
      }
    }
    _recent.add(
      ReportedError(
          errorType: type, message: message, where: where, at: _clock()),
    );
    if (_recent.length > capacity) {
      _recent.removeRange(0, _recent.length - capacity);
    }
    _sink(
      _debugMode
          ? '[taskflow] error in $where: $type: $message'
          : '[taskflow] error in $where: $type',
    );
  }

  void clear() {
    _recent.clear();
    _lastIdentity = null;
  }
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
