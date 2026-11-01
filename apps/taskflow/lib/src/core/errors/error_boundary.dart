/// Turns an `AsyncValue` into loading, data or a calm error.
///
/// The only text an `ErrorBoundary` ever shows is fixed and localised (app
/// scaffold spec; 03 section 4: "no raw exception text"). The exception goes to
/// the [ErrorReporter]. `TfErrorState` has its own guard against exception-like
/// text; this widget never gives it any.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'error_reporter.dart';

/// How much of the screen the error replaces (`TfErrorLevel`, 03 section 4.3).
enum ErrorBoundaryLevel {
  /// A card in place of one component's content.
  component,

  /// The whole content area; navigation keeps working.
  screen,
}

/// Renders [value]:
///
///  * data (even while refreshing, and even if a refresh failed after data
///    arrived): [data];
///  * loading with nothing yet: [loading], by default a task-list skeleton,
///    never a spinner and never a false zero;
///  * an error with nothing to show: a localised error state with a retry
///    ([onRetry]) and, at screen level, "Go back" ([onBack]).
class ErrorBoundary<T> extends ConsumerStatefulWidget {
  const ErrorBoundary({
    super.key,
    required this.value,
    required this.data,
    this.loading,
    this.level = ErrorBoundaryLevel.screen,
    this.onRetry,
    this.onBack,
    this.reportAs = 'screen',
    this.title,
    this.message,
  });

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T value) data;

  /// Replaces the default skeleton.
  final WidgetBuilder? loading;

  final ErrorBoundaryLevel level;

  /// Hides the retry button when null.
  final VoidCallback? onRetry;

  /// Shows "Go back" at screen level when set.
  final VoidCallback? onBack;

  /// Developer label for the report, for example `TasksScreen`.
  final String reportAs;

  /// Optional localised overrides of the generic title and message, for a
  /// screen with something more useful to say ("Today could not be loaded").
  final String? title;
  final String? message;

  @override
  ConsumerState<ErrorBoundary<T>> createState() => _ErrorBoundaryState<T>();
}

class _ErrorBoundaryState<T> extends ConsumerState<ErrorBoundary<T>> {
  @override
  void initState() {
    super.initState();
    _reportIfFailed();
  }

  @override
  void didUpdateWidget(ErrorBoundary<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _reportIfFailed();
  }

  void _reportIfFailed() {
    final v = widget.value;
    if (!v.hasError || v.hasValue) return;
    final error = v.error!;
    final stack = v.stackTrace;
    final reporter = ref.read(errorReporterProvider);
    // After the frame: never mutate shared state while building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      reporter.report(error, stack, where: widget.reportAs);
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value.hasValue) return widget.data(context, value.requireValue);
    // A retry in flight keeps the error card up with its button disabled, so
    // the screen does not flicker through a skeleton and back.
    if (value.hasError) return _errorState(context, retrying: value.isLoading);
    return widget.loading?.call(context) ??
        TfSkeletonList(semanticLabel: context.l10n.commonLoading);
  }

  Widget _errorState(BuildContext context, {required bool retrying}) {
    final l10n = context.l10n;
    final retry = widget.onRetry;
    switch (widget.level) {
      case ErrorBoundaryLevel.component:
        return TfErrorState.component(
          title: widget.title ?? l10n.errorComponentTitle,
          message: widget.message ?? l10n.errorGenericBody,
          retryLabel: l10n.errorRetry,
          retryingLabel: l10n.errorRetrying,
          retrying: retrying,
          onRetry: retry,
        );
      case ErrorBoundaryLevel.screen:
        return TfErrorState.screen(
          title: widget.title ?? l10n.errorGenericTitle,
          message: widget.message ?? l10n.errorGenericBody,
          retryLabel: l10n.errorRetry,
          retryingLabel: l10n.errorRetrying,
          retrying: retrying,
          onRetry: retry,
          secondaryLabel: widget.onBack == null ? null : l10n.errorGoBack,
          onSecondary: widget.onBack,
        );
    }
  }
}
