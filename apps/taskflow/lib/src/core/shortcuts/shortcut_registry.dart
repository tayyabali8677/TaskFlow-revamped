/// Every keyboard shortcut the app registers, in one place.
///
/// The handlers (the app-wide layer in `app_shortcuts.dart`, the task list,
/// the detail panel, the forms and the editors) ask this registry whether an
/// event is theirs ([ShortcutSpec.matches]); they do not compare keys on their
/// own. The Keyboard shortcuts reference (S-94) and Help (S-93) are generated
/// from [AppShortcutRegistry.all], so a shortcut that works is a shortcut that is
/// listed, and a listed shortcut is one a handler really reads. Two tests hold
/// that line: every entry is shown in the reference, and every source file that
/// reads keys appears here (`shortcut_registry_test.dart`).
///
/// **Customising a binding** is a documented expansion point and is not built:
/// a later change can swap the [ShortcutSpec.chords] of an entry from stored
/// preferences without touching a handler.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show SingleActivator;
import 'package:flutter/services.dart';

/// Where a shortcut applies; the reference groups by this.
enum ShortcutContext { global, list, editor, timer }

/// One key combination. [command] is Ctrl on Windows, Linux and Android and
/// Cmd on macOS; a handler treats either as the same chord, as the app always
/// has.
@immutable
final class KeyChord {
  const KeyChord(
    this.key, {
    this.command = false,
    this.shift = false,
    this.alt = false,
  });

  final LogicalKeyboardKey key;
  final bool command;
  final bool shift;
  final bool alt;

  /// Whether the pressed [key] with the given modifiers is this chord.
  /// [anyShift] ignores Shift, for keys whose Shift variant extends what the
  /// plain key does (selecting a range while moving).
  bool matches(
    LogicalKeyboardKey pressed, {
    required bool command,
    required bool shift,
    required bool alt,
    bool anyShift = false,
  }) =>
      pressed == key &&
      command == this.command &&
      alt == this.alt &&
      (anyShift || shift == this.shift);
}

/// A named shortcut: what it does, where, and the chords that trigger it.
@immutable
final class ShortcutSpec {
  const ShortcutSpec({
    required this.id,
    required this.context,
    required this.chords,
    required this.handlers,
    this.keyLabel,
  });

  /// Stable name, also the key the reference uses to find its description.
  final String id;
  final ShortcutContext context;

  /// Alternatives: any one of these triggers the shortcut.
  final List<KeyChord> chords;

  /// How the keys read in the reference when a list of chords would be noise
  /// (the ten digits shown as `0-9`). Only characters that need no
  /// translation belong here; null shows the chords.
  final String? keyLabel;

  /// The source files (relative to `lib/`) that act on this shortcut. The
  /// registry test checks each one exists and refers to the registry.
  final List<String> handlers;

  /// Whether [event] is one of this shortcut's chords. Reads the modifiers
  /// from the hardware keyboard, the way every handler already did.
  bool matches(KeyEvent event, {bool anyShift = false}) {
    final kb = HardwareKeyboard.instance;
    final command = kb.isControlPressed || kb.isMetaPressed;
    for (final chord in chords) {
      if (chord.matches(
        event.logicalKey,
        command: command,
        shift: kb.isShiftPressed,
        alt: kb.isAltPressed,
        anyShift: anyShift,
      )) {
        return true;
      }
    }
    return false;
  }

  /// Whether any chord uses [key], whatever the modifiers. For handlers whose
  /// modifier rules are their own (a field that is typing, a held Shift).
  bool usesKey(LogicalKeyboardKey key) => chords.any((c) => c.key == key);

  /// `SingleActivator`s for `CallbackShortcuts`, with Cmd as well as Ctrl when
  /// the chord is a command chord.
  List<SingleActivator> get activators => [
        for (final c in chords)
          if (c.command) ...[
            SingleActivator(c.key, control: true, shift: c.shift, alt: c.alt),
            SingleActivator(c.key, meta: true, shift: c.shift, alt: c.alt),
          ] else
            SingleActivator(c.key, shift: c.shift, alt: c.alt),
      ];
}

