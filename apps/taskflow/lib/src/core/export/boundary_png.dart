/// Saves what a `RepaintBoundary` shows as a PNG file, through the same file
/// gateway as every other export (a save dialog on a computer, the share or
/// save sheet on a phone).
///
/// Used by the mind map and the whiteboard ("Save as image"); the export
/// framework can take the same call later as one more output.
library;

import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../features/settings/data_backup/file_gateway.dart';
import '../../l10n/l10n.dart';
import '../errors/error_reporter.dart';

/// Captures the boundary behind [boundaryKey] and saves it as [fileName].
/// Tells the person the outcome in a toast. Never throws.
Future<bool> saveBoundaryAsPng(
  BuildContext context,
  WidgetRef ref, {
  required GlobalKey boundaryKey,
  required String dialogTitle,
  required String fileName,
  required String doneMessage,
  required String failedMessage,
  String where = 'png.save',
}) async {
  final l10n = context.l10n;
  final scope = TfOverlayScope.maybeOf(context);
  final gateway = ref.read(fileGatewayProvider);
  final reporter = ref.read(errorReporterProvider);
  void toast(String message, TfToastKind kind) => scope?.showToast(
        TfToastData(
          message: message,
          dismissLabel: l10n.commonDismiss,
          kind: kind,
        ),
      );
  try {
    final boundary = boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) throw StateError('nothing to capture');
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('no image data');
    final saved = await gateway.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      bytes: data.buffer.asUint8List(),
      mimeType: 'image/png',
    );
    if (saved) toast(doneMessage, TfToastKind.success);
    return saved;
  } on Object catch (error, stack) {
    reporter.report(error, stack, where: where);
    toast(failedMessage, TfToastKind.error);
    return false;
  }
}
