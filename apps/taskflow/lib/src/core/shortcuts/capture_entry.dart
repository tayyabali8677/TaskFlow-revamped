/// Opens quick capture from code that has a [ProviderContainer] rather than a
/// `WidgetRef` and must not import the capture feature itself (the command
/// palette runs "Create task" after it has closed, when its own widgets are
/// gone). It lives in `core`, next to the app-wide shortcuts that do the same
/// for Ctrl+N, because bridging features is what `core` is for.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/platform.dart';
import '../../di/providers.dart' show todayProvider;
import '../../features/capture/capture_launcher.dart';
import '../forms/open_editors.dart';

/// Opens quick capture, as Ctrl+N does: a dialog on desktop, a sheet on
/// Android, and nothing while another editor is already open.
Future<void> openQuickCapture(
  BuildContext context,
  ProviderContainer container,
) {
  if (container.read(openEditorsProvider).isOpen) return Future.value();
  final android =
      container.read(platformKindProvider) == TfPlatformKind.android;
  final here = captureContextAt(context, container.read(todayProvider));
  return container.read(captureLauncherProvider).open(
        context,
        CaptureRequest(
          asSheet: android,
          projectId: here.projectId,
          dueDate: here.dueDate,
        ),
      );
}
