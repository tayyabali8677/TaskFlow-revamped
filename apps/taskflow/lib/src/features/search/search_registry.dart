/// What the palette searches: one [SearchSource] per group of results.
///
/// **Extension point.** The domain's `SearchSource` (`tf_domain`) is the whole
/// interface: a `kind` and `search(query, limit)`. A later phase that owns
/// notes, habits, goals, transactions or reading items writes a source for its
/// data, adds a `SearchKind` for it, and appends a builder to
/// [defaultSearchSourceBuilders]. The palette needs no other change: each
/// source is asked on its own, its group is titled by its kind, and a source
/// that throws only loses its own group. Commands from later phases go through
/// `defaultPaletteCommandBuilders` the same way.
///
/// Sources are built per palette, with the current localisations, because a
/// result's subtitle ("Due Apr 25") and a command's title are text.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/notes_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../onboarding/modules.dart';
import '../onboarding/onboarding_providers.dart';
import 'palette_commands.dart';

/// Makes a source from the container (repositories) and localisations.
typedef SearchSourceBuilder = SearchSource Function(
  ProviderContainer container,
  AppLocalizations l10n,
);

/// How well [title] (and [extra], an alternative text) matches [needle], both
/// folded: 3 exact, 2 starts with, 1.5 a word starts with it, 1 contains,
/// 0 no match.
double matchScore(String title, String needle, {String extra = ''}) {
  final t = foldText(title);
  if (t == needle) return 3;
  if (t.startsWith(needle)) return 2;
  if (t.contains(' $needle')) return 1.5;
  if (t.contains(needle)) return 1;
  if (extra.isNotEmpty && foldText(extra).contains(needle)) return 0.5;
  return 0;
}

/// Results from a short in-memory list: projects, areas, tags, settings and
/// commands are few, so they are listed and matched here rather than queried.
final class _ListSource implements SearchSource {
  _ListSource(this.kind, this._load);

  @override
  final SearchKind kind;
  final Future<List<_Candidate>> Function() _load;

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) async {
    final needle = foldText(query.trim());
    if (needle.isEmpty || limit < 1) return const [];
    final hits = <SearchResult>[];
    for (final c in await _load()) {
      final score = matchScore(c.title, needle, extra: c.extra);
      if (score > 0) {
        hits.add(SearchResult(
          kind: kind,
          id: c.id,
          title: c.title,
          subtitle: c.subtitle,
          score: score,
        ));
      }
    }
    // Best first; equal scores keep the order the list was loaded in.
    final indexed = [for (var i = 0; i < hits.length; i++) (i, hits[i])]
      ..sort((a, b) {
        final byScore = b.$2.score.compareTo(a.$2.score);
        return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
      });
    return [for (final (_, r) in indexed.take(limit)) r];
  }
}

final class _Candidate {
  const _Candidate(this.id, this.title, {this.subtitle, this.extra = ''});
  final String id;
  final String title;
  final String? subtitle;
  final String extra;
}

/// Tasks, through `TaskRepository.search` (case-insensitive, accent and
/// Arabic-variant folded, open tasks first). The subtitle is the project, the
/// due date and whether it is done.
final class TaskSearchSource implements SearchSource {
  TaskSearchSource(this._tasks, this._projects, this.l10n);

  final TaskRepository _tasks;
  final ProjectRepository _projects;
  final AppLocalizations l10n;

  @override
  SearchKind get kind => SearchKind.task;

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) async {
    final rows = await _tasks.search(query, limit: limit);
    if (rows.isEmpty) return const [];
    final projects = {
      for (final p in await _projects.watchAll().first) p.id: p.name,
    };
    final locale = l10n.localeName;
    return [
      for (final (i, row) in rows.indexed)
        SearchResult(
          kind: SearchKind.task,
          id: row.id,
          title: row.title,
          completed: row.status == TaskStatus.completed,
          // The repository's order is the ranking; keep it.
          score: (rows.length - i).toDouble(),
          subtitle: [
            if (row.status == TaskStatus.completed) l10n.paletteTaskDone,
            if (row.projectId != null && projects[row.projectId] != null)
              projects[row.projectId]!,
            if (row.dueDate != null)
              l10n.paletteDueOn(
                DateFormat.MMMd(locale).format(
                  DateTime(
                    row.dueDate!.year,
                    row.dueDate!.month,
                    row.dueDate!.day,
                  ),
                ),
              ),
          ].join(' · '),
        ),
    ];
  }
}

