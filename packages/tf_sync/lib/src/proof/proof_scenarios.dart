/// The scripted conflict scenarios of the real-device proof (P2-T18, exit
/// criterion E6), as data.
///
/// One list drives three things, so they cannot drift apart:
///  * the runbook (`docs/runbooks/p2-sync-proof.md` embeds [renderProofMarkdown]);
///  * `bin/conflict_script.dart`, which prints the steps and expected values;
///  * `test/proof/proof_scenarios_test.dart`, which runs the machine-readable
///    [ProofAction]s on three simulated devices and checks every
///    [ProofExpect].
///
/// The machine side uses the simulator's toy column names (`title`, `notes`,
/// `due`); the human text says what to tap in the app.
library;

/// A data change the headless test makes for a step.
final class ProofAction {
  const ProofAction.create(this.entity, this.values) : kind = 'create';
  const ProofAction.edit(this.entity, this.values) : kind = 'edit';
  const ProofAction.delete(this.entity)
      : kind = 'delete',
        values = const {};

  /// `create`, `edit` or `delete`.
  final String kind;

  /// `task:<key>` or `tag:<key>`.
  final String entity;
  final Map<String, Object?> values;
}

/// One thing the person does on one device.
final class ProofStep {
  const ProofStep(this.device, this.text, {this.action});

  /// `A`, `B`, `C`, or `All`.
  final String device;

  /// What to do, in the app's words.
  final String text;

  /// The same change as the headless test makes it, if the step changes data.
  final ProofAction? action;
}

/// What must be true on every device after the final sync.
final class ProofExpect {
  const ProofExpect(
    this.text, {
    this.entity,
    this.field,
    this.value,
    this.deleted,
    this.liveCount,
  });

  /// The expectation in the app's words.
  final String text;

  /// Machine check: [field] of [entity] equals [value]; or [entity] is
  /// [deleted]; or, with [liveCount], exactly that many live tags have the
  /// `name` [value].
  final String? entity;
  final String? field;
  final Object? value;
  final bool? deleted;
  final int? liveCount;
}

final class ProofScenario {
  const ProofScenario({
    required this.id,
    required this.title,
    required this.why,
    required this.setup,
    required this.offline,
    required this.expected,
  });

  final String id;
  final String title;

  /// One sentence on what this protects.
  final String why;

  /// Done while all devices are online and synced.
  final List<ProofStep> setup;

  /// Done while A and B are offline, in this order, with at least 10 seconds
  /// between steps so the order is unambiguous.
  final List<ProofStep> offline;
  final List<ProofExpect> expected;
}

const Map<String, Object?> _task = {
  'notes': '',
  'due': 1,
  'status': 'open',
  'project_id': null,
};

