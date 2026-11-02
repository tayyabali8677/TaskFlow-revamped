/// Connects the scheduler to the app: turns it on when sync is set up, wakes
/// it when the app resumes. Mounted once, above the router.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/sync_providers.dart';
import 'sync_controller.dart';
import 'sync_scheduler.dart';

final syncSchedulerProvider = Provider<SyncScheduler>((ref) {
  final scheduler = SyncScheduler(
    runSync: () => ref.read(syncControllerProvider.notifier).syncNow(),
    runMaintenance: () => ref.read(syncControllerProvider.notifier).maintain(),
    localWrites: () => ref.read(syncLocalWritesProvider)(),
  );
  ref.onDispose(scheduler.dispose);
  return scheduler;
});

class SyncLifecycle extends ConsumerStatefulWidget {
  const SyncLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SyncLifecycle> createState() => _SyncLifecycleState();
}

class _SyncLifecycleState extends ConsumerState<SyncLifecycle>
    with WidgetsBindingObserver {
  late final SyncScheduler _scheduler;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduler = ref.read(syncSchedulerProvider);
    ref.listenManual(syncSettingsProvider, (_, next) {
      _scheduler.setEnabled(next.value?.isSetUp ?? false);
    }, fireImmediately: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _scheduler.onResume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
