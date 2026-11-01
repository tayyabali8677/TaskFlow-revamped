// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurrence_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every live recurrence rule (the S-18 list).

@ProviderFor(recurrenceRules)
final recurrenceRulesProvider = RecurrenceRulesProvider._();

/// Every live recurrence rule (the S-18 list).

final class RecurrenceRulesProvider extends $FunctionalProvider<
        AsyncValue<List<RecurrenceRuleEntry>>,
        List<RecurrenceRuleEntry>,
        Stream<List<RecurrenceRuleEntry>>>
    with
        $FutureModifier<List<RecurrenceRuleEntry>>,
        $StreamProvider<List<RecurrenceRuleEntry>> {
  /// Every live recurrence rule (the S-18 list).
  RecurrenceRulesProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'recurrenceRulesProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$recurrenceRulesHash();

  @$internal
  @override
  $StreamProviderElement<List<RecurrenceRuleEntry>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<RecurrenceRuleEntry>> create(Ref ref) {
    return recurrenceRules(ref);
  }
}

String _$recurrenceRulesHash() => r'862472626602009e0a13c6f1acfbf6e91186e6ca';

/// The rule bound to one task, or null.

@ProviderFor(recurrenceRuleForTask)
final recurrenceRuleForTaskProvider = RecurrenceRuleForTaskFamily._();

/// The rule bound to one task, or null.

final class RecurrenceRuleForTaskProvider extends $FunctionalProvider<
        AsyncValue<RecurrenceRuleEntry?>,
        RecurrenceRuleEntry?,
        Stream<RecurrenceRuleEntry?>>
    with
        $FutureModifier<RecurrenceRuleEntry?>,
        $StreamProvider<RecurrenceRuleEntry?> {
  /// The rule bound to one task, or null.
  RecurrenceRuleForTaskProvider._(
      {required RecurrenceRuleForTaskFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'recurrenceRuleForTaskProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$recurrenceRuleForTaskHash();

  @override
  String toString() {
    return r'recurrenceRuleForTaskProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<RecurrenceRuleEntry?> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<RecurrenceRuleEntry?> create(Ref ref) {
    final argument = this.argument as String;
    return recurrenceRuleForTask(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RecurrenceRuleForTaskProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recurrenceRuleForTaskHash() =>
    r'de61b54edf694ba88f926e6d800b43c3d26065e5';

/// The rule bound to one task, or null.

final class RecurrenceRuleForTaskFamily extends $Family
    with $FunctionalFamilyOverride<Stream<RecurrenceRuleEntry?>, String> {
  RecurrenceRuleForTaskFamily._()
      : super(
          retry: null,
          name: r'recurrenceRuleForTaskProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// The rule bound to one task, or null.

  RecurrenceRuleForTaskProvider call(
    String taskId,
  ) =>
      RecurrenceRuleForTaskProvider._(argument: taskId, from: this);

  @override
  String toString() => r'recurrenceRuleForTaskProvider';
}

/// Overrides (skip, reschedule, note) of one rule.

@ProviderFor(overridesForRule)
final overridesForRuleProvider = OverridesForRuleFamily._();

/// Overrides (skip, reschedule, note) of one rule.

final class OverridesForRuleProvider extends $FunctionalProvider<
        AsyncValue<List<OccurrenceOverride>>,
        List<OccurrenceOverride>,
        Stream<List<OccurrenceOverride>>>
    with
        $FutureModifier<List<OccurrenceOverride>>,
        $StreamProvider<List<OccurrenceOverride>> {
  /// Overrides (skip, reschedule, note) of one rule.
  OverridesForRuleProvider._(
      {required OverridesForRuleFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'overridesForRuleProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$overridesForRuleHash();

  @override
  String toString() {
    return r'overridesForRuleProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<OccurrenceOverride>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<OccurrenceOverride>> create(Ref ref) {
    final argument = this.argument as String;
    return overridesForRule(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is OverridesForRuleProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$overridesForRuleHash() => r'94d816df80121d14054cea6d2291611b9d6570aa';

/// Overrides (skip, reschedule, note) of one rule.

final class OverridesForRuleFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<OccurrenceOverride>>, String> {
  OverridesForRuleFamily._()
      : super(
          retry: null,
          name: r'overridesForRuleProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// Overrides (skip, reschedule, note) of one rule.

  OverridesForRuleProvider call(
    String ruleId,
  ) =>
      OverridesForRuleProvider._(argument: ruleId, from: this);

  @override
  String toString() => r'overridesForRuleProvider';
}