SearchSource _projectSource(ProviderContainer c, AppLocalizations l10n) {
  final repo = c.read(projectRepositoryProvider);
  return _ListSource(SearchKind.project, () async {
    return [
      for (final p in await repo.watchAll().first)
        if (!p.archived)
          _Candidate(p.id, p.name, subtitle: p.description, extra: ''),
    ];
  });
}

SearchSource _areaSource(ProviderContainer c, AppLocalizations l10n) {
  final repo = c.read(areaRepositoryProvider);
  return _ListSource(SearchKind.area, () async {
    return [
      for (final a in await repo.list())
        if (!a.archived) _Candidate(a.id, a.name, subtitle: a.description),
    ];
  });
}

SearchSource _tagSource(ProviderContainer c, AppLocalizations l10n) {
  final repo = c.read(tagRepositoryProvider);
  return _ListSource(SearchKind.tag, () async {
    return [for (final t in await repo.list()) _Candidate(t.id, t.name)];
  });
}

/// Settings entries. The id of a result is the location it opens.
SearchSource _settingSource(ProviderContainer c, AppLocalizations l10n) {
  return _ListSource(SearchKind.setting, () async {
    return [
      _Candidate(
        '${destinationPath(TfDestination.settings)}/$dataBackupPath',
        l10n.settingsDataTitle,
        subtitle: l10n.paletteSettingBackupHint,
        extra: 'backup restore import export',
      ),
    ];
  });
}

SearchSource _taskSource(ProviderContainer c, AppLocalizations l10n) =>
    TaskSearchSource(
      c.read(taskRepositoryProvider),
      c.read(projectRepositoryProvider),
      l10n,
    );

/// Notes, through `NoteSearchRepository` (trigram full-text search over title
/// and text, ranked, with the match shown as the subtitle).
final class NoteSearchSource implements SearchSource {
  NoteSearchSource(this._search, this.l10n);

  final NoteSearchRepository _search;
  final AppLocalizations l10n;

  @override
  SearchKind get kind => SearchKind.note;

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) async {
    if (query.trim().isEmpty || limit < 1) return const [];
    final hits = await _search.search(query, limit: limit);
    return [
      for (final h in hits)
        SearchResult(
          kind: SearchKind.note,
          id: h.note.id,
          title:
              h.note.title.trim().isEmpty ? l10n.notesUntitled : h.note.title,
          // The repository's order is the ranking; keep it.
          score: h.score,
          subtitle: h.inTitle && h.snippet.isEmpty ? null : h.snippet,
        ),
    ];
  }
}

SearchSource _noteSource(ProviderContainer c, AppLocalizations l10n) =>
    NoteSearchSource(c.read(noteSearchRepositoryProvider), l10n);

/// Commands, matched on title and keywords. [suggested] are the ones shown
/// before the user types.
final class CommandSource implements SearchSource {
  CommandSource(this.commands);

  final List<PaletteCommand> commands;

  @override
  SearchKind get kind => SearchKind.command;

  SearchResult _result(PaletteCommand c, double score) => SearchResult(
        kind: SearchKind.command,
        id: c.id,
        title: c.title,
        subtitle: c.subtitle,
        score: score,
      );

  /// The commands named by [ids], in that order, that exist.
  List<SearchResult> suggested(List<String> ids) => [
        for (final id in ids)
          for (final c in commands)
            if (c.id == id) _result(c, 0),
      ];

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) async {
    final needle = foldText(query.trim());
    if (needle.isEmpty || limit < 1) return const [];
    final hits = <(double, int, PaletteCommand)>[];
    for (final (i, c) in commands.indexed) {
      final score = matchScore(c.title, needle, extra: c.keywords.join(' '));
      if (score > 0) hits.add((score, i, c));
    }
    hits.sort((a, b) {
      final byScore = b.$1.compareTo(a.$1);
      return byScore != 0 ? byScore : a.$2.compareTo(b.$2);
    });
    return [for (final (score, _, c) in hits.take(limit)) _result(c, score)];
  }
}