/// The shortcuts. Order within a context is the order the reference shows.
abstract final class AppShortcutRegistry {
  static const _appShortcuts = 'core/shortcuts/app_shortcuts.dart';
  static const _taskList = 'features/tasks/task_list_view.dart';
  static const _detailPanel = 'features/tasks/detail/task_detail_panel.dart';
  static const _detailScreen = 'features/tasks/task_detail_screen.dart';
  static const _taskForm = 'features/tasks/form/task_form.dart';
  static const _board = 'features/tasks/board/board_view.dart';
  static const _table = 'features/tasks/table/table_view.dart';
  static const _gallery = 'features/tasks/gallery/gallery_view.dart';
  static const _noteEditor = 'features/notes/editor/note_editor_view.dart';
  static const _txForm =
      'features/finance/transaction_form/transaction_form.dart';
  static const _keypad = 'features/finance/transaction_form/amount_keypad.dart';
  static const _receipts = 'features/finance/receipts/receipt_viewer.dart';
  static const _palette = 'features/search/palette_view.dart';
  static const _inbox = 'features/inbox/inbox_screen.dart';
  static const _ritual = 'features/ritual/step_scaffold.dart';
  static const _quickCapture = 'features/capture/quick_capture.dart';
  static const _tags = 'features/tags/tags_screen.dart';
  static const _gantt = 'features/tasks/timeline/gantt_chart.dart';
  static const _whiteboard = 'features/whiteboard/whiteboard_panel.dart';

  // ─── Global ───────────────────────────────────────────────────────────
  static const palette = ShortcutSpec(
    id: 'palette',
    context: ShortcutContext.global,
    chords: [KeyChord(LogicalKeyboardKey.keyK, command: true)],
    handlers: [_appShortcuts],
  );
  static const capture = ShortcutSpec(
    id: 'capture',
    context: ShortcutContext.global,
    chords: [KeyChord(LogicalKeyboardKey.keyN, command: true)],
    handlers: [_appShortcuts],
  );
  static const undo = ShortcutSpec(
    id: 'undo',
    context: ShortcutContext.global,
    chords: [KeyChord(LogicalKeyboardKey.keyZ, command: true)],
    handlers: [_appShortcuts],
  );
  static const shortcutsHelp = ShortcutSpec(
    id: 'shortcutsHelp',
    context: ShortcutContext.global,
    chords: [KeyChord(LogicalKeyboardKey.slash, command: true)],
    handlers: [_appShortcuts],
  );
  static const escape = ShortcutSpec(
    id: 'escape',
    context: ShortcutContext.global,
    chords: [KeyChord(LogicalKeyboardKey.escape)],
    handlers: [
      _appShortcuts,
      _board,
      _table,
      _detailPanel,
      _receipts,
      _palette,
      _tags,
    ],
  );

  static const paletteMove = ShortcutSpec(
    id: 'paletteMove',
    context: ShortcutContext.global,
    chords: [
      KeyChord(LogicalKeyboardKey.arrowDown),
      KeyChord(LogicalKeyboardKey.arrowUp),
    ],
    handlers: [_palette],
  );
  static const paletteFilter = ShortcutSpec(
    id: 'paletteFilter',
    context: ShortcutContext.global,
    chords: [
      KeyChord(LogicalKeyboardKey.tab),
      KeyChord(LogicalKeyboardKey.tab, shift: true),
    ],
    handlers: [_palette],
  );
  static const paletteOpen = ShortcutSpec(
    id: 'paletteOpen',
    context: ShortcutContext.global,
    chords: [
      KeyChord(LogicalKeyboardKey.enter),
      KeyChord(LogicalKeyboardKey.numpadEnter),
    ],
    handlers: [_palette],
  );
  static const paletteComplete = ShortcutSpec(
    id: 'paletteComplete',
    context: ShortcutContext.global,
    chords: [KeyChord(LogicalKeyboardKey.enter, command: true)],
    handlers: [_palette],
  );

