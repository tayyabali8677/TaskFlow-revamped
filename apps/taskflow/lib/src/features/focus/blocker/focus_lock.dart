/// The focus lock (P7-T33): the part of the distraction blocker that needs no
/// permission and works on every build.
///
/// It is what the old app did: while a focus session exists, leaving asks
/// first ("Stay" or "Leave anyway"). Two ways of leaving are covered:
///
/// * **Closing the window** (Windows) or asking the app to exit: the host
///   below answers the platform's exit request.
/// * **Going back from the Focus hub** (Android back, Windows back
///   navigation): [FocusLockScope] around the hub.
///
/// It does not stop the person using another screen of the app (the floating
/// focus widget is there for exactly that) and it is not enforcement: it is a
/// question, and the answer is the person's. Whether the window-close request
/// reaches the app on a given Windows install is a device check
/// (OWNER-CHECKLIST section S).
library;

import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_router.dart' show appNavigatorKeyProvider;
import 'blocker_controller.dart';

/// Whether leaving should ask now: a session exists and the lock is on.
/// A lock whose setting has not loaded yet is on.
final focusLockActiveProvider = Provider<bool>((ref) {
  final session = ref.watch(blockerSessionActiveProvider);
  final lock = ref.watch(blockerControllerProvider.select((s) => s.focusLock));
  return session && lock;
});

/// Asks "Stay or Leave anyway". True when the person chose to leave.
Future<bool> confirmLeaveFocus(BuildContext context) {
  final l10n = context.l10n;
  return showTfConfirmDialog(
    context,
    title: l10n.blockerLockDialogTitle,
    message: l10n.blockerLockDialogBody,
    confirmLabel: l10n.blockerLockLeave,
    cancelLabel: l10n.blockerLockStay,
  );
}

/// Answers the platform's request to exit while a session runs. Mounted once,
/// above the app.
class FocusLockHost extends ConsumerStatefulWidget {
  const FocusLockHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<FocusLockHost> createState() => _FocusLockHostState();
}

class _FocusLockHostState extends ConsumerState<FocusLockHost> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onExitRequested: _onExitRequested);
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  Future<AppExitResponse> _onExitRequested() async {
    if (!ref.read(focusLockActiveProvider)) return AppExitResponse.exit;
    final context =
        ref.read(appNavigatorKeyProvider).currentState?.overlay?.context;
    if (context == null || !context.mounted) return AppExitResponse.exit;
    final leave = await confirmLeaveFocus(context);
    return leave ? AppExitResponse.exit : AppExitResponse.cancel;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Wraps the Focus hub so going back while the lock is on asks first.
class FocusLockScope extends ConsumerWidget {
  const FocusLockScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locked = ref.watch(focusLockActiveProvider);
    return PopScope<Object?>(
      canPop: !locked,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await confirmLeaveFocus(context);
        if (!leave || !context.mounted) return;
        final navigator = Navigator.of(context);
        // `pop` does not consult the PopScope again. With nothing to go back
        // to (the hub is the root) leaving means leaving the app, which is
        // what back does on Android.
        if (navigator.canPop()) {
          navigator.pop();
        } else {
          unawaited(SystemNavigator.pop());
        }
      },
      child: child,
    );
  }
}
