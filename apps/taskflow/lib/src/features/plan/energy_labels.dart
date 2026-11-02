/// Text and mapping of energy zones, shared by the editor (S-88) and the
/// daily plan's overlay.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart';

/// "Peak energy", "Good energy", "Low energy".
String energyLevelName(AppLocalizations l10n, EnergyLevel level) =>
    switch (level) {
      EnergyLevel.peak => l10n.energyLevelPeak,
      EnergyLevel.good => l10n.energyLevelGood,
      EnergyLevel.low => l10n.energyLevelLow,
    };

/// The short level name used on a segmented control.
String energyLevelShort(AppLocalizations l10n, EnergyLevel level) =>
    switch (level) {
      EnergyLevel.peak => l10n.energyShortPeak,
      EnergyLevel.good => l10n.energyShortGood,
      EnergyLevel.low => l10n.energyShortLow,
    };

TfEnergyLevel tfEnergyLevel(EnergyLevel level) => switch (level) {
      EnergyLevel.peak => TfEnergyLevel.peak,
      EnergyLevel.good => TfEnergyLevel.good,
      EnergyLevel.low => TfEnergyLevel.low,
    };

/// "6:00 AM to 12:00 PM".
String zoneRange(AppLocalizations l10n, EnergyZone zone) =>
    rangeText(l10n, zone.startMinute, zone.endMinute);

/// "Peak energy, 6:00 AM to 12:00 PM": what a screen reader says for a zone.
String zoneSemantics(AppLocalizations l10n, EnergyZone zone) =>
    l10n.energyZoneSemantics(
      energyLevelName(l10n, zone.level),
      zoneRange(l10n, zone),
    );

/// [zones] as bands behind a time grid. The zone [nowMinute] is in (if any)
/// is marked current.
List<TfTimeGridZone> gridZones(
  BuildContext context,
  List<EnergyZone> zones, {
  int? nowMinute,
}) {
  final l10n = context.l10n;
  return [
    for (final z in zones)
      TfTimeGridZone(
        startMinute: z.startMinute,
        endMinute: z.endMinute,
        level: tfEnergyLevel(z.level),
        label: energyLevelName(l10n, z.level),
        semanticLabel: zoneSemantics(l10n, z),
        current: nowMinute != null && z.contains(nowMinute),
      ),
  ];
}
