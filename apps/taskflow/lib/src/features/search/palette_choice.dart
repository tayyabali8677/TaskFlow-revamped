/// What the user chose in the palette, handed to whoever opened it. The
/// palette closes first, then the choice runs from the opener's context, so a
/// command that opens another overlay (quick capture) does not stack on it.
library;

import 'package:tf_domain/tf_domain.dart';

sealed class PaletteChoice {
  const PaletteChoice();
}

/// Open a task, project, area, tag or settings entry.
final class OpenResult extends PaletteChoice {
  const OpenResult(this.result);
  final SearchResult result;
}

/// Run the command with [commandId].
final class RunCommand extends PaletteChoice {
  const RunCommand(this.commandId);
  final String commandId;
}

/// Open the full results screen for [query].
final class ShowAllResults extends PaletteChoice {
  const ShowAllResults(this.query);
  final String query;
}
