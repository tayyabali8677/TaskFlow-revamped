/// The one way a screen reports that a write failed.
///
/// Optimistic UI (03 section 4.3: "must visibly revert on failed write") means
/// the screen shows the new state first, then writes. [runWrite] performs the
/// write and, if it throws, calls [revert] so the UI goes back, shows a
/// localised toast, and sends the exception to the [ErrorReporter]. The user
/// never sees exception text.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../errors/error_reporter.dart';

/// Runs [write]. Returns true when it succeeded.
///
/// On failure, in this order: [revert] (so the next frame is already right),
/// the error is reported, then an error toast with [message] (default: "That
/// change could not be saved. It was put back.") unless [context] is gone.
/// A throwing [revert] is reported too and never masks the original failure.
Future<bool> runWrite(
  BuildContext context,
  WidgetRef ref, {
  required Future<void> Function() write,
  VoidCallback? revert,
  String? message,
  String where = 'write',
}) async {
  // Read everything that needs a live context first: the write is async.
  final reporter = ref.read(errorReporterProvider);
  final scope = TfOverlayScope.maybeOf(context);
  final l10n = context.l10n;
  try {
    await write();
    return true;
  } catch (error, stack) {
    try {
      revert?.call();
    } catch (revertError, revertStack) {
      reporter.report(revertError, revertStack, where: '$where.revert');
    }
    reporter.report(error, stack, where: where);
    scope?.showToast(
      TfToastData(
        message: message ?? l10n.errorWriteFailed,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.error,
      ),
    );
    return false;
  }
}
