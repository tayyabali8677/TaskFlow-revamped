import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

/// The back arrow of a page header (`TfPageHeader`, `TfBackButton`) by its
/// spoken label ("Back to Settings"). The arrow is an icon button, so its
/// words are the semantics label and the tooltip, not a `Text`.
Finder findBackArrow(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
      description: 'back arrow labelled "$label"',
    );
