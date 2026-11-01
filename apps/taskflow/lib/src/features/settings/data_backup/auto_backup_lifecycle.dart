/// Runs the automatic backup check on app start and whenever the app resumes.
///
/// Fire and forget: the check never blocks a frame and never throws into the
/// zone. A failure is recorded by `AutoBackup` and shown quietly in Settings.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../../di/data_providers.dart';
import 'backup_controller.dart';

class AutoBackupLifecycle extends ConsumerStatefulWidget {
  const AutoBackupLifecycle({
    super.key,
    required this.child,
    this.startupDelay = const Duration(seconds: 3),
  });

  final Widget child;

  /// Wait before the first check, so a backup never competes with the first
  /// screens for the disk and the UI isolate.
  final Duration startupDelay;

  @override
  ConsumerState<AutoBackupLifecycle> createState() =>
      _AutoBackupLifecycleState();
}

class _AutoBackupLifecycleState extends ConsumerState<AutoBackupLifecycle>
    with WidgetsBindingObserver {
  Timer? _startup;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startup = Timer(widget.startupDelay, () => unawaited(_check()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_check());
  }

  Future<void> _check() async {
    if (_checking || !mounted) return;
    _checking = true;
    try {
      final auto = await ref.read(autoBackupProvider.future);
      final outcome = await auto.runIfDue();
      if (!mounted) return;
      if (outcome == AutoBackupOutcome.completed ||
          outcome == AutoBackupOutcome.failed) {
        ref.invalidate(backupStatusProvider);
        ref.invalidate(vaultEntriesProvider);
      }
    } on Object {
      // The database or storage is not available (for example during
      // start-up errors); there is nothing to back up or nowhere to put it.
    } finally {
      _checking = false;
    }
  }

  @override
  void dispose() {
    _startup?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
