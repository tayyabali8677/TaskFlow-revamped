/// What the words typed into quick capture mean, once the person has had their
/// say on each chip. Pure: no widgets, no providers, no clock.
///
/// The parser finds tokens; this decides which of them become fields:
///
///  * a *detected* token (a date, a priority, a name that matches exactly one
///    project) applies unless the person rejects it;
///  * a *confirmed* token applies;
///  * an *ambiguous* token (a time like "at 5", a project name that matches
///    two projects or none) applies only after the person confirms it or
///    picks one of the choices; until then it is left in the title as plain
///    text, so nothing is ever guessed behind their back;
///  * a *rejected* token is left in the title as plain text.
///
/// The title is what is left of the text once the applied tokens are removed.
/// It can be empty (the person typed only "tomorrow p1"); the caller then
/// refuses to save instead of inventing a title.
library;

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart' show TfTokenState, TfTokenType;

import '../tasks/form/task_form_values.dart' show newPendingId;

/// A token's identity across keystrokes: its type and its text, so a chip
/// keeps its state while the text around it changes.
String tokenKey(ParsedToken t) => '${t.type.name}|${t.text.toLowerCase()}';

/// The chip type the design system draws for [type]. A category (`#work`) has
/// no glyph of its own and uses the tag's.
TfTokenType chipTypeOf(TokenType type) => switch (type) {
      TokenType.date => TfTokenType.date,
      TokenType.time => TfTokenType.time,
      TokenType.estimate => TfTokenType.estimate,
      TokenType.priority => TfTokenType.priority,
      TokenType.category => TfTokenType.tag,
      TokenType.tag => TfTokenType.tag,
      TokenType.project => TfTokenType.project,
      TokenType.recurrence => TfTokenType.recurrence,
    };

/// Whether the person has to decide before [t] can apply.
bool needsChoice(ParsedToken t) =>
    t.ambiguous ||
    (t.type == TokenType.project &&
        (t.match == TokenMatch.ambiguous || t.match == TokenMatch.unknown));

/// What the person did to each chip so far.
@immutable
final class ChipDecisions {
  const ChipDecisions({
    this.rejected = const {},
    this.confirmed = const {},
    this.projectChoice = const {},
  });

  /// [tokenKey]s the person removed.
  final Set<String> rejected;

  /// [tokenKey]s the person confirmed (or chose for).
  final Set<String> confirmed;

  /// The project name picked for an ambiguous project token, by [tokenKey].
  final Map<String, String> projectChoice;

  ChipDecisions copyWith({
    Set<String>? rejected,
    Set<String>? confirmed,
    Map<String, String>? projectChoice,
  }) =>
      ChipDecisions(
        rejected: rejected ?? this.rejected,
        confirmed: confirmed ?? this.confirmed,
        projectChoice: projectChoice ?? this.projectChoice,
      );

  ChipDecisions reject(Iterable<ParsedToken> tokens) => copyWith(
        rejected: {...rejected, for (final t in tokens) tokenKey(t)},
        confirmed: confirmed.difference({for (final t in tokens) tokenKey(t)}),
      );

  ChipDecisions confirm(ParsedToken t, {String? projectName}) => copyWith(
        rejected: rejected.difference({tokenKey(t)}),
        confirmed: {...confirmed, tokenKey(t)},
        projectChoice: projectName == null
            ? projectChoice
            : {...projectChoice, tokenKey(t): projectName},
      );

  ChipDecisions restore(ParsedToken t) => copyWith(
        rejected: rejected.difference({tokenKey(t)}),
      );

  /// Forgets decisions about tokens that are no longer in the text, so
  /// retyping a removed phrase offers its chip again.
  ChipDecisions keepOnly(Iterable<ParsedToken> live) {
    final keys = {for (final t in live) tokenKey(t)};
    return ChipDecisions(
      rejected: rejected.intersection(keys),
      confirmed: confirmed.intersection(keys),
      projectChoice: {
        for (final e in projectChoice.entries)
          if (keys.contains(e.key)) e.key: e.value,
      },
    );
  }

  static const none = ChipDecisions();
}

/// The state of [t]'s chip.
TfTokenState chipStateOf(ParsedToken t, ChipDecisions d) {
  final key = tokenKey(t);
  if (d.rejected.contains(key)) return TfTokenState.rejected;
  if (d.confirmed.contains(key)) return TfTokenState.confirmed;
  return needsChoice(t) ? TfTokenState.ambiguous : TfTokenState.detected;
}

/// Whether [t] becomes a field when the task is saved.
bool applies(ParsedToken t, ChipDecisions d) {
  final s = chipStateOf(t, d);
  return s == TfTokenState.detected || s == TfTokenState.confirmed;
}

/// A project the captured task goes to: an existing one by name, or a new one
/// to create with the task.
@immutable
final class CaptureProject {
  const CaptureProject(this.name, {required this.isNew});

  final String name;
  final bool isNew;
}

/// The fields the applied tokens give the task, and the title that is left.
@immutable
final class CaptureInterpretation {
  const CaptureInterpretation({
    required this.title,
    required this.applied,
    this.due,
    this.timeMinute,
    this.estimateMinutes,
    this.priority,
    this.project,
    this.tagNames = const [],
    this.category,
    this.recurrence,
  });

