import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/gen/app_localizations.dart';

export '../../l10n/gen/app_localizations.dart';

/// `context.l10n`: the one way user-facing text reaches a widget.
extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// The localised label for a shell destination.
///
/// An exhaustive switch, so adding a [TfDestination] without a label is a
/// compile error rather than a blank sidebar item.
String destinationLabel(BuildContext context, TfDestination destination) {
  final l10n = context.l10n;
  return switch (destination) {
    TfDestination.today => l10n.destToday,
    TfDestination.inbox => l10n.destInbox,
    TfDestination.tasks => l10n.destTasks,
    TfDestination.calendar => l10n.destCalendar,
    TfDestination.projects => l10n.destProjects,
    TfDestination.habits => l10n.destHabits,
    TfDestination.focus => l10n.destFocus,
    TfDestination.notes => l10n.destNotes,
    TfDestination.finance => l10n.destFinance,
    TfDestination.analytics => l10n.destAnalytics,
    TfDestination.automations => l10n.destAutomations,
    TfDestination.settings => l10n.destSettings,
  };
}

/// The strings in the device's language, for text made outside any widget tree
/// (a notification). Falls back to English.
AppLocalizations deviceL10n() {
  try {
    return lookupAppLocalizations(PlatformDispatcher.instance.locale);
  } on Object {
    return lookupAppLocalizations(const Locale('en'));
  }
}
