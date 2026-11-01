/// Iconography, from `docs/design/TOKENS.md` section 18.
///
/// Material Symbols Rounded, variable font. §18.3's fill convention (outline
/// idle, filled active/selected) is exposed as [defaultWeight]/[activeWeight]
/// plus a fill flag each call site sets on `Icon(..., fill: ..., weight: ...)`
/// — this file does not wrap `Icon` itself, so every component stays free to
/// size and colour the icon its own way.
library;

import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'colors.dart';

/// The twelve shell destinations, per `00-STAGE-A-DECISIONS.md` section 2.2.
enum TfDestination {
  today,
  inbox,
  tasks,
  calendar,
  projects,
  habits,
  focus,
  notes,
  finance,
  analytics,
  automations,
  settings,
}

/// §18.2: the variable-font axes for default (outline) and active (filled).
abstract final class TfIcons {
  static const double defaultWeight = 400;
  static const double activeWeight = 500;
  static const double defaultFill = 0;
  static const double activeFill = 1;

  /// §18.4: sizes pulled from the sizing scale, not invented.
  static const double inline = 16;
  static const double dense = 20;
  static const double standard = 24;
  static const double feature = 32;

  /// §18.5, "the twelve destinations".
  static const Map<TfDestination, IconData> destination = {
    TfDestination.today: Symbols.today,
    TfDestination.inbox: Symbols.inbox,
    TfDestination.tasks: Symbols.task_alt,
    TfDestination.calendar: Symbols.calendar_month,
    TfDestination.projects: Symbols.folder,
    TfDestination.habits: Symbols.local_fire_department,
    TfDestination.focus: Symbols.center_focus_strong,
    TfDestination.notes: Symbols.edit_note,
    TfDestination.finance: Symbols.account_balance_wallet,
    TfDestination.analytics: Symbols.insights,
    TfDestination.automations: Symbols.bolt,
    TfDestination.settings: Symbols.settings,
  };

  /// §18.5, "common actions" used by the shells.
  static const IconData add = Symbols.add;
  static const IconData search = Symbols.search;
  static const IconData more = Symbols.more_horiz;

  /// §18.5, submenu indicator (added with the menu component, P1-T06).
  static const IconData chevronRight = Symbols.chevron_right;

  /// §18.5, sidebar collapse and expand.
  static const IconData collapseSidebar = Symbols.keyboard_double_arrow_left;
  static const IconData expandSidebar = Symbols.keyboard_double_arrow_right;

  /// §18.5, "status" — always filled, paired with `TfStatusTone`'s colour.
  static const Map<TfStatusTone, IconData> status = {
    TfStatusTone.completed: Symbols.check_circle,
    TfStatusTone.inProgress: Symbols.pending,
    TfStatusTone.pending: Symbols.schedule,
    TfStatusTone.notStarted: Symbols.radio_button_unchecked,
    TfStatusTone.onHold: Symbols.pause_circle,
    TfStatusTone.cancelled: Symbols.cancel,
  };

  /// §18.5, "priority" — always filled, shape carries the level so colour is
  /// never the only signal.
  static const Map<TfPriorityLevel, IconData> priority = {
    TfPriorityLevel.veryHigh: Symbols.keyboard_double_arrow_up,
    TfPriorityLevel.high: Symbols.keyboard_arrow_up,
    TfPriorityLevel.medium: Symbols.remove,
    TfPriorityLevel.low: Symbols.keyboard_arrow_down,
    TfPriorityLevel.veryLow: Symbols.keyboard_double_arrow_down,
  };
}
