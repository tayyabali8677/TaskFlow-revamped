/// The full results screen (S-83 route `/search?q=`): the Android search
/// screen and the desktop "Show more results" page. The same content as the
/// overlay, with every fetched result listed and a back button.
///
/// A choice that navigates replaces this screen (`go`); a command or Create
/// task closes it first so what it opens (quick capture) sits over the page
/// the user came from, not over search.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import 'command_palette.dart';
import 'palette_choice.dart';
import 'palette_view.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(destinationPath(TfDestination.today));
    }
  }

  Future<void> _choose(BuildContext context, PaletteChoice choice) async {
    // The root navigator's context outlives this route.
    final root = Navigator.of(context, rootNavigator: true).context;
    if (choice is RunCommand && context.canPop()) context.pop();
    await runPaletteChoice(choice is RunCommand ? root : context, choice);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Semantics(
          label: l10n.paletteScreenTitle,
          scopesRoute: true,
          explicitChildNodes: true,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: PaletteView(
                full: true,
                initialQuery: initialQuery,
                leading: TfIconButton(
                  icon: TfIcons.back,
                  semanticLabel: l10n.paletteBack,
                  tooltip: l10n.paletteBack,
                  onPressed: () => _close(context),
                ),
                onClose: () => _close(context),
                onChoice: (choice) => _choose(context, choice),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
