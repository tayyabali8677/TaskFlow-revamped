/// The seam between the shell's Search control and the command palette.
///
/// The shell (desktop search field, Ctrl+K, Android search button) calls
/// [launchCommandPalette]; P1-T22 replaces [commandPaletteLauncherProvider]
/// with the real palette. Like capture it is an overlay, not a route: a
/// centred dialog on desktop and a full-screen sheet on Android (03 section 3).
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// What the caller knows when it opens the palette.
@immutable
final class PaletteRequest {
  const PaletteRequest({this.asSheet = false, this.initialQuery = ''});

  /// Full-height sheet (Android) instead of a centred dialog (desktop).
  final bool asSheet;

  /// Text to start with, for "search for this tag" style entry points.
  final String initialQuery;
}

/// Opens the command palette.
abstract interface class CommandPaletteLauncher {
  /// Resolves when the palette closes.
  Future<void> open(BuildContext context, PaletteRequest request);
}

/// Says the palette is not built yet. The search control is never dead.
final class PlaceholderCommandPaletteLauncher
    implements CommandPaletteLauncher {
  const PlaceholderCommandPaletteLauncher();

  @override
  Future<void> open(BuildContext context, PaletteRequest request) {
    final l10n = context.l10n;
    if (request.asSheet) {
      return showTfSheet<void>(
        context,
        title: l10n.searchPaletteTitle,
        dismissLabel: l10n.commonClose,
        builder: (context) => Padding(
          padding: const EdgeInsets.all(TfSpacing.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.searchPaletteBody,
                  style: DefaultTextStyle.of(context).style),
              const SizedBox(height: TfSpacing.s5),
              Align(
                alignment: Alignment.centerRight,
                child: TfButton.secondary(
                  label: l10n.commonClose,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return showTfDialog<void>(
      context,
      barrierDismissible: true,
      barrierLabel: l10n.commonClose,
      builder: (context) => TfDialog(
        title: l10n.searchPaletteTitle,
        message: l10n.searchPaletteBody,
        actions: [
          TfButton.secondary(
            label: l10n.commonClose,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// The active launcher. Override to replace the placeholder.
final commandPaletteLauncherProvider = Provider<CommandPaletteLauncher>(
  (ref) => const PlaceholderCommandPaletteLauncher(),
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
