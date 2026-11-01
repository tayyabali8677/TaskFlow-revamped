/// An Undo toast that survives the widget which started the action.
///
/// Archiving, moving or deleting an item removes its row, so the menu button
/// (and the `WidgetRef` it holds) is gone by the time the write returns.
/// `showUndoToast` reads the ref and the context at that moment; this captures
/// what the toast needs up front (the overlay, the localisations, the undo
/// stack) and shows it later.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/undo/undo_service.dart';
import '../../l10n/l10n.dart';

class UndoToaster {
  UndoToaster(BuildContext context, WidgetRef ref)
      : _scope = TfOverlayScope.maybeOf(context),
        _l10n = context.l10n,
        _service = ref.read(undoServiceProvider);

  final TfOverlayController? _scope;
  final AppLocalizations _l10n;
  final UndoService _service;

  /// Records [undo] and shows [message] with an Undo button.
  void show({
    required String message,
    required UndoAction undo,
    String? debugLabel,
  }) {
    final scope = _scope;
    if (scope == null) return;
    final entry = _service.record(undo, debugLabel: debugLabel);
    scope.showToast(
      TfToastData(
        message: message,
        dismissLabel: _l10n.commonDismiss,
        actionLabel: _l10n.undoAction,
        onAction: () {
          unawaited(() async {
            final result = await _service.undo(entry);
            showUndoResult(scope, _l10n, result);
          }());
        },
      ),
    );
  }
}
