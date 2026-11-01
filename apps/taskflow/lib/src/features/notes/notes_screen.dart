import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

import '../placeholder_screen.dart';

/// Placeholder for the notes destination; the real screen arrives in a later
/// phase.
class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderScreen(destination: TfDestination.notes);
}
