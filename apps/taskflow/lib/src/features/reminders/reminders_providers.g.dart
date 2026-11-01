// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminders_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Reminders of one task, live.

@ProviderFor(remindersOfTask)
final remindersOfTaskProvider = RemindersOfTaskFamily._();

/// Reminders of one task, live.

final class RemindersOfTaskProvider extends $FunctionalProvider<
        AsyncValue<List<ReminderSpec>>,
        List<ReminderSpec>,
        Stream<List<ReminderSpec>>>
    with
        $FutureModifier<List<ReminderSpec>>,
        $StreamProvider<List<ReminderSpec>> {
  /// Reminders of one task, live.
  RemindersOfTaskProvider._(
      {required RemindersOfTaskFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'remindersOfTaskProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$remindersOfTaskHash();

  @override
  String toString() {
    return r'remindersOfTaskProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<ReminderSpec>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<ReminderSpec>> create(Ref ref) {
    final argument = this.argument as String;
    return remindersOfTask(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RemindersOfTaskProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$remindersOfTaskHash() => r'bc09cc7e7d01c1280768ae00a9ff4c93c0c26ab6';

/// Reminders of one task, live.

final class RemindersOfTaskFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<ReminderSpec>>, String> {
  RemindersOfTaskFamily._()
      : super(
          retry: null,
          name: r'remindersOfTaskProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// Reminders of one task, live.

  RemindersOfTaskProvider call(
    String taskId,
  ) =>
      RemindersOfTaskProvider._(argument: taskId, from: this);

  @override
  String toString() => r'remindersOfTaskProvider';
}

/// The planner's inputs, read once. It is a snapshot, not a stream: the
/// reconciler (P1-T20) calls `ref.invalidate` after the writes it cares about
/// and on resume. Auto-disposed, so nothing holds the rows between runs.

@ProviderFor(reminderPlanInput)
final reminderPlanInputProvider = ReminderPlanInputProvider._();

/// The planner's inputs, read once. It is a snapshot, not a stream: the
/// reconciler (P1-T20) calls `ref.invalidate` after the writes it cares about
/// and on resume. Auto-disposed, so nothing holds the rows between runs.

final class ReminderPlanInputProvider extends $FunctionalProvider<
        AsyncValue<ReminderPlanInput>,
        ReminderPlanInput,
        FutureOr<ReminderPlanInput>>
    with
        $FutureModifier<ReminderPlanInput>,
        $FutureProvider<ReminderPlanInput> {
  /// The planner's inputs, read once. It is a snapshot, not a stream: the
  /// reconciler (P1-T20) calls `ref.invalidate` after the writes it cares about
  /// and on resume. Auto-disposed, so nothing holds the rows between runs.
  ReminderPlanInputProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'reminderPlanInputProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$reminderPlanInputHash();

  @$internal
  @override
  $FutureProviderElement<ReminderPlanInput> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<ReminderPlanInput> create(Ref ref) {
    return reminderPlanInput(ref);
  }
}

String _$reminderPlanInputHash() => r'a821db7796326faf116e23bb5f4be7af11548bc3';

/// What the planner would register right now (14 days, 100 notifications).
/// Reads the injected clock, never the wall clock.

@ProviderFor(plannedNotifications)
final plannedNotificationsProvider = PlannedNotificationsProvider._();

/// What the planner would register right now (14 days, 100 notifications).
/// Reads the injected clock, never the wall clock.

final class PlannedNotificationsProvider extends $FunctionalProvider<
        AsyncValue<List<PlannedNotification>>,
        List<PlannedNotification>,
        FutureOr<List<PlannedNotification>>>
    with
        $FutureModifier<List<PlannedNotification>>,
        $FutureProvider<List<PlannedNotification>> {
  /// What the planner would register right now (14 days, 100 notifications).
  /// Reads the injected clock, never the wall clock.
  PlannedNotificationsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'plannedNotificationsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$plannedNotificationsHash();

  @$internal
  @override
  $FutureProviderElement<List<PlannedNotification>> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<PlannedNotification>> create(Ref ref) {
    return plannedNotifications(ref);
  }
}

String _$plannedNotificationsHash() =>
    r'ad65263ff5e0dae881504e1fbb54199ef9223ab7';

/// Every OS registration, live (the S-24 list and the reconciler's diff).

@ProviderFor(reminderRegistrations)
final reminderRegistrationsProvider = ReminderRegistrationsProvider._();

/// Every OS registration, live (the S-24 list and the reconciler's diff).

final class ReminderRegistrationsProvider extends $FunctionalProvider<
        AsyncValue<List<ReminderRegistration>>,
        List<ReminderRegistration>,
        Stream<List<ReminderRegistration>>>
    with
        $FutureModifier<List<ReminderRegistration>>,
        $StreamProvider<List<ReminderRegistration>> {
  /// Every OS registration, live (the S-24 list and the reconciler's diff).
  ReminderRegistrationsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'reminderRegistrationsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$reminderRegistrationsHash();

  @$internal
  @override
  $StreamProviderElement<List<ReminderRegistration>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<ReminderRegistration>> create(Ref ref) {
    return reminderRegistrations(ref);
  }
}

String _$reminderRegistrationsHash() =>
    r'ebf4d18c325df18a08902bfc7ca682001ec0be18';
