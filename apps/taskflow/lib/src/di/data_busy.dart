/// One "a whole-database operation is running" flag for Data and backup.
///
/// Import, restore, backup now and export all read or rewrite the same data,
/// and both sections live on one screen, so they must not overlap. The
/// controllers take this flag themselves ([DataBusy.tryBegin]); disabling
/// buttons is only the courtesy, not the guard.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DataOperation { importing, restoring, backingUp, exporting, maintenance }

class DataBusy extends Notifier<DataOperation?> {
  @override
  DataOperation? build() => null;

  /// Claims the flag. False when another operation holds it.
  bool tryBegin(DataOperation operation) {
    if (state != null) return false;
    state = operation;
    return true;
  }

  void end(DataOperation operation) {
    if (state == operation) state = null;
  }
}

final dataBusyProvider = NotifierProvider<DataBusy, DataOperation?>(
  DataBusy.new,
);
