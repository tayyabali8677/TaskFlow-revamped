/// Energy zones (S-88, minimal): the stretches of the day where energy is
/// high, good or low, drawn on a 24-hour bar and edited as a list of ranges.
///
/// The list is the editing surface on both platforms: a precise time is easier
/// to enter than to drag, and typing works with a keyboard, a pointer and a
/// screen reader alike. Drag editing of the bar is not built (logged as a
/// deviation). Overlap is prevented: an edit that would overlap another zone
/// is refused with a message that names both zones, and nothing is written.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../di/time_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/page_column.dart';
import '../calendar/calendar_labels.dart';
import '../tasks/form/form_labels.dart';
import 'energy_labels.dart';
import 'energy_providers.dart';

/// Shortest zone the editor adds, in minutes.
const int _newZoneMinutes = 60;

/// Window the editor looks in first when it adds a zone (06:00 to 22:00).
const int _preferredStart = 6 * 60;
const int _preferredEnd = 22 * 60;

class EnergyZonesScreen extends ConsumerStatefulWidget {
  const EnergyZonesScreen({super.key});

  @override
  ConsumerState<EnergyZonesScreen> createState() => _EnergyZonesScreenState();
}

class _EnergyZonesScreenState extends ConsumerState<EnergyZonesScreen> {
  /// Why the last edit was refused; cleared by the next accepted edit.
  String? _problem;

  EnergyZoneRepository get _repo => ref.read(energyZoneRepositoryProvider);

  /// Writes [next] as the profile unless it is invalid or overlaps.
  Future<bool> _apply(List<EnergyZone> next) async {
    final l10n = context.l10n;
    for (final z in next) {
      if (!z.isValid) {
        setState(() => _problem = l10n.energyInvalidRange);
        return false;
      }
    }
    final overlaps = EnergyProfile.findOverlaps(next);
    if (overlaps.isNotEmpty) {
      final (a, b) = overlaps.first;
      setState(() {
        _problem = l10n.energyOverlap(
          energyLevelName(l10n, a.level),
          zoneRange(l10n, a),
          energyLevelName(l10n, b.level),
          zoneRange(l10n, b),
        );
      });
      return false;
    }
    setState(() => _problem = null);
    return runWrite(
      context,
      ref,
      where: 'energy.replace',
      write: () => _repo.replaceProfile(next),
    );
  }

  List<EnergyZone> _zones() =>
      ref.read(energyProfileProvider).value ?? const [];

  Future<void> _change(int index, EnergyZone zone) {
    final next = [..._zones()];
    next[index] = zone;
    return _apply(next);
  }

  Future<void> _remove(EnergyZone zone) async {
    final l10n = context.l10n;
    final id = zone.id;
    if (id == null) return;
    SubtreeCounts? counts;
    final ok = await runWrite(
      context,
      ref,
      where: 'energy.remove',
      write: () async => counts = await _repo.removeZone(id),
    );
    final hlc = counts?.deleteHlc;
    if (!ok || hlc == null || !mounted) return;
    setState(() => _problem = null);
    showUndoToast(
      context,
      ref,
      message: l10n.energyToastRemoved(
        energyLevelName(l10n, zone.level),
        zoneRange(l10n, zone),
      ),
      debugLabel: 'energy.remove',
      undo: () async {
        try {
          await _repo.restoreZone(id, expectedHlc: hlc);
        } on EnergyZoneOverlap {
          throw const UndoRefused();
        } on RestoreRefused {
          throw const UndoRefused();
        } on StateError {
          throw const UndoRefused(UndoRefusal.gone);
        }
      },
    );
  }

  Future<void> _add() async {
    final zones = _zones();
    final gap = _freeGap(zones);
    if (gap == null) return;
    await _apply([
      ...zones,
      EnergyZone(
        startMinute: gap.$1,
        endMinute: gap.$2,
        level: EnergyLevel.good,
      ),
    ]);
  }