  // ─── Lists ────────────────────────────────────────────────────────────
  static const listNext = ShortcutSpec(
    id: 'listNext',
    context: ShortcutContext.list,
    chords: [
      KeyChord(LogicalKeyboardKey.arrowDown),
      KeyChord(LogicalKeyboardKey.keyJ),
    ],
    handlers: [_taskList],
  );
  static const listPrevious = ShortcutSpec(
    id: 'listPrevious',
    context: ShortcutContext.list,
    chords: [
      KeyChord(LogicalKeyboardKey.arrowUp),
      KeyChord(LogicalKeyboardKey.keyK),
    ],
    handlers: [_taskList],
  );
  static const listExtend = ShortcutSpec(
    id: 'listExtend',
    context: ShortcutContext.list,
    chords: [
      KeyChord(LogicalKeyboardKey.arrowDown, shift: true),
      KeyChord(LogicalKeyboardKey.arrowUp, shift: true),
      KeyChord(LogicalKeyboardKey.keyJ, shift: true),
      KeyChord(LogicalKeyboardKey.keyK, shift: true),
    ],
    handlers: [_taskList],
  );
  static const listFirst = ShortcutSpec(
    id: 'listFirst',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.home)],
    handlers: [_taskList],
  );
  static const listLast = ShortcutSpec(
    id: 'listLast',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.end)],
    handlers: [_taskList],
  );
  static const listToggle = ShortcutSpec(
    id: 'listToggle',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyX)],
    handlers: [_taskList, _board, _gallery],
  );
  static const listSelectAll = ShortcutSpec(
    id: 'listSelectAll',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyA, command: true)],
    handlers: [_taskList],
  );
  static const listReorder = ShortcutSpec(
    id: 'listReorder',
    context: ShortcutContext.list,
    chords: [
      KeyChord(LogicalKeyboardKey.arrowUp, alt: true),
      KeyChord(LogicalKeyboardKey.arrowDown, alt: true),
    ],
    handlers: [_taskList],
  );
  static const listDelete = ShortcutSpec(
    id: 'listDelete',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.delete)],
    handlers: [_taskList],
  );
  static const detailEdit = ShortcutSpec(
    id: 'detailEdit',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyE)],
    handlers: [_detailPanel],
  );
  static const detailComplete = ShortcutSpec(
    id: 'detailComplete',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.space)],
    handlers: [_detailPanel],
  );
  static const detailResize = ShortcutSpec(
    id: 'detailResize',
    context: ShortcutContext.list,
    chords: [
      KeyChord(LogicalKeyboardKey.arrowLeft),
      KeyChord(LogicalKeyboardKey.arrowRight),
      KeyChord(LogicalKeyboardKey.home),
      KeyChord(LogicalKeyboardKey.end),
    ],
    handlers: [_detailScreen],
  );
  static const ganttBar = ShortcutSpec(
    id: 'ganttBar',
    context: ShortcutContext.list,
    chords: [
      KeyChord(LogicalKeyboardKey.arrowLeft),
      KeyChord(LogicalKeyboardKey.arrowRight),
      KeyChord(LogicalKeyboardKey.arrowLeft, alt: true),
      KeyChord(LogicalKeyboardKey.arrowRight, alt: true),
      KeyChord(LogicalKeyboardKey.arrowLeft, shift: true),
      KeyChord(LogicalKeyboardKey.arrowRight, shift: true),
    ],
    handlers: [_gantt],
  );
  static const whiteboardUndo = ShortcutSpec(
    id: 'whiteboardUndo',
    context: ShortcutContext.editor,
    chords: [KeyChord(LogicalKeyboardKey.keyZ, command: true)],
    handlers: [_whiteboard],
  );
  static const whiteboardRedo = ShortcutSpec(
    id: 'whiteboardRedo',
    context: ShortcutContext.editor,
    chords: [
      KeyChord(LogicalKeyboardKey.keyY, command: true),
      KeyChord(LogicalKeyboardKey.keyZ, command: true, shift: true),
    ],
    handlers: [_whiteboard],
  );
  static const whiteboardDuplicate = ShortcutSpec(
    id: 'whiteboardDuplicate',
    context: ShortcutContext.editor,
    chords: [KeyChord(LogicalKeyboardKey.keyD, command: true)],
    handlers: [_whiteboard],
  );
  static const receiptStep = ShortcutSpec(
    id: 'receiptStep',
    context: ShortcutContext.list,
    chords: [
      KeyChord(LogicalKeyboardKey.arrowLeft),
      KeyChord(LogicalKeyboardKey.arrowRight),
    ],
    handlers: [_receipts],
  );

  static const inboxToday = ShortcutSpec(
    id: 'inboxToday',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyT)],
    handlers: [_inbox],
  );
  static const inboxTomorrow = ShortcutSpec(
    id: 'inboxTomorrow',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyM)],
    handlers: [_inbox],
  );
  static const inboxDate = ShortcutSpec(
    id: 'inboxDate',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyD)],
    handlers: [_inbox],
  );
  static const inboxProject = ShortcutSpec(
    id: 'inboxProject',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyP)],
    handlers: [_inbox],
  );
  static const inboxPriority = ShortcutSpec(
    id: 'inboxPriority',
    context: ShortcutContext.list,
    keyLabel: '1-5',
    chords: [
      KeyChord(LogicalKeyboardKey.digit1),
      KeyChord(LogicalKeyboardKey.digit2),
      KeyChord(LogicalKeyboardKey.digit3),
      KeyChord(LogicalKeyboardKey.digit4),
      KeyChord(LogicalKeyboardKey.digit5),
    ],
    handlers: [_inbox],
  );
  static const inboxSomeday = ShortcutSpec(
    id: 'inboxSomeday',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyS)],
    handlers: [_inbox],
  );
  static const inboxComplete = ShortcutSpec(
    id: 'inboxComplete',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyC)],
    handlers: [_inbox],
  );
  static const inboxOpen = ShortcutSpec(
    id: 'inboxOpen',
    context: ShortcutContext.list,
    chords: [KeyChord(LogicalKeyboardKey.keyO)],
    handlers: [_inbox],
  );
  static const inboxSort = ShortcutSpec(
    id: 'inboxSort',
    context: ShortcutContext.list,
    chords: [
      KeyChord(LogicalKeyboardKey.enter),
      KeyChord(LogicalKeyboardKey.numpadEnter),
    ],
    handlers: [_inbox],
  );

  // ─── Editors and forms ────────────────────────────────────────────────
  static const formSave = ShortcutSpec(
    id: 'formSave',
    context: ShortcutContext.editor,
    chords: [KeyChord(LogicalKeyboardKey.enter, command: true)],
    handlers: [_taskForm, _txForm, _quickCapture],
  );
  static const noteLink = ShortcutSpec(
    id: 'noteLink',
    context: ShortcutContext.editor,
    chords: [KeyChord(LogicalKeyboardKey.keyK, command: true)],
    handlers: [_noteEditor],
  );
  static const noteSave = ShortcutSpec(
    id: 'noteSave',
    context: ShortcutContext.editor,
    chords: [KeyChord(LogicalKeyboardKey.keyS, command: true)],
    handlers: [_noteEditor],
  );
  static const ritualStep = ShortcutSpec(
    id: 'ritualStep',
    context: ShortcutContext.editor,
    chords: [
      KeyChord(LogicalKeyboardKey.arrowLeft, alt: true),
      KeyChord(LogicalKeyboardKey.arrowRight, alt: true),
    ],
    handlers: [_ritual],
  );
  static const keypadDigits = ShortcutSpec(
    id: 'keypadDigits',
    context: ShortcutContext.editor,
    keyLabel: '0-9',
    chords: [
      KeyChord(LogicalKeyboardKey.digit0),
      KeyChord(LogicalKeyboardKey.digit1),
      KeyChord(LogicalKeyboardKey.digit2),
      KeyChord(LogicalKeyboardKey.digit3),
      KeyChord(LogicalKeyboardKey.digit4),
      KeyChord(LogicalKeyboardKey.digit5),
      KeyChord(LogicalKeyboardKey.digit6),
      KeyChord(LogicalKeyboardKey.digit7),
      KeyChord(LogicalKeyboardKey.digit8),
      KeyChord(LogicalKeyboardKey.digit9),
      KeyChord(LogicalKeyboardKey.numpad0),
      KeyChord(LogicalKeyboardKey.numpad1),
      KeyChord(LogicalKeyboardKey.numpad2),
      KeyChord(LogicalKeyboardKey.numpad3),
      KeyChord(LogicalKeyboardKey.numpad4),
      KeyChord(LogicalKeyboardKey.numpad5),
      KeyChord(LogicalKeyboardKey.numpad6),
      KeyChord(LogicalKeyboardKey.numpad7),
      KeyChord(LogicalKeyboardKey.numpad8),
      KeyChord(LogicalKeyboardKey.numpad9),
    ],
    handlers: [_keypad],
  );
  static const keypadDecimal = ShortcutSpec(
    id: 'keypadDecimal',
    context: ShortcutContext.editor,
    keyLabel: '.',
    chords: [
      KeyChord(LogicalKeyboardKey.period),
      KeyChord(LogicalKeyboardKey.numpadDecimal),
    ],
    handlers: [_keypad],
  );
  static const keypadBackspace = ShortcutSpec(
    id: 'keypadBackspace',
    context: ShortcutContext.editor,
    chords: [KeyChord(LogicalKeyboardKey.backspace)],
    handlers: [_keypad],
  );
  static const keypadClear = ShortcutSpec(
    id: 'keypadClear',
    context: ShortcutContext.editor,
    chords: [KeyChord(LogicalKeyboardKey.delete)],
    handlers: [_keypad],
  );

  // ─── Timer ────────────────────────────────────────────────────────────
  // None yet: the Focus timer has no keyboard shortcuts, and a context with
  // nothing in it is not shown. An entry added here appears by itself.

  /// Every registered shortcut.
  static const List<ShortcutSpec> all = [
    palette,
    capture,
    undo,
    shortcutsHelp,
    escape,
    paletteMove,
    paletteFilter,
    paletteOpen,
    paletteComplete,
    listNext,
    listPrevious,
    listExtend,
    listFirst,
    listLast,
    listToggle,
    listSelectAll,
    listReorder,
    listDelete,
    detailEdit,
    detailComplete,
    detailResize,
    receiptStep,
    ganttBar,
    whiteboardUndo,
    whiteboardRedo,
    whiteboardDuplicate,
    inboxToday,
    inboxTomorrow,
    inboxDate,
    inboxProject,
    inboxPriority,
    inboxSomeday,
    inboxComplete,
    inboxOpen,
    inboxSort,
    formSave,
    noteLink,
    noteSave,
    ritualStep,
    keypadDigits,
    keypadDecimal,
    keypadBackspace,
    keypadClear,
  ];

  /// The shortcuts of one context, in registry order.
  static List<ShortcutSpec> of(ShortcutContext context) => [
        for (final s in all)
          if (s.context == context) s,
      ];
}
