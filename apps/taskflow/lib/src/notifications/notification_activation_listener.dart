import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/focus/focus_controller.dart';
import '../features/reminders/reminder_reconciler.dart'
    show reminderActionDone, reminderActionSnooze;
import '../di/providers.dart' show databaseProvider, syncContextProvider;
import '../features/reminders/reminder_service_providers.dart';
import '../l10n/l10n.dart';
import 'focus_presence.dart';
import 'notification_link.dart';
import 'notification_providers.dart';
import 'notification_scheduler.dart';

/// Initialises the scheduler at startup and sends a tapped reminder to its
/// screen.
///
/// Two paths, both needed: a tap that launched the app arrives through
/// `launchActivation`; a tap while the app runs arrives on `activations`. The
/// scheduler must be initialised at every launch, not lazily, or the Windows
/// toast activator is not registered when a toast launches a closed app.
///
/// A failure to initialise never blocks the app: it is reported and reminders
/// just do not work.
class NotificationActivationListener extends ConsumerStatefulWidget {
  const NotificationActivationListener({
    super.key,
    required this.router,
    required this.child,
  });

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<NotificationActivationListener> createState() =>
      _NotificationActivationListenerState();
}

class _NotificationActivationListenerState
    extends ConsumerState<NotificationActivationListener> {
  StreamSubscription<NotificationActivation>? _subscription;

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Localised text for the OS (channel name) needs the localisations, so
    // start once they are available, not in initState.
    if (_started) return;
    _started = true;
    final l10n = context.l10n;
    unawaited(
      _start(
        NotificationStrings(
          channelName: l10n.remindersChannelName,
          channelDescription: l10n.remindersChannelDescription,
        ),
      ),
    );
  }

  Future<void> _start(NotificationStrings strings) async {
    final scheduler = ref.read(notificationSchedulerProvider);
    try {
      await scheduler.initialize(strings: strings);
      _subscription = scheduler.activations.listen(_handle);
      // Re-plan and register reminders at every launch (P1-T20). The service
      // is quiet on failure; it never blocks the app.
      if (ref.read(reminderServiceEnabledProvider)) {
        await _databaseReady();
        if (!mounted) return;
        ref.read(reminderTriggersProvider).start();
      }
      final launch = await scheduler.launchActivation();
      if (launch != null) _handle(launch);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'notifications',
          context:
              ErrorDescription('while starting the notification scheduler'),
        ),
      );
    }
  }

  void _handle(NotificationActivation activation) {
    // A button on the ongoing focus notification (Android): Pause, Resume or
    // End go to the timer; they never navigate.
    if (isFocusPresenceAction(activation.actionId)) {
      unawaited(_runFocusAction(activation.actionId!));
      return;
    }
    // A button (Mark done, Snooze) is an action, not a navigation.
    final link = NotificationLink.tryParse(activation.payload);
    final action = activation.actionId ?? link?.action;
    if (ref.read(reminderServiceEnabledProvider) &&
        (action == reminderActionDone || action == reminderActionSnooze)) {
      unawaited(_runAction(activation));
      return;
    }
    _navigate(activation);
  }

  /// The repositories need the opened database; a button tapped on a cold
  /// start arrives before it is ready.
  Future<void> _databaseReady() async {
    await ref.read(databaseProvider.future);
    await ref.read(syncContextProvider.future);
  }

  Future<void> _runAction(NotificationActivation activation) async {
    try {
      await _databaseReady();
      if (!mounted) return;
      await ref.read(reminderActionHandlerProvider).handle(activation);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'notifications',
          context: ErrorDescription('while handling a reminder button'),
        ),
      );
    }
  }

  /// Pause, Resume or End from the ongoing notification. Waits for the
  /// controller to load (a button tapped on a cold start arrives before it
  /// has restored the stored timer). A timer that already is in the state the
  /// button asks for is left alone (the controller's commands are idempotent).
  Future<void> _runFocusAction(String actionId) async {
    try {
      final controller = ref.read(focusControllerProvider.notifier);
      await ref.read(focusControllerProvider.future);
      if (!mounted) return;
      switch (actionId) {
        case focusActionPause:
          await controller.pause();
        case focusActionResume:
          await controller.resume();
        case focusActionEnd:
          await controller.stop();
      }
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'notifications',
          context:
              ErrorDescription('while handling a focus notification button'),
        ),
      );
    }
  }

  void _navigate(NotificationActivation activation) {
    try {
      final link = NotificationLink.tryParse(activation.payload);
      ref.read(lastActivationProvider.notifier).record(activation, link);
      if (link != null) widget.router.go(link.location);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'notifications',
          context: ErrorDescription('while handling a reminder tap'),
        ),
      );
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
