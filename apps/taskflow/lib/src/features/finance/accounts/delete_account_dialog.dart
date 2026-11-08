/// Delete an account (O-37).
///
/// An account that any record names cannot be deleted: the money really moved,
/// and the history that names the account must stay readable. The dialog says
/// how many records name it and offers to archive it instead. An account with
/// no records can be deleted, and the toast that follows offers Undo.
library;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

/// What the person chose.
enum DeleteAccountChoice { delete, archive }

/// Asks about deleting [account], which [recordCount] records name. Resolves
/// with the choice, or null when they cancel.
Future<DeleteAccountChoice?> showDeleteAccountDialog(
  BuildContext context, {
  required AccountRow account,
  required int recordCount,
}) {
  final l10n = context.l10n;
  return showTfDialog<DeleteAccountChoice>(
    context,
    barrierDismissible: true,
    barrierLabel: l10n.commonClose,
    builder: (ctx) {
      if (recordCount > 0) {
        return TfDialog(
          title: l10n.facctBlockedTitle(account.name),
          message: l10n.facctBlockedBody(recordCount),
          actions: [
            TfButton.secondary(
              label: l10n.facctReconcileClose,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            TfButton.primary(
              label: l10n.facctBlockedArchive,
              autofocus: true,
              onPressed: () =>
                  Navigator.of(ctx).pop(DeleteAccountChoice.archive),
            ),
          ],
        );
      }
      return TfDialog(
        title: l10n.facctDeleteTitle(account.name),
        message: l10n.facctDeleteBody,
        actions: [
          TfButton.secondary(
            label: l10n.facctCancel,
            autofocus: true,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TfButton.destructive(
            label: l10n.facctDeleteConfirm,
            onPressed: () => Navigator.of(ctx).pop(DeleteAccountChoice.delete),
          ),
        ],
      );
    },
  );
}
