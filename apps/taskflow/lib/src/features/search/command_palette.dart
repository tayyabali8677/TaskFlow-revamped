/// The command palette overlay (S-83) and what happens after a choice.
///
/// Desktop: a centred panel near the top of the window, opened by Ctrl+K or
/// the search field of the top bar. It is a modal, so only one is ever open and
/// Ctrl+K inside it does nothing. Escape closes it; the choice runs once it is
/// gone, from the context that opened it.
///
/// Android: not an overlay. [CommandPaletteLauncherImpl] pushes the full
/// screen search route instead (see `search_screen.dart`).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'palette_choice.dart';
import 'palette_commands.dart';
import 'palette_view.dart';
import 'search_registry.dart';

/// Opens the palette as a centred overlay and resolves with the user's choice,
/// or null when it was dismissed.
Future<PaletteChoice?> showCommandPalette(
  BuildContext context, {
  String initialQuery = '',
}) {
  final l10n = context.l10n;
  return tfPushOverlay<PaletteChoice>(
    context,
    () => tfDialogRoute<PaletteChoice>(
      context,
      barrierDismissible: true,
      barrierLabel: l10n.commonClose,
      builder: (_) => _PaletteFrame(initialQuery: initialQuery),
    ),
    modal: true,
  );
}

class _PaletteFrame extends StatelessWidget {
  const _PaletteFrame({required this.initialQuery});

  final String initialQuery;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    final height = MediaQuery.sizeOf(context).height;
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          top: height > 600 ? 72 : TfSpacing.s5,
          start: TfSpacing.s5,
          end: TfSpacing.s5,
          bottom: TfSpacing.s5,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 680, maxHeight: height * 0.82),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: l10n.paletteTitle,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(TfRadius.xl),
                boxShadow: TfElevation.high,
              ),
              child: Material(
                color: c.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TfRadius.xl),
                  side: BorderSide(color: c.borderDivider),
                ),
                clipBehavior: Clip.antiAlias,
                child: PaletteView(
                  initialQuery: initialQuery,
                  onClose: () => Navigator.of(context).maybePop(),
                  onChoice: (choice) => Navigator.of(context).pop(choice),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Carries out [choice] from [context], which must still be mounted (the
/// opener's, not the palette's). Navigation goes through the router so the
/// result opens inside the shell with the right destination selected.
Future<void> runPaletteChoice(
  BuildContext context,
  PaletteChoice choice,
) async {
  final container = ProviderScope.containerOf(context);
  switch (choice) {
    case OpenResult(:final result):
      switch (result.kind) {
        case SearchKind.task:
          TaskDetailRoute(result.id).go(context);
        case SearchKind.project:
          ProjectDetailRoute(result.id).go(context);
        case SearchKind.area:
          AreasRoute(result.id).go(context);
        case SearchKind.tag:
          TasksRoute(tagId: result.id).go(context);
        case SearchKind.note:
          NoteDetailRoute(result.id).go(context);
        case SearchKind.setting:
          // A settings entry's id is the location it opens.
          context.go(result.id);
        case SearchKind.command:
          await runPaletteChoice(context, RunCommand(result.id));
      }
    case RunCommand(:final commandId):
      for (final command in allPaletteCommands(container, context.l10n)) {
        if (command.id == commandId) {
          await command.run(PaletteRun(context, container));
          return;
        }
      }
    case ShowAllResults(:final query):
      unawaited(SearchRoute(query).push<void>(context));
  }
}
