/// The seam between the shell's Search control and the command palette.
///
/// The shell (desktop search field, Ctrl+K, Android search button) calls
/// [launchCommandPalette] and never knows what opens. On desktop the real
/// launcher shows the palette as a centred overlay; on Android it pushes the
/// full screen search route, because a floating palette does not suit a phone
/// (spec S-83, 03 section 3). Tests replace [commandPaletteLauncherProvider]
/// with a fake to see what was asked.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../router/app_routes.dart';
import 'command_palette.dart';

/// What the caller knows when it opens the palette.
@immutable
final class PaletteRequest {
  const PaletteRequest({this.asSheet = false, this.initialQuery = ''});

  /// The full-screen search route (Android) instead of a centred overlay
  /// (desktop).
  final bool asSheet;

  /// Text to start with, for "search for this tag" style entry points.
  final String initialQuery;
}

/// Opens the command palette.
abstract interface class CommandPaletteLauncher {
  /// Resolves when the palette closes.
  Future<void> open(BuildContext context, PaletteRequest request);
}

/// The real palette: an overlay on desktop, the search route on Android.
final class RealCommandPaletteLauncher implements CommandPaletteLauncher {
  const RealCommandPaletteLauncher();

  @override
  Future<void> open(BuildContext context, PaletteRequest request) async {
    if (request.asSheet) {
      await SearchRoute(request.initialQuery).push<void>(context);
      return;
    }
    final choice = await showCommandPalette(
      context,
      initialQuery: request.initialQuery,
    );
    if (choice != null && context.mounted) {
      await runPaletteChoice(context, choice);
    }
  }
}

/// The active launcher. Override to replace it.
final commandPaletteLauncherProvider = Provider<CommandPaletteLauncher>(
  (ref) => const RealCommandPaletteLauncher(),
);

/// What the shells and shortcuts call.
Future<void> launchCommandPalette(
  BuildContext context,
  WidgetRef ref, {
  required bool asSheet,
  String initialQuery = '',
}) =>
    ref.read(commandPaletteLauncherProvider).open(
          context,
          PaletteRequest(asSheet: asSheet, initialQuery: initialQuery),
        );
