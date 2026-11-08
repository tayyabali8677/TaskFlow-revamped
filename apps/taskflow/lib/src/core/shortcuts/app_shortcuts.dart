/// App-wide keyboard shortcuts.
///
///  * **Ctrl/Cmd+K**: command palette. **Ctrl/Cmd+N**: quick capture. Both are
///    in-app only (decision D5: no OS-global hotkey) and do nothing while a
///    modal is already open.
///  * **Ctrl/Cmd+Z**: undo the newest action, only when focus is not in a text
///    field (the field's own undo wins) and the action has not expired.
///  * **Ctrl/Cmd+/**: the keyboard shortcut reference (S-94).
///  * **Escape**: closes the topmost overlay that did not handle it itself,
///    otherwise clears a list selection.
///
/// What each key does is decided by `AppShortcutRegistry`, which this layer and
/// every other handler read, so the reference lists exactly what works.
///
/// The layer is a `Focus` that grabs focus at start-up and sits above the
/// navigator, so the shortcuts work from a cold start, before the user has
/// clicked anything, and from any page; they are not tied to focus being
/// inside the shell. Keys a focused widget handles never reach it.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../features/capture/capture_launcher.dart';
import '../../features/search/command_palette_launcher.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../../features/settings/shortcuts/shortcuts_reference.dart';
import '../selection/selection_controller.dart';
import 'shortcut_registry.dart';
import '../undo/undo_service.dart';

class AppShortcuts extends ConsumerStatefulWidget {
  const AppShortcuts({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppShortcuts> createState() => _AppShortcutsState();
}

class _AppShortcutsState extends ConsumerState<AppShortcuts> {
  /// A context below the root navigator (its overlay), from which dialogs,
  /// sheets, toasts and localisations all resolve. Null before the first
  /// route is built.
  BuildContext? get _overlayContext =>
      ref.read(appNavigatorKeyProvider).currentState?.overlay?.context;

  static bool _inTextField() {
    final context = FocusManager.instance.primaryFocus?.context;
    return context?.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final context = _overlayContext;
    if (context == null) return KeyEventResult.ignored;
    if (AppShortcutRegistry.palette.matches(event) ||
        AppShortcutRegistry.capture.matches(event) ||
        AppShortcutRegistry.shortcutsHelp.matches(event)) {
      if (!tfModalIsOpen(context)) {
        if (AppShortcutRegistry.palette.matches(event)) {
          unawaited(_palette(context));
        } else if (AppShortcutRegistry.capture.matches(event)) {
          unawaited(_capture(context));
        } else {
          unawaited(showShortcutsReference(context));
        }
      }
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.undo.matches(event)) {
      if (_inTextField()) return KeyEventResult.ignored;
      final service = ref.read(undoServiceProvider);
      // Nothing to undo (or only expired actions): let the key pass.
      if (!service.canUndo) return KeyEventResult.ignored;
      unawaited(_undo(context, service));
      return KeyEventResult.handled;
    }

    if (AppShortcutRegistry.escape.matches(event)) {
      return _escape(context);
    }
    return KeyEventResult.ignored;
  }

  Future<void> _palette(BuildContext context) => launchCommandPalette(
        context,
        ref,
        asSheet: ref.read(platformKindProvider) == TfPlatformKind.android,
      );

  Future<void> _capture(BuildContext context) => launchCapture(
        context,
        ref,
        asSheet: ref.read(platformKindProvider) == TfPlatformKind.android,
      );

  Future<void> _undo(BuildContext context, UndoService service) async {
    final scope = TfOverlayScope.maybeOf(context);
    final l10n = context.l10n;
    final result = await service.undoLast();
    if (scope != null) {
      showUndoResult(scope, l10n, result, confirmDone: true);
    }
  }

  KeyEventResult _escape(BuildContext context) {
    final navigator = Navigator.of(context);
    // Peek at the top route without popping it.
    Route<dynamic>? top;
    navigator.popUntil((route) {
      top = route;
      return true;
    });
    if (top is PopupRoute) {
      // An overlay that was not focused enough to hear Escape itself. maybePop
      // respects unsaved-change guards.
      unawaited(navigator.maybePop());
      return KeyEventResult.handled;
    }
    if (ref.read(selectionRegistryProvider).clearAny()) {
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Focus(
        autofocus: true,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: widget.child,
      );
}