  Future<void> _useDefault() async {
    final l10n = context.l10n;
    final before = _zones();
    final ok = await _apply(EnergyProfile.defaults);
    if (!ok || !mounted) return;
    showUndoToast(
      context,
      ref,
      message: l10n.energyToastReset,
      debugLabel: 'energy.reset',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            _sameShape(await _repo.profile(), EnergyProfile.defaults),
        undo: () => _repo.replaceProfile(before),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final profile = ref.watch(energyProfileProvider);
    final now = ref.watch(clockProvider)();
    final nowMinute = now.hour * 60 + now.minute;

    // Tab follows the page top to bottom: back, the zone rows, then Add and
    // the default profile. The rows are built after layout (a LayoutBuilder
    // each), so tree order visited the two buttons first; the order is named
    // instead (P3-T18).
    return PageColumn(
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: ListView(
          key: const ValueKey('energy-zones'),
          padding: EdgeInsets.all(gutter),
          children: [
            FocusTraversalOrder(
              order: const NumericFocusOrder(0),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: TfSpacing.s3,
                children: [
                  TfIconButton(
                    icon: TfIcons.back,
                    semanticLabel: l10n.energyBack,
                    onPressed: () => goBackOr(context, const PlanRoute()),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.energyTitle,
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Text(
              l10n.energyIntro,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s5),
            profile.when(
              skipLoadingOnReload: true,
              loading: () => TfSkeletonList(
                semanticLabel: l10n.commonLoading,
                rows: 3,
              ),
              error: (error, _) => TfErrorState.component(
                title: l10n.energyLoadErrorTitle,
                message: l10n.energyLoadError,
                retryLabel: l10n.calRetry,
                onRetry: () => ref.invalidate(energyProfileProvider),
              ),
              data: (zones) => _Body(
                zones: zones,
                nowMinute: nowMinute,
                problem: _problem,
                onChange: _change,
                onRemove: _remove,
                onAdd: _add,
                onDefault: _useDefault,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The first free stretch to put a new zone in, as (start, end), preferring
/// the waking day (06:00 to 22:00) and at least [_newZoneMinutes] long; null
/// when the whole day is taken.
(int, int)? _freeGap(List<EnergyZone> zones) {
  final sorted = [...zones]
    ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
  final gaps = <(int, int)>[];
  var cursor = 0;
  for (final z in sorted) {
    if (z.startMinute > cursor) gaps.add((cursor, z.startMinute));
    if (z.endMinute > cursor) cursor = z.endMinute;
  }
  if (cursor < minutesPerDay) gaps.add((cursor, minutesPerDay));

  (int, int)? pick(bool Function((int, int) g) fits) {
    for (final g in gaps) {
      final start = g.$1 < _preferredStart && fits((_preferredStart, g.$2))
          ? _preferredStart
          : g.$1;
      final end = g.$2;
      if (fits((start, end))) {
        return (
          start,
          start + _newZoneMinutes > end ? end : start + _newZoneMinutes
        );
      }
    }
    return null;
  }

  return pick((g) => g.$2 - g.$1 >= _newZoneMinutes && g.$1 < _preferredEnd) ??
      pick((g) => g.$2 - g.$1 >= 15);
}

bool _sameShape(List<EnergyZone> a, List<EnergyZone> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].startMinute != b[i].startMinute ||
        a[i].endMinute != b[i].endMinute ||
        a[i].level != b[i].level) {
      return false;
    }
  }
  return true;
}

class _Body extends StatelessWidget {
  const _Body({
    required this.zones,
    required this.nowMinute,
    required this.problem,
    required this.onChange,
    required this.onRemove,
    required this.onAdd,
    required this.onDefault,
  });

  final List<EnergyZone> zones;
  final int nowMinute;
  final String? problem;
  final Future<void> Function(int index, EnergyZone zone) onChange;
  final Future<void> Function(EnergyZone zone) onRemove;
  final Future<void> Function() onAdd;
  final Future<void> Function() onDefault;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final current = EnergyProfile.zoneAt(zones, nowMinute);
    final full = _freeGap(zones) == null;

    if (zones.isEmpty) {
      return TfEmptyState.notConfigured(
        title: l10n.energyEmptyTitle,
        message: l10n.energyEmptyBody,
        actionLabel: l10n.energyUseDefault,
        onAction: onDefault,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          current == null
              ? l10n.energyNowNone
              : l10n.energyNow(
                  energyLevelName(l10n, current.level),
                  zoneRange(l10n, current),
                ),
          key: const ValueKey('energy-now'),
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: TfSpacing.s3),
        _Timeline(zones: zones, nowMinute: nowMinute),
        const SizedBox(height: TfSpacing.s5),
        if (problem != null) ...[
          TfBanner(
            kind: TfBannerKind.warning,
            title: l10n.energyProblemTitle,
            message: problem!,
          ),
          const SizedBox(height: TfSpacing.s4),
        ],
        for (var i = 0; i < zones.length; i++)
          FocusTraversalOrder(
            order: NumericFocusOrder(1.0 + i),
            child: FocusTraversalGroup(
              child: _ZoneRow(
                key: ValueKey('zone-${zones[i].id ?? i}'),
                zone: zones[i],
                onChange: (z) => onChange(i, z),
                onRemove: () => onRemove(zones[i]),
              ),
            ),
          ),
        const SizedBox(height: TfSpacing.s4),
        FocusTraversalOrder(
          order: NumericFocusOrder(1.0 + zones.length),
          child: Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              TfButton.primary(
                label: l10n.energyAdd,
                onPressed: full ? null : onAdd,
                disabledReason: full ? l10n.energyAddFull : null,
              ),
              TfButton.secondary(
                label: l10n.energyUseDefault,
                onPressed: onDefault,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The 24-hour bar: each zone as a band at its place in the day, hour marks
/// under it. Read-only; the list below edits.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.zones, required this.nowMinute});

  final List<EnergyZone> zones;
  final int nowMinute;

  static const double _height = 48;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.bodySmall;
    return Semantics(
      container: true,
      label: l10n.energyTimelineLabel,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          double x(int minute) => w * minute / minutesPerDay;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: _height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: c.borderDivider),
                    borderRadius: BorderRadius.circular(TfRadius.sm),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(TfRadius.sm),
                    child: Stack(
                      children: [
                        for (final z in zones)
                          PositionedDirectional(
                            start: x(z.startMinute),
                            width: x(z.endMinute) - x(z.startMinute),
                            top: 0,
                            bottom: 0,
                            child: TfEnergyBand(
                              level: tfEnergyLevel(z.level),
                              label: energyLevelName(l10n, z.level),
                              semanticLabel: zoneSemantics(l10n, z),
                              current: z.contains(nowMinute),
                              showLabel: false,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: TfSpacing.s2),
              ExcludeSemantics(
                child: SizedBox(
                  height: 20,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final h in const [0, 6, 12, 18, 24])
                        PositionedDirectional(
                          start: (x(h * 60) - (h == 24 ? 40 : 0))
                              .clamp(0.0, w - 40)
                              .toDouble(),
                          width: 40,
                          child: Text(
                            l10n.calHour(clockTime(h * 60)),
                            textAlign:
                                h == 24 ? TextAlign.end : TextAlign.start,
                            maxLines: 1,
                            softWrap: false,
                            style: style,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One zone: its level, its start and end, and a remove button.
class _ZoneRow extends StatelessWidget {
  const _ZoneRow({
    super.key,
    required this.zone,
    required this.onChange,
    required this.onRemove,
  });

  final EnergyZone zone;
  final ValueChanged<EnergyZone> onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final range = zoneRange(l10n, zone);

    final level = TfSegmentedControl<EnergyLevel>(
      semanticLabel: l10n.energyLevelField(range),
      value: zone.level,
      onChanged: (v) => onChange(zone.copyWith(level: v)),
      segments: [
        for (final l in EnergyLevel.values)
          TfSegment(value: l, label: energyLevelShort(l10n, l)),
      ],
    );
    Widget time({
      required Key fieldKey,
      required String label,
      required int value,
      required ValueChanged<int> onPicked,
    }) =>
        TfFormField(
          label: label,
          reserveErrorSpace: false,
          child: TfTimeField(
            key: fieldKey,
            value: value >= minutesPerDay ? 0 : value,
            // 24:00 cannot be typed as a time of day; an end at midnight is
            // shown as 12:00 AM and kept until the person picks another time.
            onChanged: (v) {
              if (v != null) onPicked(v);
            },
            labels: timePickerLabels(context),
            semanticLabel: l10n.energyFieldLabel(label, range),
            stepMinutes: 15,
            reserveErrorSpace: false,
          ),
        );

    final start = time(
      fieldKey: ValueKey('energy-start-${zone.id}'),
      label: l10n.energyStart,
      value: zone.startMinute,
      onPicked: (v) => onChange(zone.copyWith(startMinute: v)),
    );
    final end = time(
      fieldKey: ValueKey('energy-end-${zone.id}'),
      label: l10n.energyEnd,
      value: zone.endMinute,
      onPicked: (v) =>
          onChange(zone.copyWith(endMinute: v == 0 ? minutesPerDay : v)),
    );
    final remove = TfIconButton(
      icon: TfIcons.delete,
      semanticLabel: l10n.energyRemove(range),
      onPressed: onRemove,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s4),
        child: LayoutBuilder(
          builder: (context, box) {
            // The level control needs a bounded width; below this the three
            // fields stack, which also keeps 2x text from squeezing them.
            final narrow = box.maxWidth < 640;
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  level,
                  const SizedBox(height: TfSpacing.s3),
                  start,
                  const SizedBox(height: TfSpacing.s3),
                  end,
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: remove,
                  ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(width: 260, child: level),
                const SizedBox(width: TfSpacing.s4),
                Expanded(child: start),
                const SizedBox(width: TfSpacing.s3),
                Expanded(child: end),
                const SizedBox(width: TfSpacing.s2),
                remove,
              ],
            );
          },
        ),
      ),
    );
  }
}
