/// The built-in templates (P5-T10, S-16, S-34).
///
/// Pure data. `TemplateRepository.ensureBuiltIns` writes each one as an
/// ordinary `templates` row whose id is derived from its [BuiltinTemplate.key]
/// (`builtinTemplateId`) and whose items have derived ids too, so every device
/// that seeds them writes the same rows and they merge into one set instead of
/// one set per device.
///
/// **The keys and the order of the items are frozen**: they are part of the
/// ids. To change a built-in's wording after release, add a new key.
///
/// The eight task templates are the old app's defaults
/// (`src/lib/templates/defaults.ts`); the project and note templates are new.
library;

import 'dart:convert';

import 'package:tf_domain/tf_domain.dart';

/// One task or milestone of a built-in.
final class BuiltinItem {
  const BuiltinItem(
    this.title, {
    this.kind = 'task',
    this.dayOffset = 0,
    this.priority,
    this.estimateMinutes,
  });

  /// `task` or `milestone`.
  final String kind;
  final String title;
  final int dayOffset;
  final Priority? priority;
  final int? estimateMinutes;
}

/// One built-in template.
final class BuiltinTemplate {
  const BuiltinTemplate({
    required this.key,
    required this.kind,
    required this.name,
    required this.description,
    required this.category,
    this.emoji,
    this.estimatedDays,
    this.body,
    this.items = const [],
  });

  /// The stable key the id is derived from.
  final String key;

  /// `task`, `project` or `note`.
  final String kind;
  final String name;
  final String description;
  final String category;
  final String? emoji;
  final int? estimatedDays;

  /// A note template's Delta document.
  final String? body;
  final List<BuiltinItem> items;
}

/// A Delta document from lines. A line is `(text, style)` where the style is
/// null (a paragraph), `h1`, `h2`, `bullet`, `todo` (unchecked) or `quote`.
String _delta(List<(String, String?)> lines) {
  final ops = <Map<String, Object?>>[];
  for (final (text, style) in lines) {
    if (text.isNotEmpty) ops.add({'insert': text});
    final attrs = switch (style) {
      'h1' => {'header': 1},
      'h2' => {'header': 2},
      'bullet' => {'list': 'bullet'},
      'todo' => {'list': 'unchecked'},
      'quote' => {'blockquote': true},
      _ => null,
    };
    ops.add({'insert': '\n', if (attrs != null) 'attributes': attrs});
  }
  return jsonEncode(ops);
}

