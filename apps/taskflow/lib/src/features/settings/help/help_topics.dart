/// The help topics (S-93): what exists, how it is grouped and found.
///
/// The prose lives in the ARB (so it can be translated with everything else);
/// this file only says which topics there are, where each one links, and how
/// a search ranks them. Pure Dart over [AppLocalizations]: no widgets.
library;

import 'package:tf_ui/tf_ui.dart' show TfDestination;

import '../../../l10n/l10n.dart';
import '../../../router/app_router.dart';

enum HelpGroup { start, tasks, life, notes, money, data }

/// Where a topic's "open" button goes: a route and the name of that screen.
final class HelpTarget {
  const HelpTarget(this.path, this.screenName);

  final String path;
  final String Function(AppLocalizations l10n) screenName;
}

final class HelpTopic {
  const HelpTopic({
    required this.id,
    required this.group,
    required this.title,
    required this.body,
    this.target,
    this.opensShortcuts = false,
  });

  /// Stable; the `?topic=` of a link to it.
  final String id;
  final HelpGroup group;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) body;
  final HelpTarget? target;

  /// The topic's action opens the shortcut reference instead of a route.
  final bool opensShortcuts;
}

String helpGroupTitle(AppLocalizations l10n, HelpGroup g) => switch (g) {
      HelpGroup.start => l10n.helpGroupStart,
      HelpGroup.tasks => l10n.helpGroupTasks,
      HelpGroup.life => l10n.helpGroupLife,
      HelpGroup.notes => l10n.helpGroupNotes,
      HelpGroup.money => l10n.helpGroupMoney,
      HelpGroup.data => l10n.helpGroupData,
    };

/// Every topic, in reading order.
final List<HelpTopic> helpTopics = [
  HelpTopic(
    id: 'local',
    group: HelpGroup.start,
    title: (l10n) => l10n.helpTopicLocalTitle,
    body: (l10n) => l10n.helpTopicLocalBody,
  ),
  HelpTopic(
    id: 'today',
    group: HelpGroup.start,
    title: (l10n) => l10n.helpTopicTodayTitle,
    body: (l10n) => l10n.helpTopicTodayBody,
    target: HelpTarget('/today', (l10n) => l10n.destToday),
  ),
  HelpTopic(
    id: 'capture',
    group: HelpGroup.start,
    title: (l10n) => l10n.helpTopicCaptureTitle,
    body: (l10n) => l10n.helpTopicCaptureBody,
    target: HelpTarget('/inbox', (l10n) => l10n.destInbox),
  ),
  HelpTopic(
    id: 'search',
    group: HelpGroup.start,
    title: (l10n) => l10n.helpTopicSearchTitle,
    body: (l10n) => l10n.helpTopicSearchBody,
  ),
  HelpTopic(
    id: 'shortcuts',
    group: HelpGroup.start,
    title: (l10n) => l10n.helpShortcutsTitle,
    body: (l10n) => l10n.helpShortcutsBody,
    opensShortcuts: true,
  ),
  HelpTopic(
    id: 'tasks',
    group: HelpGroup.tasks,
    title: (l10n) => l10n.helpTopicTasksTitle,
    body: (l10n) => l10n.helpTopicTasksBody,
    target: HelpTarget('/tasks', (l10n) => l10n.destTasks),
  ),
  HelpTopic(
    id: 'projects',
    group: HelpGroup.tasks,
    title: (l10n) => l10n.helpTopicProjectsTitle,
    body: (l10n) => l10n.helpTopicProjectsBody,
    target: HelpTarget('/projects', (l10n) => l10n.destProjects),
  ),
  HelpTopic(
    id: 'repeat',
    group: HelpGroup.tasks,
    title: (l10n) => l10n.helpTopicRepeatTitle,
    body: (l10n) => l10n.helpTopicRepeatBody,
    target: HelpTarget('/recurrence', (l10n) => l10n.recurrenceTitle),
  ),
  HelpTopic(
    id: 'calendar',
    group: HelpGroup.tasks,
    title: (l10n) => l10n.helpTopicCalendarTitle,
    body: (l10n) => l10n.helpTopicCalendarBody,
    target: HelpTarget('/calendar', (l10n) => l10n.destCalendar),
  ),
  HelpTopic(
    id: 'focus',
    group: HelpGroup.tasks,
    title: (l10n) => l10n.helpTopicFocusTitle,
    body: (l10n) => l10n.helpTopicFocusBody,
    target: HelpTarget('/focus', (l10n) => l10n.destFocus),
  ),
  HelpTopic(
    id: 'habits',
    group: HelpGroup.life,
    title: (l10n) => l10n.helpTopicHabitsTitle,
    body: (l10n) => l10n.helpTopicHabitsBody,
    target: HelpTarget('/habits', (l10n) => l10n.destHabits),
  ),
  HelpTopic(
    id: 'wellness',
    group: HelpGroup.life,
    title: (l10n) => l10n.helpTopicWellnessTitle,
    body: (l10n) => l10n.helpTopicWellnessBody,
    target: HelpTarget('/wellness', (l10n) => l10n.wellTitle),
  ),
  HelpTopic(
    id: 'goals',
    group: HelpGroup.life,
    title: (l10n) => l10n.helpTopicGoalsTitle,
    body: (l10n) => l10n.helpTopicGoalsBody,
    target: HelpTarget('/goals', (l10n) => l10n.goalsTitle),
  ),
  HelpTopic(
    id: 'notes',
    group: HelpGroup.notes,
    title: (l10n) => l10n.helpTopicNotesTitle,
    body: (l10n) => l10n.helpTopicNotesBody,
    target: HelpTarget('/notes', (l10n) => l10n.destNotes),
  ),
  HelpTopic(
    id: 'finance',
    group: HelpGroup.money,
    title: (l10n) => l10n.helpTopicFinanceTitle,
    body: (l10n) => l10n.helpTopicFinanceBody,
    target: HelpTarget('/finance', (l10n) => l10n.destFinance),
  ),
  HelpTopic(
    id: 'backup',
    group: HelpGroup.data,
    title: (l10n) => l10n.helpTopicBackupTitle,
    body: (l10n) => l10n.helpTopicBackupBody,
    target: HelpTarget(
        '${destinationPath(TfDestination.settings)}/$dataBackupPath',
        (l10n) => l10n.settingsDataRowTitle),
  ),
  HelpTopic(
    id: 'sync',
    group: HelpGroup.data,
    title: (l10n) => l10n.helpTopicSyncTitle,
    body: (l10n) => l10n.helpTopicSyncBody,
    target: HelpTarget('${destinationPath(TfDestination.settings)}/$syncPath',
        (l10n) => l10n.syncRowTitle),
  ),
  HelpTopic(
    id: 'appearance',
    group: HelpGroup.data,
    title: (l10n) => l10n.helpTopicAppearanceTitle,
    body: (l10n) => l10n.helpTopicAppearanceBody,
    target: HelpTarget(
        '${destinationPath(TfDestination.settings)}/$appearancePath',
        (l10n) => l10n.appearTitle),
  ),
  HelpTopic(
    id: 'health',
    group: HelpGroup.data,
    title: (l10n) => l10n.dbhHelpTitle,
    body: (l10n) => l10n.dbhHelpBody,
    target: HelpTarget(
      '${destinationPath(TfDestination.settings)}/$databaseHealthPath',
      (l10n) => l10n.dbhTitle,
    ),
  ),
];

