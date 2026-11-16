/// The commands the palette can run (S-83): actions and "go to" shortcuts.
///
/// A command is data plus a [PaletteCommand.run] closure. Titles are already
/// localised when a list is built, so the palette never needs a second lookup.
/// Commands run after the palette has closed, from the context that opened it.
///
/// Extension point: a later phase adds its commands (Start focus, Add
/// transaction, ...) by appending a builder to [defaultPaletteCommandBuilders].
/// Those two are deliberately not registered yet: a command that cannot do its
/// job is worse than a missing one.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/shortcuts/capture_entry.dart';
import '../../core/theme/theme_mode_controller.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../../router/app_routes.dart';
import '../tasks/views/saved_views_sheet.dart';
import '../tour/tour_controller.dart';

/// What a command gets when it runs: a live context (the one that opened the
/// palette, or the root navigator's) and the provider container.
final class PaletteRun {
  const PaletteRun(this.context, this.container);

  final BuildContext context;
  final ProviderContainer container;
}

final class PaletteCommand {
  const PaletteCommand({
    required this.id,
    required this.title,
    required this.run,
    required this.icon,
    this.subtitle,
    this.keywords = const [],
  });

  /// Stable id, also the id of the [SearchResult] the palette shows for it.
  final String id;
  final String title;
  final String? subtitle;

  /// Extra words that find the command (lower case or not: matching folds).
  final List<String> keywords;
  final IconData icon;
  final Future<void> Function(PaletteRun run) run;
}

/// A function that makes a list of commands once localisations exist.
typedef PaletteCommandBuilder = List<PaletteCommand> Function(
  AppLocalizations l10n,
);

/// Command ids that the tests and the suggestion list refer to.
abstract final class PaletteCommandIds {
  static const createTask = 'create-task';
  static const goToday = 'go-today';
  static const goInbox = 'go-inbox';
  static const goTasks = 'go-tasks';
  static const goCalendar = 'go-calendar';
  static const goProjects = 'go-projects';
  static const goSettings = 'go-settings';
  static const toggleTheme = 'toggle-theme';
  static const exportData = 'export-data';
  static const goNotes = 'go-notes';
  static const goReading = 'go-reading';
  static const goTemplates = 'go-templates';
  static const goEisenhower = 'go-eisenhower';
  static const goSprints = 'go-sprints';
  static const goStudent = 'go-student';
  static const goFocusSound = 'go-focus-sound';
  static const goRoadmap = 'go-roadmap';
  static const goDependencies = 'go-dependencies';
  static const goWhiteboard = 'go-whiteboard';
  static const goKnowledgeGraph = 'go-knowledge-graph';
  static const goAnalytics = 'go-analytics';
  static const goActivity = 'go-activity';
  static const goAutomations = 'go-automations';
  static const goLogbook = 'go-logbook';
  static const goSchedule = 'go-schedule';
  static const goDailyNote = 'go-daily-note';
  static const openSavedViews = 'open-saved-views';

  static const goHeatmap = 'go-heatmap';
  static const goStatements = 'go-statements';
  static const goFinanceAnalytics = 'go-finance-analytics';

  static const startTour = 'start-tour';
  static const checkUpdates = 'check-updates';
  static const goVoiceSettings = 'go-voice-settings';
}

PaletteCommand _go(
  String id,
  String title,
  TfDestination destination,
  AppLocalizations l10n,
) =>
    PaletteCommand(
      id: id,
      title: title,
      subtitle: l10n.paletteCmdNavigation,
      icon: TfIcons.destination[destination]!,
      keywords: [destination.name],
      run: (run) async => run.context.go(destinationPath(destination)),
    );

