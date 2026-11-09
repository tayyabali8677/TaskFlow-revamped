/// The words every canvas screen shares (zoom, fit, step, move, grow), so the
/// package holds none and each screen only adds its own title and empty text.
library;

import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

TfCanvasLabels canvasLabelsOf(
  AppLocalizations l10n, {
  required String canvasLabel,
  required String emptyTitle,
  required String emptyMessage,
  required String errorTitle,
  String? errorMessage,
  bool retry = true,
}) =>
    TfCanvasLabels(
      canvasLabel: canvasLabel,
      zoomIn: l10n.cvsZoomIn,
      zoomOut: l10n.cvsZoomOut,
      zoomFit: l10n.cvsFit,
      previousItem: l10n.cvsPrevious,
      nextItem: l10n.cvsNext,
      zoomPercent: l10n.cvsZoomPercent,
      minimap: l10n.cvsMinimap,
      moveLeft: l10n.cvsMoveLeft,
      moveRight: l10n.cvsMoveRight,
      moveUp: l10n.cvsMoveUp,
      moveDown: l10n.cvsMoveDown,
      grow: l10n.cvsGrow,
      shrink: l10n.cvsShrink,
      openItem: l10n.cvsOpen,
      deleteItem: l10n.cvsDelete,
      loading: l10n.cvsLoading,
      emptyTitle: emptyTitle,
      emptyMessage: emptyMessage,
      errorTitle: errorTitle,
      errorMessage: errorMessage,
      retry: retry ? l10n.cvsRetry : null,
    );
