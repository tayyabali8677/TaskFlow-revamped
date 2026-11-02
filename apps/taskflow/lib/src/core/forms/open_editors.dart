/// Which editors (the task form, quick capture) are open right now.
///
/// Capture and the form are panels, not modal dialogs, so the "a modal is
/// open" check of the app-wide shortcuts does not see them. Without this,
/// Ctrl+N inside capture stacked a second capture on the first, and Ctrl+N
/// inside the form opened capture over a half-written task. `launchCapture`
/// asks here and does nothing while an editor is open.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A count of open editors. Plain state: nothing rebuilds on it.
final class OpenEditors {
  int _open = 0;

  bool get isOpen => _open > 0;

  /// An editor opened. Pair with [closed] in `dispose`.
  void opened() => _open++;

  void closed() {
    if (_open > 0) _open--;
  }
}

final openEditorsProvider = Provider<OpenEditors>((ref) => OpenEditors());
