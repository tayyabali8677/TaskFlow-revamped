/// Guards an editor (task form, quick capture with text, a detail field being
/// edited) against losing work.
///
/// Wraps `TfUnsavedGuard`, so every way out is covered by one widget: popping
/// the route, closing the panel, Escape, the scrim, and Android hardware or
/// gesture back. While [dirty], leaving opens the unsaved-changes dialog
/// (O-04); only "Discard" lets go. Put it around the editor's content, inside
/// the route or panel it guards.
///
/// ```dart
/// UnsavedGuard(
///   dirty: controller.isDirty,
///   onSave: controller.trySave,   // optional: shows "Save" in the dialog
///   child: form,
/// )
/// ```
library;

import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

class UnsavedGuard extends StatelessWidget {
  const UnsavedGuard({
    super.key,
    required this.dirty,
    required this.child,
    this.onSave,
  });

  /// Whether there is anything to lose.
  final bool dirty;

  /// Saves and returns whether it worked. When given, the dialog offers "Save"
  /// and leaving proceeds only if it returns true.
  final Future<bool> Function()? onSave;

  final Widget child;

  Future<bool> _confirmDiscard(BuildContext context) async {
    final l10n = context.l10n;
    final choice = await showTfUnsavedChangesDialog(
      context,
      title: l10n.commonUnsavedTitle,
      message: l10n.commonUnsavedMessage,
      discardLabel: l10n.commonUnsavedDiscard,
      cancelLabel: l10n.commonUnsavedKeepEditing,
      saveLabel: onSave == null ? null : l10n.commonUnsavedSave,
    );
    return switch (choice) {
      TfUnsavedChoice.discard => true,
      TfUnsavedChoice.cancel => false,
      TfUnsavedChoice.save => await onSave!(),
    };
  }

  @override
  Widget build(BuildContext context) => TfUnsavedGuard(
        dirty: dirty,
        confirmDiscard: _confirmDiscard,
        child: child,
      );
}