/// The commands of phase 1.
List<PaletteCommand> phase1PaletteCommands(AppLocalizations l10n) => [
      PaletteCommand(
        id: PaletteCommandIds.createTask,
        title: l10n.paletteCmdCreateTask,
        subtitle: l10n.paletteCmdCreateTaskHint,
        icon: TfIcons.add,
        keywords: const ['new', 'add', 'task'],
        run: (run) => openQuickCapture(run.context, run.container),
      ),
      _go(PaletteCommandIds.goToday, l10n.paletteCmdGoToday,
          TfDestination.today, l10n),
      _go(PaletteCommandIds.goInbox, l10n.paletteCmdGoInbox,
          TfDestination.inbox, l10n),
      _go(PaletteCommandIds.goTasks, l10n.paletteCmdGoTasks,
          TfDestination.tasks, l10n),
      _go(PaletteCommandIds.goCalendar, l10n.paletteCmdGoCalendar,
          TfDestination.calendar, l10n),
      _go(PaletteCommandIds.goProjects, l10n.paletteCmdGoProjects,
          TfDestination.projects, l10n),
      _go(PaletteCommandIds.goSettings, l10n.paletteCmdGoSettings,
          TfDestination.settings, l10n),
      PaletteCommand(
        id: PaletteCommandIds.toggleTheme,
        title: l10n.paletteCmdToggleTheme,
        subtitle: l10n.paletteCmdToggleThemeHint,
        icon: Icons.contrast,
        keywords: const ['dark', 'light', 'appearance', 'mode'],
        run: (run) async => run.container
            .read(themeModeProvider.notifier)
            .toggleFrom(Theme.of(run.context).brightness),
      ),
      PaletteCommand(
        id: PaletteCommandIds.exportData,
        title: l10n.paletteCmdExport,
        subtitle: l10n.paletteCmdExportHint,
        icon: TfIcons.destination[TfDestination.settings]!,
        keywords: const ['backup', 'download', 'save'],
        run: (run) async => run.context.go(
          '${destinationPath(TfDestination.settings)}/$dataBackupPath',
        ),
      ),
    ];

/// The commands of phase 5: notes, the reading list and templates.
List<PaletteCommand> phase5PaletteCommands(AppLocalizations l10n) => [
      _go(PaletteCommandIds.goNotes, l10n.paletteCmdGoNotes,
          TfDestination.notes, l10n),
      PaletteCommand(
        id: PaletteCommandIds.goReading,
        title: l10n.paletteCmdGoReading,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.notes]!,
        keywords: const ['read', 'articles', 'books', 'links'],
        run: (run) async => run.context.go(readingPath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goTemplates,
        title: l10n.paletteCmdGoTemplates,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.tasks]!,
        keywords: const ['template', 'checklist', 'project'],
        run: (run) async => run.context.go(templatesPath),
      ),
    ];

/// The commands of phase 7: the Eisenhower matrix (a lens on Tasks) and
/// Sprints and Student mode (sections of Projects, hidden with it).
List<PaletteCommand> phase7PaletteCommands(AppLocalizations l10n) => [
      PaletteCommand(
        id: PaletteCommandIds.goEisenhower,
        title: l10n.eisenPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.tasks]!,
        keywords: const [
          'urgent',
          'important',
          'matrix',
          'quadrant',
          'priority'
        ],
        run: (run) async => run.context.go(eisenhowerPath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goSprints,
        title: l10n.sprintPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.projects]!,
        keywords: const ['sprint', 'burndown', 'velocity', 'backlog', 'agile'],
        run: (run) async => run.context.go(sprintsPath),
      ),
      _go(PaletteCommandIds.goAnalytics, l10n.anlPaletteCommand,
          TfDestination.analytics, l10n),
      _go(PaletteCommandIds.goAutomations, l10n.autoPaletteCommand,
          TfDestination.automations, l10n),
      PaletteCommand(
        id: PaletteCommandIds.goActivity,
        title: l10n.actlogPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.analytics]!,
        keywords: const ['history', 'log', 'changes', 'recent'],
        run: (run) async => run.context.go(activityPath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goStudent,
        title: l10n.studentPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.projects]!,
        keywords: const [
          'student',
          'study',
          'gpa',
          'grades',
          'exam',
          'assignment',
          'course',
        ],
        run: (run) async => run.context.go(studentPath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goFocusSound,
        title: l10n.fsoundPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.focus]!,
        keywords: const [
          'sound',
          'audio',
          'rain',
          'noise',
          'binaural',
          'music'
        ],
        run: (run) async => run.context.go(focusSoundPath),
      ),
    ];

/// The canvas screens of phase 7: roadmap, dependency graph, whiteboard and
/// knowledge graph.
List<PaletteCommand> canvasPaletteCommands(AppLocalizations l10n) => [
      PaletteCommand(
        id: PaletteCommandIds.goRoadmap,
        title: l10n.paletteCmdGoRoadmap,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.projects]!,
        keywords: const ['gantt', 'timeline', 'schedule'],
        run: (run) async => run.context.go(roadmapPath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goDependencies,
        title: l10n.paletteCmdGoDependencies,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.projects]!,
        keywords: const ['blocked', 'critical path', 'graph'],
        run: (run) async => run.context.go(dependenciesPath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goWhiteboard,
        title: l10n.paletteCmdGoWhiteboard,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.notes]!,
        keywords: const ['board', 'draw', 'sticky', 'canvas'],
        run: (run) async => run.context.go(whiteboardPath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goKnowledgeGraph,
        title: l10n.paletteCmdGoKnowledgeGraph,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.notes]!,
        keywords: const ['links', 'backlinks', 'map', 'network'],
        run: (run) async => run.context.go(knowledgeGraphPath),
      ),
    ];