/// Builders of every registered source, in the order their groups appear.
/// Append to extend (see the library comment). Commands are built separately
/// because the palette also needs them to run a choice.
final List<SearchSourceBuilder> defaultSearchSourceBuilders = [
  _taskSource,
  _projectSource,
  _areaSource,
  _tagSource,
  _settingSource,
  _noteSource,
];

final searchSourceBuildersProvider = Provider<List<SearchSourceBuilder>>(
  (ref) => defaultSearchSourceBuilders,
);

/// The module a navigation command opens, or null for the rest. A hidden
/// module's commands are not offered (P7-T41).
AppModule? paletteCommandModule(String commandId) => switch (commandId) {
      PaletteCommandIds.goInbox => AppModule.inbox,
      PaletteCommandIds.goCalendar => AppModule.calendar,
      PaletteCommandIds.goProjects ||
      PaletteCommandIds.goSprints ||
      PaletteCommandIds.goStudent ||
      PaletteCommandIds.goRoadmap ||
      PaletteCommandIds.goDependencies =>
        AppModule.projects,
      PaletteCommandIds.goFocusSound => AppModule.focus,
      PaletteCommandIds.goNotes ||
      PaletteCommandIds.goReading ||
      PaletteCommandIds.goDailyNote ||
      PaletteCommandIds.goWhiteboard ||
      PaletteCommandIds.goKnowledgeGraph =>
        AppModule.notes,
      PaletteCommandIds.goAnalytics ||
      PaletteCommandIds.goActivity =>
        AppModule.analytics,
      PaletteCommandIds.goAutomations => AppModule.automations,
      PaletteCommandIds.goHeatmap => AppModule.calendar,
      PaletteCommandIds.goStatements ||
      PaletteCommandIds.goFinanceAnalytics =>
        AppModule.finance,
      _ => null,
    };

/// The module whose data a result kind shows, or null.
AppModule? searchKindModule(SearchKind kind) => switch (kind) {
      SearchKind.note => AppModule.notes,
      SearchKind.project || SearchKind.area => AppModule.projects,
      _ => null,
    };

/// Every command registered for [l10n], without those of hidden modules.
List<PaletteCommand> allPaletteCommands(
  ProviderContainer container,
  AppLocalizations l10n,
) {
  final selection = container.read(moduleSelectionProvider).asData?.value ??
      ModuleSelection.all;
  bool shown(PaletteCommand c) {
    final module = paletteCommandModule(c.id);
    return module == null || selection.isEnabled(module);
  }

  return [
    for (final build in container.read(paletteCommandBuildersProvider))
      for (final command in build(l10n))
        if (shown(command)) command,
  ];
}

/// False when [source] searches a hidden module's data.
bool _isShown(SearchSource source, ProviderContainer container) {
  final module = searchKindModule(source.kind);
  if (module == null) return true;
  final selection = container.read(moduleSelectionProvider).asData?.value ??
      ModuleSelection.all;
  return selection.isEnabled(module);
}

/// The sources and commands of one open palette.
final class PaletteSources {
  PaletteSources._(this.sources, this.commands, this.commandSource);

  factory PaletteSources.build(
    ProviderContainer container,
    AppLocalizations l10n,
  ) {
    final commands = allPaletteCommands(container, l10n);
    final commandSource = CommandSource(commands);
    return PaletteSources._(
      [
        for (final build in container.read(searchSourceBuildersProvider))
          for (final source in [build(container, l10n)])
            if (_isShown(source, container)) source,
        commandSource,
      ],
      commands,
      commandSource,
    );
  }

  final List<SearchSource> sources;
  final List<PaletteCommand> commands;
  final CommandSource commandSource;
}
