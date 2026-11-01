/// Plan rows 7 and 8 of section 2.C: `areas` and `projects`.
library;

import 'package:tf_domain/tf_domain.dart';
import '../../legacy/v2/legacy_models.dart';
import '../mapping_core.dart';
import 'legacy_time.dart';
import 'mapper_support.dart';

/// Areas and projects, mapped, with the id lookups later mappers need.
final class OrganisationPlan {
  OrganisationPlan({
    required this.areaRows,
    required this.projectRows,
    required this.areaIds,
    required this.projectIds,
  });

  final List<PlannedRow> areaRows;
  final List<PlannedRow> projectRows;

  /// legacy area id -> new id, for areas that were mapped.
  final Map<String, String> areaIds;

  /// legacy project id -> new id, for projects that were mapped.
  final Map<String, String> projectIds;
}

const String areasTable = 'areas';
const String projectsTable = 'projects';

/// Legacy `Project.status` values (`OLD/types/index.ts`).
const Set<String> _knownProjectStatuses = {
  'active',
  'paused',
  'completed',
  'archived',
};

/// Sort key shared by every "legacy order" decision: creation time (unknown
/// last), then id, so a shuffled file maps identically.
int _byCreated(
  int? aMillis,
  String aId,
  int? bMillis,
  String bId,
) {
  final a = aMillis ?? 1 << 62;
  final b = bMillis ?? 1 << 62;
  final byTime = a.compareTo(b);
  return byTime != 0 ? byTime : aId.compareTo(bId);
}

OrganisationPlan mapAreasAndProjects(
  MapperContext ctx,
  List<LegacyArea> areas,
  List<LegacyProject> projects,
) {
  // ── areas ───────────────────────────────────────────────────────────────
  final areaBook = IdBook('areas', ctx);
  final areaCandidates = <_Candidate<LegacyArea>>[];
  for (final a in areas) {
    reportFieldIssues(ctx, 'areas', a.id, a.issues);
    final id = areaBook.admit(a.id);
    if (id == null) continue;
    if (nonBlank(a.name) == null) {
      areaBook.skipInvalid(a.id, 'blank_name', 'The area has no name.');
      continue;
    }
    areaCandidates.add(
      _Candidate(a, id, parseLegacyInstantMillis(a.createdAt)),
    );
  }
  areaCandidates
      .sort((x, y) => _byCreated(x.created, x.src.id, y.created, y.src.id));

  final areaRows = <PlannedRow>[];
  for (var i = 0; i < areaCandidates.length; i++) {
    final c = areaCandidates[i];
    final a = c.src;
    areaBook.ok();
    areaRows.add(
      PlannedRow(
        table: areasTable,
        id: c.id,
        legacyCollection: 'areas',
        legacyId: a.id,
        contentHash: contentHashOf(a.raw),
        values: {
          'name': a.name!.trim(),
          'colour': nonBlank(a.color),
          'icon': null,
          'description': nonBlank(a.description),
          'legacyJson': legacyJsonOf(a.raw, _mappedAreaKeys),
          'position': i,
          'archived': false,
          'legacyUpdatedAtMillis':
              updatedMillis(ctx, 'areas', a.id, a.updatedAt),
        },
      ),
    );
  }

  // ── projects ────────────────────────────────────────────────────────────
  final projectBook = IdBook('projects', ctx);
  final projectCandidates = <_Candidate<LegacyProject>>[];
  for (final p in projects) {
    reportFieldIssues(ctx, 'projects', p.id, p.issues);
    final id = projectBook.admit(p.id);
    if (id == null) continue;
    if (nonBlank(p.name) == null) {
      projectBook.skipInvalid(p.id, 'blank_name', 'The project has no name.');
      continue;
    }
    projectCandidates.add(
      _Candidate(p, id, parseLegacyInstantMillis(p.createdAt)),
    );
  }
  projectCandidates
      .sort((x, y) => _byCreated(x.created, x.src.id, y.created, y.src.id));

  final nextPosition = <String?, int>{};
  final projectRows = <PlannedRow>[];
  for (final c in projectCandidates) {
    final p = c.src;
    projectBook.ok();

    String? areaId;
    final legacyArea = nonBlank(p.areaId);
    if (legacyArea != null) {
      areaId = areaBook[legacyArea];
      if (areaId == null) {
        ctx.warn(
          'projects',
          p.id,
          'orphan_area',
          'The project points at area "$legacyArea", which is not in this '
              'import; it is imported without an area.',
        );
      }
    }

    final status = p.status;
    var projectStatus = ProjectStatus.active;
    if (status == null || !_knownProjectStatuses.contains(status)) {
      ctx.warn(
        'projects',
        p.id,
        'unknown_project_status',
        'Status "${status ?? ''}" is not active, paused, completed or '
            'archived; the project is imported as active.',
      );
    } else {
      projectStatus = ProjectStatus.fromDb(status);
    }

    final position = nextPosition[areaId] ?? 0;
    nextPosition[areaId] = position + 1;

    projectRows.add(
      PlannedRow(
        table: projectsTable,
        id: c.id,
        legacyCollection: 'projects',
        legacyId: p.id,
        contentHash: contentHashOf(p.raw),
        dependsOn: [if (areaId != null) RowRef(areasTable, areaId)],
        values: {
          'areaId': areaId,
          'name': p.name!.trim(),
          'description': nonBlank(p.description),
          'colour': nonBlank(p.color),
          'position': position,
          'status': projectStatus,
          'icon': nonBlank(p.icon),
          'legacyJson': legacyJsonOf(p.raw, _mappedProjectKeys),
          'legacyUpdatedAtMillis':
              updatedMillis(ctx, 'projects', p.id, p.updatedAt),
        },
      ),
    );
  }

  return OrganisationPlan(
    areaRows: areaRows,
    projectRows: projectRows,
    areaIds: Map.of(areaBook.byLegacy),
    projectIds: Map.of(projectBook.byLegacy),
  );
}

/// Old keys with a destination column; the rest goes to `legacy_json`.
const Set<String> _mappedAreaKeys = {'id', 'name', 'color', 'description'};
const Set<String> _mappedProjectKeys = {
  'id',
  'areaId',
  'name',
  'color',
  'icon',
  'description',
  'status',
};

final class _Candidate<T> {
  _Candidate(this.src, this.id, this.created);
  final T src;
  final String id;
  final int? created;
}

/// Orders by creation time then id, exposed for the task mapper.
int compareByCreated(int? aMillis, String aId, int? bMillis, String bId) =>
    _byCreated(aMillis, aId, bMillis, bId);