const List<ProofScenario> proofScenarios = [
  ProofScenario(
    id: 'title-vs-due',
    title: 'Different fields of one task',
    why: 'Two devices edit different fields of the same task; neither edit '
        'may be lost.',
    setup: [
      ProofStep(
        'A',
        'Create a task titled "Pay rent" with a due date of the 1st. Press '
            'Sync now.',
        action:
            ProofAction.create('task:rent', {..._task, 'title': 'Pay rent'}),
      ),
      ProofStep('B', 'Press Sync now. "Pay rent" appears.'),
      ProofStep('C', 'Press Sync now. "Pay rent" appears.'),
    ],
    offline: [
      ProofStep(
        'A',
        'Change the title to "Pay rent (October)".',
        action: ProofAction.edit('task:rent', {'title': 'Pay rent (October)'}),
      ),
      ProofStep(
        'B',
        'Change the due date to the 5th.',
        action: ProofAction.edit('task:rent', {'due': 5}),
      ),
    ],
    expected: [
      ProofExpect(
        'Title is "Pay rent (October)".',
        entity: 'task:rent',
        field: 'title',
        value: 'Pay rent (October)',
      ),
      ProofExpect(
        'Due date is the 5th.',
        entity: 'task:rent',
        field: 'due',
        value: 5,
      ),
    ],
  ),
  ProofScenario(
    id: 'notes-vs-notes',
    title: 'Notes edited on two devices',
    why: 'Long text is the one place two edits cannot be merged; the later '
        'edit shows and the other stays recoverable.',
    setup: [
      ProofStep(
        'A',
        'Create a task titled "Trip plan" with the note "Book flights". '
            'Press Sync now.',
        action: ProofAction.create(
          'task:trip',
          {
            'title': 'Trip plan',
            'notes': 'Book flights',
            'due': 1,
            'status': 'open',
            'project_id': null,
          },
        ),
      ),
      ProofStep('B', 'Press Sync now. "Trip plan" appears.'),
      ProofStep('C', 'Press Sync now. "Trip plan" appears.'),
    ],
    offline: [
      ProofStep(
        'A',
        'Change the note to "Book flights and hotel".',
        action: ProofAction.edit(
          'task:trip',
          {'notes': 'Book flights and hotel'},
        ),
      ),
      ProofStep(
        'B',
        'Wait 10 seconds, then change the note to "Book flights and train".',
        action: ProofAction.edit(
          'task:trip',
          {'notes': 'Book flights and train'},
        ),
      ),
    ],
    expected: [
      ProofExpect(
        'The note is "Book flights and train" (B saved last).',
        entity: 'task:trip',
        field: 'notes',
        value: 'Book flights and train',
      ),
      ProofExpect(
        'Settings > Sync > Needs a look lists "Book flights and hotel" as a '
        'replaced version, on A and on B.',
      ),
    ],
  ),
  ProofScenario(
    id: 'edit-vs-delete',
    title: 'Edit against delete',
    why: 'A delete wins over a concurrent edit; the task does not come back.',
    setup: [
      ProofStep(
        'A',
        'Create a task titled "Old report". Press Sync now.',
        action: ProofAction.create(
            'task:report', {..._task, 'title': 'Old report'}),
      ),
      ProofStep('B', 'Press Sync now. "Old report" appears.'),
      ProofStep('C', 'Press Sync now. "Old report" appears.'),
    ],
    offline: [
      ProofStep(
        'A',
        'Delete the task "Old report".',
        action: ProofAction.delete('task:report'),
      ),
      ProofStep(
        'B',
        'Wait 10 seconds, then rename it to "Old report v2".',
        action: ProofAction.edit('task:report', {'title': 'Old report v2'}),
      ),
    ],
    expected: [
      ProofExpect(
        'The task is deleted on all three devices; it is in no list.',
        entity: 'task:report',
        deleted: true,
      ),
    ],
  ),
  ProofScenario(
    id: 'same-tag',
    title: 'The same tag created twice',
    why: 'Two devices create a tag with the same name while apart; the group '
        'must end with one tag, not two.',
    setup: [
      ProofStep('All', 'Check that no tag named "urgent" exists.'),
    ],
    offline: [
      ProofStep(
        'A',
        'Create a tag named "urgent".',
        action: ProofAction.create('tag:urgent-a', {'name': 'urgent'}),
      ),
      ProofStep(
        'B',
        'Create a tag named "urgent".',
        action: ProofAction.create('tag:urgent-b', {'name': 'urgent'}),
      ),
    ],
    expected: [
      ProofExpect(
        'Exactly one tag named "urgent" is listed on each device.',
        field: 'name',
        value: 'urgent',
        liveCount: 1,
      ),
    ],
  ),
];

/// The steps shared by every scenario, in order.
const List<String> proofCommonSteps = [
  'On A and B only: turn on airplane mode (or turn Wi-Fi off). Keep C online.',
  'Do the "While A and B are offline" steps, in order, at least 10 seconds '
      'apart.',
  'Turn A and B back online.',
  'On every device open Settings > Sync, press Sync now and wait for "Up to '
      'date". Do it a second time on every device.',
  'Check the expected result on every device.',
];

/// The markdown block the runbook embeds. Generated; do not edit by hand.
String renderProofMarkdown() {
  final b = StringBuffer();
  for (var i = 0; i < proofScenarios.length; i++) {
    final s = proofScenarios[i];
    b
      ..writeln('#### Scenario ${i + 1}: ${s.title} (`${s.id}`)')
      ..writeln()
      ..writeln(s.why)
      ..writeln()
      ..writeln('Set-up, all devices online:')
      ..writeln();
    for (final step in s.setup) {
      b.writeln('- ${step.device}: ${step.text}');
    }
    b
      ..writeln()
      ..writeln('While A and B are offline:')
      ..writeln();
    for (final step in s.offline) {
      b.writeln('- ${step.device}: ${step.text}');
    }
    b
      ..writeln()
      ..writeln('Expected on A, B and C:')
      ..writeln();
    for (final e in s.expected) {
      b.writeln('- ${e.text}');
    }
    b.writeln();
  }
  return b.toString();
}

/// The common steps as a numbered markdown list.
String renderCommonStepsMarkdown() => [
      for (var i = 0; i < proofCommonSteps.length; i++)
        '${i + 1}. ${proofCommonSteps[i]}',
    ].join('\n');