  /// What is left of the text. Empty when nothing but tokens was typed.
  final String title;

  /// The tokens that became fields.
  final List<ParsedToken> applied;

  final LocalDate? due;
  final int? timeMinute;
  final int? estimateMinutes;
  final Priority? priority;
  final CaptureProject? project;

  /// Tag names as typed (case kept), without the `@`.
  final List<String> tagNames;
  final String? category;
  final RecurrenceHint? recurrence;

  bool get hasTitle => title.trim().isNotEmpty;
}

/// Reads [result] through the person's [decisions].
CaptureInterpretation interpret(ParseResult result, ChipDecisions decisions) {
  final applied = <ParsedToken>[];
  final kept = <ParsedToken>[];
  for (final t in result.tokens) {
    (applies(t, decisions) ? applied : kept).add(t);
  }
  LocalDate? due;
  int? time;
  int? estimate;
  Priority? priority;
  CaptureProject? project;
  String? category;
  RecurrenceHint? recurrence;
  final tags = <String>[];
  for (final t in applied) {
    switch (t.type) {
      case TokenType.date:
        due = t.value as LocalDate;
      case TokenType.time:
        time = t.value as int;
      case TokenType.estimate:
        estimate = t.value as int;
      case TokenType.priority:
        priority = t.value as Priority;
      case TokenType.project:
        final chosen = decisions.projectChoice[tokenKey(t)];
        project = CaptureProject(
          chosen ?? t.value as String,
          isNew: chosen == null && t.match == TokenMatch.unknown,
        );
      case TokenType.tag:
        final name = _afterSigil(t.text);
        if (name.isNotEmpty && !tags.contains(name)) tags.add(name);
      case TokenType.category:
        final name = _afterSigil(t.text);
        if (name.isNotEmpty) category = name;
      case TokenType.recurrence:
        recurrence = t.value as RecurrenceHint;
    }
  }
  return CaptureInterpretation(
    title: result.titleKeeping(kept),
    applied: applied,
    due: due,
    timeMinute: time,
    estimateMinutes: estimate,
    priority: priority,
    project: project,
    tagNames: tags,
    category: category,
    recurrence: recurrence,
  );
}

String _afterSigil(String text) =>
    text.length <= 1 ? '' : text.substring(1).trim();

/// The project and tags of a captured task, as the save wants them: real ids
/// where the name exists, and pending rows (made inside the same transaction)
/// where it does not.
@immutable
final class ResolvedNames {
  const ResolvedNames({
    required this.projectId,
    required this.projectLabel,
    required this.projectIsNew,
    required this.pendingProjects,
    required this.tagIds,
    required this.pendingTags,
  });

  /// A real id, a pending id (see [pendingProjects]) or null (the Inbox).
  final String? projectId;
  final String? projectLabel;
  final bool projectIsNew;
  final List<PendingProject> pendingProjects;

  /// Real and pending ids together.
  final Set<String> tagIds;
  final List<PendingTag> pendingTags;
}

/// Matches the names [interp] carries with the live [projects] and [tags].
/// What the person set by hand ([fallbackProjectId], [baseTagIds],
/// [basePendingTags]) stands unless the text says otherwise: a project named
/// in the text wins, tags add.
ResolvedNames resolveNames(
  CaptureInterpretation interp, {
  required List<ProjectRow> projects,
  required List<TagRow> tags,
  String? fallbackProjectId,
  Set<String> baseTagIds = const {},
  List<PendingTag> basePendingTags = const [],
}) {
  String? projectId = fallbackProjectId;
  String? projectLabel;
  var projectIsNew = false;
  final pendingProjects = <PendingProject>[];
  final parsed = interp.project;
  if (parsed != null) {
    if (parsed.isNew) {
      final id = newPendingId('project');
      pendingProjects.add(PendingProject(tempId: id, name: parsed.name));
      projectId = id;
      projectLabel = parsed.name;
      projectIsNew = true;
    } else {
      for (final p in projects) {
        if (p.name.toLowerCase() == parsed.name.toLowerCase()) {
          projectId = p.id;
          projectLabel = p.name;
          break;
        }
      }
    }
  }
  if (projectLabel == null && projectId != null) {
    for (final p in projects) {
      if (p.id == projectId) projectLabel = p.name;
    }
  }

  final tagIds = {...baseTagIds};
  final pendingTags = [...basePendingTags];
  for (final name in interp.tagNames) {
    final lower = name.toLowerCase();
    final existing = tags.where((t) => t.name.toLowerCase() == lower);
    if (existing.isNotEmpty) {
      tagIds.add(existing.first.id);
    } else if (!pendingTags.any((p) => p.name.toLowerCase() == lower)) {
      final id = newPendingId('tag');
      pendingTags.add(PendingTag(tempId: id, name: name));
      tagIds.add(id);
    }
  }
  return ResolvedNames(
    projectId: projectId,
    projectLabel: projectLabel,
    projectIsNew: projectIsNew,
    pendingProjects: pendingProjects,
    tagIds: tagIds,
    pendingTags: pendingTags,
  );
}
