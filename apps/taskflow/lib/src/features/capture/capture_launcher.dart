/// The seam between the shell's "New" control and quick capture.
///
/// The shell (desktop "New", Android add button, Ctrl+N) calls
/// [launchCapture]. It never knows what opens: a later task (P1-T12) replaces
/// [captureLauncherProvider] with the real flow, and nothing else changes.
/// Capture is an overlay (dialog on desktop, bottom sheet on Android), never a
/// route, so Android back dismisses it first and the page underneath keeps its
/// place.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_domain/tf_domain.dart' show LocalDate;
import 'package:tf_ui/tf_ui.dart';

import '../../core/forms/open_editors.dart';
import '../../di/providers.dart' show todayProvider;
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart' show projectsPath;
import '../tasks/form/task_form.dart';
import 'quick_capture.dart';

/// What the caller knows when it opens capture.
@immutable
final class CaptureRequest {
  const CaptureRequest({
    this.asSheet = false,
    this.projectId,
    this.areaId,
    this.tagId,
    this.dueDate,
  });

  /// A bottom sheet (Android) instead of a dialog (desktop).
  final bool asSheet;

  /// Context default for the due date: capture opened from Today starts on
  /// today (P16-K3). The person's own choice (a chip, or a date in the text)
  /// wins, and a default is never an edit.
  final LocalDate? dueDate;

  /// Context defaults: capture from a project view preselects it.
  final String? projectId;
  final String? areaId;
  final String? tagId;
}

/// Opens quick capture.
abstract interface class CaptureLauncher {
  /// Resolves when capture closes.
  Future<void> open(BuildContext context, CaptureRequest request);
}

/// Opens quick capture; when the user picks "More options" it opens the full
/// task form with the typed title, project, priority, date and tags carried
/// over.
final class QuickCaptureLauncher implements CaptureLauncher {
  const QuickCaptureLauncher();

  @override
  Future<void> open(BuildContext context, CaptureRequest request) async {
    final more = await showQuickCapture(context, request);
    if (more != null && context.mounted) {
      await showTaskForm(context, initial: more);
    }
  }
}

/// Says capture is not built yet, in the right container for the platform. The
/// control is never dead.
final class PlaceholderCaptureLauncher implements CaptureLauncher {
  const PlaceholderCaptureLauncher();

  @override
  Future<void> open(BuildContext context, CaptureRequest request) {
    final l10n = context.l10n;
    if (request.asSheet) {
      return showTfSheet<void>(
        context,
        title: l10n.shellCaptureTitle,
        dismissLabel: l10n.commonClose,
        builder: (context) => Padding(
          padding: const EdgeInsets.all(TfSpacing.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.shellCaptureBody,
                  style: DefaultTextStyle.of(context).style),
              const SizedBox(height: TfSpacing.s5),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TfButton.secondary(
                  label: l10n.shellCaptureClose,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return showTfDialog<void>(
      context,
      barrierDismissible: true,
      barrierLabel: l10n.commonClose,
      builder: (context) => TfDialog(
        title: l10n.shellCaptureTitle,
        message: l10n.shellCaptureBody,
        actions: [
          TfButton.secondary(
            label: l10n.shellCaptureClose,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// The active launcher: quick capture, which hands "More options" to the task
/// form. Override to replace it.
final captureLauncherProvider = Provider<CaptureLauncher>(
  (ref) => const QuickCaptureLauncher(),
);

/// What capture starts with because of where it was opened (P16-K3): from
/// Today, due today; from a project's page, in that project. Anywhere else,
/// nothing.
typedef CaptureContext = ({LocalDate? dueDate, String? projectId});

/// The context defaults of the screen at [path].
CaptureContext captureContextOf(String path, LocalDate today) {
  final segments = Uri.parse(path).pathSegments;
  if (segments.length == 1 && segments.first == TfDestination.today.name) {
    return (dueDate: today, projectId: null);
  }
  final projects = Uri.parse(projectsPath).pathSegments.single;
  if (segments.length == 2 && segments.first == projects) {
    return (dueDate: null, projectId: segments[1]);
  }
  return (dueDate: null, projectId: null);
}

/// The context defaults of the screen showing under [context], if it is
/// under the app's router.
CaptureContext captureContextAt(BuildContext context, LocalDate today) {
  final router = GoRouter.maybeOf(context);
  if (router == null) return (dueDate: null, projectId: null);
  return captureContextOf(
    router.routerDelegate.currentConfiguration.uri.path,
    today,
  );
}

/// What the shells and shortcuts call. A project, area or tag the caller
/// names wins over the screen's defaults.
Future<void> launchCapture(
  BuildContext context,
  WidgetRef ref, {
  required bool asSheet,
  String? projectId,
  String? areaId,
  String? tagId,
}) {
  // One editor at a time: Ctrl+N inside capture or the task form must not
  // stack another on top of what is being written.
  if (ref.read(openEditorsProvider).isOpen) return Future<void>.value();
  final here = captureContextAt(context, ref.read(todayProvider));
  return ref.read(captureLauncherProvider).open(
        context,
        CaptureRequest(
          asSheet: asSheet,
          projectId: projectId ?? here.projectId,
          areaId: areaId,
          tagId: tagId,
          dueDate: here.dueDate,
        ),
      );
}
