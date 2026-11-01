import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../l10n/l10n.dart';

/// Opens quick capture from the shell (desktop "New", Android add button).
typedef CaptureLauncher = Future<void> Function(BuildContext context);

/// The shell's hook for quick capture.
///
/// Null until the capture flow exists (the Today task adds it); the shells then
/// open [showCapturePlaceholder], so the control is never dead.
final captureLauncherProvider = Provider<CaptureLauncher?>((ref) => null);

/// What the shells call: the real launcher when provided, else the placeholder.
Future<void> launchCapture(
  BuildContext context,
  WidgetRef ref, {
  required bool asSheet,
}) {
  final launcher = ref.read(captureLauncherProvider);
  if (launcher != null) return launcher(context);
  return showCapturePlaceholder(context, asSheet: asSheet);
}

/// A plain panel saying quick capture is not built yet: a bottom sheet on
/// Android, a dialog on desktop.
Future<void> showCapturePlaceholder(
  BuildContext context, {
  required bool asSheet,
}) {
  final c = TfColorSet.of(context);
  if (asSheet) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => const _CapturePanel(),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: const _CapturePanel(),
      ),
    ),
  );
}

class _CapturePanel extends StatelessWidget {
  const _CapturePanel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(TfSpacing.s6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.shellCaptureTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: TfSpacing.s3),
          Text(l10n.shellCaptureBody, style: theme.textTheme.bodyLarge),
          const SizedBox(height: TfSpacing.s5),
          Align(
            alignment: Alignment.centerRight,
            child: TfButton.secondary(
              label: l10n.shellCaptureClose,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}