HelpTopic? helpTopicById(String? id) {
  for (final t in helpTopics) {
    if (t.id == id) return t;
  }
  return null;
}

/// The topics that answer [query], best first.
///
/// Every word of the query must appear somewhere in the topic (title or body,
/// any case). A topic scores 30 for each word in its title (10 more when the
/// title starts with it) and 5 for each in its body, plus 50 when the whole
/// query is a phrase in the title, so a title hit always outranks a body hit.
/// Ties keep reading order. An empty query is every topic, in reading order.
List<HelpTopic> rankHelpTopics(
  AppLocalizations l10n,
  String query, {
  List<HelpTopic>? topics,
}) {
  final all = topics ?? helpTopics;
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return List.of(all);
  final words = q.split(RegExp(r'\s+'));
  final scored = <(HelpTopic, int, int)>[];
  for (var i = 0; i < all.length; i++) {
    final t = all[i];
    final title = t.title(l10n).toLowerCase();
    final body = t.body(l10n).toLowerCase();
    var score = 0;
    var all_ = true;
    if (title.contains(q)) score += 50;
    for (final w in words) {
      final inTitle = title.contains(w);
      final inBody = body.contains(w);
      if (!inTitle && !inBody) {
        all_ = false;
        break;
      }
      if (inTitle) {
        score += 30;
        if (title.startsWith(w)) score += 10;
      }
      if (inBody) score += 5;
    }
    if (all_) scored.add((t, score, i));
  }
  scored.sort((a, b) {
    final byScore = b.$2.compareTo(a.$2);
    return byScore != 0 ? byScore : a.$3.compareTo(b.$3);
  });
  return [for (final s in scored) s.$1];
}