/// Every built-in, in display order.
final List<BuiltinTemplate> builtinTemplates = [
  // ── task templates (S-16) ────────────────────────────────────────────────
  const BuiltinTemplate(
    key: 'weekly-review',
    kind: 'task',
    name: 'Weekly Review',
    description: 'End-of-week reflection and planning ritual',
    emoji: '📋',
    category: 'Work',
    items: [
      BuiltinItem(
        'Review completed tasks from this week',
        priority: Priority.high,
        estimateMinutes: 15,
      ),
      BuiltinItem(
        'Clear inbox and action emails',
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Update project statuses',
        priority: Priority.medium,
        estimateMinutes: 20,
      ),
      BuiltinItem(
        'Plan top 3 priorities for next week',
        priority: Priority.high,
        estimateMinutes: 15,
      ),
      BuiltinItem(
        'Review goals and OKRs progress',
        priority: Priority.medium,
        estimateMinutes: 10,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'sprint-planning',
    kind: 'task',
    name: 'Sprint Planning',
    description: 'Agile sprint kickoff checklist',
    emoji: '🚀',
    category: 'Work',
    items: [
      BuiltinItem(
        'Define sprint goal',
        priority: Priority.veryHigh,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Review and groom backlog',
        priority: Priority.high,
        estimateMinutes: 45,
      ),
      BuiltinItem(
        'Break down user stories into tasks',
        priority: Priority.high,
        estimateMinutes: 60,
      ),
      BuiltinItem(
        'Estimate story points',
        priority: Priority.medium,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Assign tasks to team members',
        priority: Priority.medium,
        estimateMinutes: 20,
      ),
      BuiltinItem(
        'Set up sprint board',
        priority: Priority.low,
        estimateMinutes: 15,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'trip-packing',
    kind: 'task',
    name: 'Trip Packing',
    description: 'Never forget anything before a trip',
    emoji: '✈️',
    category: 'Personal',
    items: [
      BuiltinItem(
        'Book accommodation',
        priority: Priority.veryHigh,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Check passport / visa validity',
        priority: Priority.veryHigh,
        estimateMinutes: 10,
      ),
      BuiltinItem(
        'Pack clothes and toiletries',
        dayOffset: 1,
        priority: Priority.high,
        estimateMinutes: 45,
      ),
      BuiltinItem(
        'Download offline maps',
        dayOffset: 1,
        priority: Priority.medium,
        estimateMinutes: 10,
      ),
      BuiltinItem(
        'Notify bank of travel',
        dayOffset: 1,
        priority: Priority.medium,
        estimateMinutes: 10,
      ),
      BuiltinItem(
        'Arrange pet / plant care',
        dayOffset: 2,
        priority: Priority.high,
        estimateMinutes: 15,
      ),
      BuiltinItem(
        'Print or save boarding pass',
        dayOffset: 1,
        priority: Priority.high,
        estimateMinutes: 5,
      ),
      BuiltinItem(
        'Charge all devices + pack power bank',
        dayOffset: 1,
        priority: Priority.medium,
        estimateMinutes: 10,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'morning-routine',
    kind: 'task',
    name: 'Morning Routine',
    description: 'Start your day with intention',
    emoji: '🌅',
    category: 'Health',
    items: [
      BuiltinItem(
        'Morning stretch / exercise',
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Journaling: 3 things grateful for',
        priority: Priority.medium,
        estimateMinutes: 10,
      ),
      BuiltinItem(
        'Plan top 3 tasks for today',
        priority: Priority.high,
        estimateMinutes: 10,
      ),
      BuiltinItem(
        'Read for 20 minutes',
        priority: Priority.medium,
        estimateMinutes: 20,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'project-kickoff',
    kind: 'task',
    name: 'Project Kickoff',
    description: 'Launch any new project the right way',
    emoji: '🎯',
    category: 'Work',
    items: [
      BuiltinItem(
        'Define project scope and objectives',
        priority: Priority.veryHigh,
        estimateMinutes: 60,
      ),
      BuiltinItem(
        'Identify stakeholders',
        priority: Priority.high,
        estimateMinutes: 20,
      ),
      BuiltinItem(
        'Set up project folder and docs',
        priority: Priority.medium,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Create initial task list / roadmap',
        dayOffset: 1,
        priority: Priority.high,
        estimateMinutes: 45,
      ),
      BuiltinItem(
        'Schedule kickoff meeting',
        dayOffset: 1,
        priority: Priority.high,
        estimateMinutes: 15,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'study-session',
    kind: 'task',
    name: 'Study Session',
    description: 'Structured deep learning block',
    emoji: '📚',
    category: 'Learning',
    items: [
      BuiltinItem(
        'Review previous notes',
        priority: Priority.high,
        estimateMinutes: 15,
      ),
      BuiltinItem(
        'Study new material (two focus blocks)',
        priority: Priority.high,
        estimateMinutes: 50,
      ),
      BuiltinItem(
        'Summarise key concepts in own words',
        priority: Priority.medium,
        estimateMinutes: 20,
      ),
      BuiltinItem(
        'Create practice questions or flashcards',
        priority: Priority.medium,
        estimateMinutes: 15,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'health-checkup',
    kind: 'task',
    name: 'Health Check-up',
    description: 'Annual preventive health tasks',
    emoji: '🏥',
    category: 'Health',
    items: [
      BuiltinItem(
        'Book annual physical with GP',
        priority: Priority.high,
        estimateMinutes: 10,
      ),
      BuiltinItem(
        'Blood work / lab tests',
        dayOffset: 2,
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Eye check-up',
        dayOffset: 3,
        priority: Priority.medium,
        estimateMinutes: 60,
      ),
      BuiltinItem(
        'Dental cleaning appointment',
        dayOffset: 5,
        priority: Priority.medium,
        estimateMinutes: 60,
      ),
      BuiltinItem(
        'Review medications and supplements',
        dayOffset: 7,
        priority: Priority.low,
        estimateMinutes: 15,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'content-creation',
    kind: 'task',
    name: 'Content Creation',
    description: 'End-to-end content production workflow',
    emoji: '🎬',
    category: 'Work',
    items: [
      BuiltinItem(
        'Brainstorm and outline ideas',
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Research and gather sources',
        priority: Priority.high,
        estimateMinutes: 45,
      ),
      BuiltinItem(
        'Write first draft',
        dayOffset: 1,
        priority: Priority.high,
        estimateMinutes: 90,
      ),
      BuiltinItem(
        'Edit and proofread',
        dayOffset: 2,
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Design visuals / thumbnails',
        dayOffset: 2,
        priority: Priority.medium,
        estimateMinutes: 45,
      ),
      BuiltinItem(
        'Publish and share on platforms',
        dayOffset: 3,
        priority: Priority.high,
        estimateMinutes: 20,
      ),
    ],
  ),

  // ── project templates (S-34): milestones plus tasks ─────────────────────
  const BuiltinTemplate(
    key: 'product-launch',
    kind: 'project',
    name: 'Product Launch',
    description: 'From scope to the first week after release',
    category: 'Work',
    estimatedDays: 42,
    items: [
      BuiltinItem('Scope agreed', kind: 'milestone', dayOffset: 7),
      BuiltinItem('Feature complete', kind: 'milestone', dayOffset: 28),
      BuiltinItem('Launch', kind: 'milestone', dayOffset: 35),
      BuiltinItem('First week review', kind: 'milestone', dayOffset: 42),
      BuiltinItem(
        'Write the scope and success measures',
        priority: Priority.veryHigh,
        estimateMinutes: 90,
      ),
      BuiltinItem(
        'Build the release checklist',
        dayOffset: 7,
        priority: Priority.high,
        estimateMinutes: 45,
      ),
      BuiltinItem(
        'Test the release candidate',
        dayOffset: 28,
        priority: Priority.high,
        estimateMinutes: 120,
      ),
      BuiltinItem(
        'Announce the launch',
        dayOffset: 35,
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Collect feedback and decide next steps',
        dayOffset: 42,
        priority: Priority.medium,
        estimateMinutes: 60,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'event-planning',
    kind: 'project',
    name: 'Event Planning',
    description: 'Plan a gathering from venue to follow-up',
    category: 'Personal',
    estimatedDays: 30,
    items: [
      BuiltinItem('Venue and date fixed', kind: 'milestone', dayOffset: 7),
      BuiltinItem('Invitations sent', kind: 'milestone', dayOffset: 14),
      BuiltinItem('Event day', kind: 'milestone', dayOffset: 30),
      BuiltinItem(
        'Choose a venue and date',
        priority: Priority.veryHigh,
        estimateMinutes: 60,
      ),
      BuiltinItem(
        'Draw up the guest list',
        dayOffset: 3,
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Send invitations',
        dayOffset: 14,
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Confirm food and supplies',
        dayOffset: 23,
        priority: Priority.medium,
        estimateMinutes: 45,
      ),
      BuiltinItem(
        'Send thank-you notes',
        dayOffset: 32,
        priority: Priority.low,
        estimateMinutes: 30,
      ),
    ],
  ),
  // Starter projects offered on the first Projects screen (P16-K4).
  const BuiltinTemplate(
    key: 'moving-home',
    kind: 'project',
    name: 'Moving Home',
    description: 'From the first boxes to the new address everywhere',
    category: 'Personal',
    estimatedDays: 28,
    items: [
      BuiltinItem('Moving date fixed', kind: 'milestone', dayOffset: 3),
      BuiltinItem('Packed', kind: 'milestone', dayOffset: 25),
      BuiltinItem('Moved in', kind: 'milestone', dayOffset: 28),
      BuiltinItem(
        'Book the movers or a van',
        priority: Priority.veryHigh,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Give notice and set the handover date',
        priority: Priority.high,
        estimateMinutes: 20,
      ),
      BuiltinItem(
        'Sort out what to give away',
        dayOffset: 7,
        priority: Priority.medium,
        estimateMinutes: 120,
      ),
      BuiltinItem(
        'Move the utilities and internet',
        dayOffset: 14,
        priority: Priority.high,
        estimateMinutes: 45,
      ),
      BuiltinItem(
        'Pack room by room',
        dayOffset: 18,
        priority: Priority.medium,
        estimateMinutes: 240,
      ),
      BuiltinItem(
        'Update your address with the bank and others',
        dayOffset: 28,
        priority: Priority.high,
        estimateMinutes: 45,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'course-or-exam',
    kind: 'project',
    name: 'Course or Exam',
    description: 'Steady study sessions up to the exam day',
    category: 'Learning',
    estimatedDays: 42,
    items: [
      BuiltinItem('Syllabus covered', kind: 'milestone', dayOffset: 28),
      BuiltinItem('Revision done', kind: 'milestone', dayOffset: 40),
      BuiltinItem('Exam day', kind: 'milestone', dayOffset: 42),
      BuiltinItem(
        'List the topics and the exam date',
        priority: Priority.veryHigh,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Plan weekly study sessions',
        dayOffset: 1,
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Make summary notes for each topic',
        dayOffset: 14,
        priority: Priority.medium,
        estimateMinutes: 90,
      ),
      BuiltinItem(
        'Do a past paper under exam conditions',
        dayOffset: 30,
        priority: Priority.high,
        estimateMinutes: 120,
      ),
      BuiltinItem(
        'Go over the weak topics again',
        dayOffset: 35,
        priority: Priority.high,
        estimateMinutes: 90,
      ),
    ],
  ),
  const BuiltinTemplate(
    key: 'job-search',
    kind: 'project',
    name: 'Job Search',
    description: 'CV, applications and interviews in one place',
    category: 'Work',
    estimatedDays: 30,
    items: [
      BuiltinItem('CV ready', kind: 'milestone', dayOffset: 5),
      BuiltinItem(
        'First ten applications sent',
        kind: 'milestone',
        dayOffset: 14,
      ),
      BuiltinItem(
        'Update your CV',
        priority: Priority.veryHigh,
        estimateMinutes: 90,
      ),
      BuiltinItem(
        'Write down the roles and places you want',
        priority: Priority.high,
        estimateMinutes: 30,
      ),
      BuiltinItem(
        'Ask two people for references',
        dayOffset: 3,
        priority: Priority.medium,
        estimateMinutes: 15,
      ),
      BuiltinItem(
        'Send applications',
        dayOffset: 7,
        priority: Priority.high,
        estimateMinutes: 60,
      ),
      BuiltinItem(
        'Prepare answers for common interview questions',
        dayOffset: 14,
        priority: Priority.medium,
        estimateMinutes: 60,
      ),
      BuiltinItem(
        'Follow up on the applications',
        dayOffset: 21,
        priority: Priority.medium,
        estimateMinutes: 30,
      ),
    ],
  ),

  // ── note templates ───────────────────────────────────────────────────────
  BuiltinTemplate(
    key: 'meeting-notes',
    kind: 'note',
    name: 'Meeting Notes',
    description: 'Agenda, decisions and follow-ups',
    category: 'Work',
    body: _delta([
      ('Meeting notes', 'h1'),
      ('Attendees', 'h2'),
      ('', null),
      ('Agenda', 'h2'),
      ('', 'bullet'),
      ('Decisions', 'h2'),
      ('', 'bullet'),
      ('Follow-ups', 'h2'),
      ('', 'todo'),
    ]),
  ),
  BuiltinTemplate(
    key: 'weekly-reflection',
    kind: 'note',
    name: 'Weekly Reflection',
    description: 'What went well, what did not, what next',
    category: 'Personal',
    body: _delta([
      ('Weekly reflection', 'h1'),
      ('What went well', 'h2'),
      ('', 'bullet'),
      ('What did not', 'h2'),
      ('', 'bullet'),
      ('Next week', 'h2'),
      ('', 'todo'),
    ]),
  ),
  BuiltinTemplate(
    key: 'project-brief',
    kind: 'note',
    name: 'Project Brief',
    description: 'Goal, scope and open questions on one page',
    category: 'Work',
    body: _delta([
      ('Project brief', 'h1'),
      ('Goal', 'h2'),
      ('', null),
      ('In scope', 'h2'),
      ('', 'bullet'),
      ('Out of scope', 'h2'),
      ('', 'bullet'),
      ('Open questions', 'h2'),
      ('', 'bullet'),
    ]),
  ),
];
