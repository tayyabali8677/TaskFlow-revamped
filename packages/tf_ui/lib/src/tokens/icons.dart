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

/// Material Symbols' `skip_next` with `matchTextDirection` on, so `Icon` flips
/// it in a right-to-left layout. The font marks arrows and chevrons itself but
/// not this one, and "skip" points along the reading direction like they do.
const IconData _skipNext = IconData(
  0xe044,
  fontFamily: 'MaterialSymbolsOutlined',
  fontPackage: 'material_symbols_icons',
  matchTextDirection: true,
);

/// §18.2: the variable-font axes for default (outline) and active (filled).
///
/// **Mirroring in right-to-left (P9-T04).** An icon that points along the
/// reading direction flips in Urdu and Arabic: `back`, `previous`, `next`,
/// `chevronRight` (disclosure and submenu), `skip` and the two sidebar icons.
/// An icon that is a symbol, an object or a vertical direction does not: check,
/// close, add, play, pause, up and down arrows, the calendar, the clock.
/// `Icon` does the flip when the `IconData` has `matchTextDirection` set, which
/// `test/foundation/rtl_test.dart` pins for every icon named here.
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

  /// §18.5, task metadata (added with the pickers, P1-T07).
  static const IconData dueDate = Symbols.event;
  static const IconData overdue = Symbols.event_busy;
  static const IconData dueDone = Symbols.event_available;
  static const IconData estimate = Symbols.timer;
  static const IconData recurring = Symbols.repeat;
  static const IconData reminder = Symbols.notifications;
  static const IconData subtask = Symbols.checklist;
  static const IconData tag = Symbols.label;
  static const IconData pin = Symbols.push_pin;
  static const IconData dragHandle = Symbols.drag_indicator;
  static const IconData previous = Symbols.chevron_left;
  static const IconData next = Symbols.chevron_right;
  static const IconData check = Symbols.check;
  static const IconData delete = Symbols.delete;
  static const IconData archive = Symbols.archive;
  static const IconData edit = Symbols.edit;

  /// Task list controls and the bulk bar (P1-T09, T14).
  static const IconData close = Symbols.close;
  static const IconData priorityFlag = Symbols.flag;
  static const IconData project = Symbols.folder;
  static const IconData tagOff = Symbols.label_off;
  static const IconData someday = Symbols.bedtime;
  static const IconData densityCompact = Symbols.density_small;
  static const IconData densityComfortable = Symbols.density_medium;

  /// §18.5, organisation screens (P1-T15..T17): reorder arrows, disclosure,
  /// back, lifecycle and merge.
  static const IconData arrowUp = Symbols.arrow_upward;
  static const IconData arrowDown = Symbols.arrow_downward;
  static const IconData back = Symbols.arrow_back;
  static const IconData expandMore = Symbols.expand_more;
  static const IconData pause = Symbols.pause_circle;
  static const IconData restore = Symbols.restore;
  static const IconData merge = Symbols.merge;
  static const IconData folderMove = Symbols.drive_file_move;
  static const IconData filter = Symbols.filter_list;

  /// Today's header actions on a phone, where they are icons: the day's note,
  /// the layout menu, and arranging the board.
  static const IconData dailyNote = Symbols.edit_note;
  static const IconData layout = Symbols.dashboard;
  static const IconData customise = Symbols.tune;

  /// §18.5, repeating tasks (P1-T18, T19): skip one occurrence, resume a
  /// paused rule.
  static const IconData skip = _skipNext;
  static const IconData resume = Symbols.play_circle;

  /// §18.5, time components (P3-T04): timer controls, the energy zone and a
  /// time of day. The first four are rows already in the canonical table.
  static const IconData timerStart = Symbols.play_arrow;
  static const IconData timerPause = Symbols.pause;
  static const IconData timerStop = Symbols.stop;
  static const IconData energy = Symbols.battery_charging_full;
  static const IconData timeOfDay = Symbols.schedule;

  /// §18.5, small-control glyphs used by list editors (added with the task
  /// form, P1-T11): remove a row, move a row up or down.
  static const IconData moveUp = Symbols.arrow_upward;
  static const IconData moveDown = Symbols.arrow_downward;

  /// §18.5, canvas controls (P7-T04): zoom out and fit to content.
  static const IconData zoomOut = Symbols.zoom_out;
  static const IconData zoomFit = Symbols.fit_screen;

  /// §18.5, sidebar collapse and expand.
  static const IconData collapseSidebar = Symbols.keyboard_double_arrow_left;
  static const IconData expandSidebar = Symbols.keyboard_double_arrow_right;

  /// §18.5, "Project icons": the curated set the icon picker offers, in
  /// display order. The key is stable and safe to store; every glyph is already
  /// a concept in the canonical map.
  static const Map<String, IconData> projectIcons = {
    'folder': Symbols.folder,
    'task_alt': Symbols.task_alt,
    'calendar_month': Symbols.calendar_month,
    'flag': Symbols.flag,
    'star': Symbols.star,
    'label': Symbols.label,
    'category': Symbols.category,
    'list_alt': Symbols.list_alt,
    'checklist': Symbols.checklist,
    'edit_note': Symbols.edit_note,
    'menu_book': Symbols.menu_book,
    'bolt': Symbols.bolt,
    'insights': Symbols.insights,
    'directions_run': Symbols.directions_run,
    'directions_walk': Symbols.directions_walk,
    'local_fire_department': Symbols.local_fire_department,
    'savings': Symbols.savings,
    'account_balance_wallet': Symbols.account_balance_wallet,
  };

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
