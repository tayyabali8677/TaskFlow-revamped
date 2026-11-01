import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../l10n/l10n.dart';

/// Content for a destination whose real screen has not been built yet.
///
/// Proves the shell and routing work end to end (app scaffold spec section 3)
/// and says nothing else: no tagline, no illustration, no invented features.
/// Scrollable so a narrow or short window never overflows.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.destination});

  final TfDestination destination;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      key: ValueKey(destination),
      padding: const EdgeInsets.all(TfSpacing.s6),
      children: [
        Text(
          destinationLabel(context, destination),
          style: theme.textTheme.headlineLarge,
        ),
        const SizedBox(height: TfSpacing.s4),
        Text(
          context.l10n.placeholderComingSoon,
          style: theme.textTheme.bodyLarge,
        ),
      ],
    );
  }
}

/// Content for a route that is not a shell destination (a detail page, Areas,
/// Tags) whose real screen has not been built yet. Same rules as
/// [PlaceholderScreen]: a title and the "coming soon" line, nothing invented.
class RoutePlaceholderScreen extends StatelessWidget {
  const RoutePlaceholderScreen({super.key, required this.title});

  /// The localised page title.
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(TfSpacing.s6),
      children: [
        Text(title, style: theme.textTheme.headlineLarge),
        const SizedBox(height: TfSpacing.s4),
        Text(
          context.l10n.placeholderComingSoon,
          style: theme.textTheme.bodyLarge,
        ),
      ],
    );
  }
}