/// The commands of the old-version gaps (P15): the logbook, the schedule,
/// today's note and the saved views of the Tasks list.
List<PaletteCommand> gapPaletteCommands(AppLocalizations l10n) => [
      PaletteCommand(
        id: PaletteCommandIds.goLogbook,
        title: l10n.logbookPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.dueDone,
        keywords: const ['completed', 'done', 'history', 'finished', 'log'],
        run: (run) async => run.context.go(logbookPath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goSchedule,
        title: l10n.schedPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.recurring,
        keywords: const ['upcoming', 'repeating', 'recurring', 'occurrences'],
        run: (run) async => run.context.go(schedulePath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goDailyNote,
        title: l10n.dnotePaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.notes]!,
        keywords: const ['daily', 'journal', 'diary', 'today', 'note'],
        run: (run) async => run.context.go(dailyNotePath),
      ),
      PaletteCommand(
        id: PaletteCommandIds.openSavedViews,
        title: l10n.sviewPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.filter,
        keywords: const ['saved', 'views', 'filters', 'tasks'],
        run: (run) async {
          await showSavedViewsSheet(run.context);
        },
      ),
    ];

/// The old-version gaps of P15 that live in Calendar and Finance: the year
/// heatmap (S-23), monthly statements (S-68) and finance trends (S-69).
List<PaletteCommand> p15PaletteCommands(AppLocalizations l10n) => [
      PaletteCommand(
        id: PaletteCommandIds.goHeatmap,
        title: l10n.heatPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.calendar]!,
        keywords: const ['year', 'streak', 'consistency', 'completions'],
        run: (run) async =>
            run.context.go(const CalendarHeatmapRoute().location),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goStatements,
        title: l10n.stmtPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.finance]!,
        keywords: const ['statement', 'bank', 'month', 'balance', 'print'],
        run: (run) async =>
            run.context.go(const FinanceStatementsRoute().location),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goFinanceAnalytics,
        title: l10n.fanlPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.finance]!,
        keywords: const ['trends', 'net worth', 'cash flow', 'spending'],
        run: (run) async =>
            run.context.go(const FinanceAnalyticsRoute().location),
      ),
    ];

/// The last P15 lane: the guided tour (S-93), the update check (S-96),
/// voice input (ST-12) and the app blocker (S-50).
List<PaletteCommand> p15SystemPaletteCommands(AppLocalizations l10n) => [
      PaletteCommand(
        id: PaletteCommandIds.startTour,
        title: l10n.tourPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.settings]!,
        keywords: const ['tour', 'guide', 'help', 'walkthrough', 'intro'],
        run: (run) async =>
            run.container.read(tourControllerProvider.notifier).start(),
      ),
      PaletteCommand(
        id: PaletteCommandIds.checkUpdates,
        title: l10n.updPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.settings]!,
        keywords: const ['update', 'version', 'new', 'release', 'upgrade'],
        run: (run) async => run.context
            .go('${destinationPath(TfDestination.settings)}/$aboutPath'),
      ),
      PaletteCommand(
        id: PaletteCommandIds.goVoiceSettings,
        title: l10n.vmodelPaletteCommand,
        subtitle: l10n.paletteCmdNavigation,
        icon: TfIcons.destination[TfDestination.settings]!,
        keywords: const ['voice', 'speech', 'microphone', 'dictation', 'model'],
        run: (run) async => run.context.go(
            '${destinationPath(TfDestination.settings)}/$voiceSettingsPath'),
      ),
    ];

/// Builders of every registered command list. Append to extend.
final List<PaletteCommandBuilder> defaultPaletteCommandBuilders = [
  phase1PaletteCommands,
  phase5PaletteCommands,
  phase7PaletteCommands,
  canvasPaletteCommands,
  gapPaletteCommands,
  p15PaletteCommands,
  p15SystemPaletteCommands,
];

final paletteCommandBuildersProvider = Provider<List<PaletteCommandBuilder>>(
  (ref) => defaultPaletteCommandBuilders,
);

/// The ids shown as suggestions when the query is empty, in order.
const List<String> suggestedCommandIds = [
  PaletteCommandIds.createTask,
  PaletteCommandIds.goToday,
  PaletteCommandIds.goInbox,
  PaletteCommandIds.goTasks,
  PaletteCommandIds.toggleTheme,
];
