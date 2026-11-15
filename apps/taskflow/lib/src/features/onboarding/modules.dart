/// The modules a person can show or hide (P7-T41).
///
/// The app has twelve destinations; three of them are always there (Today,
/// Tasks, Settings) and nine are modules. Hiding a module removes it from the
/// sidebar, the bottom bar and More sheet, the command palette and search,
/// and sends a deep link to it to Today. It **never deletes data**: the rows
/// stay where they are and come back when the module is shown again.
///
/// Pure Dart plus the destination enum: nothing here reads storage.
library;

import 'package:tf_ui/tf_ui.dart';

enum AppModule {
  inbox(TfDestination.inbox),
  calendar(TfDestination.calendar),
  projects(TfDestination.projects),
  habits(TfDestination.habits),
  focus(TfDestination.focus),
  notes(TfDestination.notes),
  finance(TfDestination.finance),
  analytics(TfDestination.analytics),
  automations(TfDestination.automations);

  const AppModule(this.destination);

  /// The shell destination this module owns.
  final TfDestination destination;

  /// The module that owns [destination], or null for Today, Tasks and
  /// Settings, which can not be hidden.
  static AppModule? forDestination(TfDestination destination) {
    for (final m in values) {
      if (m.destination == destination) return m;
    }
    return null;
  }
}

/// The routes that belong to a module although they are not under its own
/// path (`/routine` is Habits, `/plan` is Calendar, ...), by first segment.
const Map<String, AppModule> _siblingRoutes = {
  'plan': AppModule.calendar,
  'routine': AppModule.habits,
  'goals': AppModule.habits,
  'wellness': AppModule.habits,
  'rpg': AppModule.habits,
  'reading': AppModule.notes,
  'daily': AppModule.notes,
  'areas': AppModule.projects,
  'tags': AppModule.projects,
  'milestones': AppModule.projects,
  'sprints': AppModule.projects,
  'student': AppModule.projects,
  'roadmap': AppModule.projects,
  'dependencies': AppModule.projects,
  'whiteboard': AppModule.notes,
  'knowledge-graph': AppModule.notes,
  'activity': AppModule.analytics,
};

/// The module that owns the route at [path] (`/habits/abc`, `/plan`), or null
/// when it belongs to no module.
AppModule? moduleForPath(String path) {
  final segments = Uri.parse(path).pathSegments;
  if (segments.isEmpty) return null;
  final first = segments.first;
  final sibling = _siblingRoutes[first];
  if (sibling != null) return sibling;
  for (final m in AppModule.values) {
    if (m.destination.name == first) return m;
  }
  return null;
}

/// The three starting points of the first-run flow. Each one is a suggestion
/// for which modules to show; the person can change every box afterwards.
enum SetupFocus {
  work({
    AppModule.inbox,
    AppModule.calendar,
    AppModule.projects,
    AppModule.focus,
    AppModule.notes,
    AppModule.analytics,
    AppModule.automations,
  }),
  personal({
    AppModule.inbox,
    AppModule.calendar,
    AppModule.habits,
    AppModule.focus,
    AppModule.notes,
    AppModule.finance,
  }),
  study({
    AppModule.calendar,
    AppModule.projects,
    AppModule.habits,
    AppModule.focus,
    AppModule.notes,
    AppModule.analytics,
  });

  const SetupFocus(this.modules);

  /// The modules this starting point shows.
  final Set<AppModule> modules;
}

/// Which modules are hidden. Stored as the hidden set, not the shown set, so a
/// module added in a later version is shown by default.
final class ModuleSelection {
  const ModuleSelection({this.hidden = const {}});

  /// Everything shown.
  static const ModuleSelection all = ModuleSelection();

  final Set<AppModule> hidden;

  bool isEnabled(AppModule module) => !hidden.contains(module);

  /// Whether [destination] is in the navigation. Today, Tasks and Settings
  /// always are.
  bool isVisible(TfDestination destination) {
    final m = AppModule.forDestination(destination);
    return m == null || isEnabled(m);
  }

  Set<TfDestination> get visibleDestinations => {
        for (final d in TfDestination.values)
          if (isVisible(d)) d,
      };

  int get enabledCount => AppModule.values.length - hidden.length;

  ModuleSelection withEnabled(AppModule module, bool enabled) =>
      ModuleSelection(
        hidden: {
          for (final m in AppModule.values)
            if (m == module ? !enabled : hidden.contains(m)) m,
        },
      );

  /// Shows exactly [shown] and hides the rest.
  factory ModuleSelection.showing(Iterable<AppModule> shown) {
    final set = shown.toSet();
    return ModuleSelection(
      hidden: {
        for (final m in AppModule.values)
          if (!set.contains(m)) m,
      },
    );
  }

  /// The starting point for [focus]: the union of their modules, or everything
  /// when none is chosen.
  factory ModuleSelection.forFocus(Iterable<SetupFocus> focus) {
    final chosen = focus.toSet();
    if (chosen.isEmpty) return all;
    return ModuleSelection.showing({
      for (final f in chosen) ...f.modules,
    });
  }

  /// `inbox,finance`: stable order, so two equal selections store equally.
  String encode() => [
        for (final m in AppModule.values)
          if (hidden.contains(m)) m.name,
      ].join(',');

  /// Reads what [encode] wrote. Null, empty, damaged or from a newer version
  /// (names this build does not know) read as far as they can: unknown names
  /// are ignored, never an error.
  static ModuleSelection decode(String? text) {
    if (text == null || text.trim().isEmpty) return all;
    final names = text.split(',').map((s) => s.trim()).toSet();
    return ModuleSelection(
      hidden: {
        for (final m in AppModule.values)
          if (names.contains(m.name)) m,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ModuleSelection && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}
