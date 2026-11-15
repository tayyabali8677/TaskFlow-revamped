/// The frame every Settings sub-page shares: a back button to the hub, the
/// page title as a heading, and a readable column that scrolls as one list so
/// a short window or a large text size never overflows.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../router/app_router.dart';

/// The reading column of a settings page.
const double settingsPageMaxWidth = 720;

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.listKey,
    required this.title,
    required this.backLabel,
    required this.children,
    this.maxWidth = settingsPageMaxWidth,
  });

  /// Widest the page's column grows; Appearance passes more so the theme
  /// cards can sit two to a row.
  final double maxWidth;

  /// Identifies the list in tests.
  final Key listKey;
  final String title;
  final String backLabel;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: ListView(
          key: listKey,
          padding: const EdgeInsets.all(TfSpacing.s6),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TfButton.tertiary(
                label: backLabel,
                onPressed: () =>
                    context.go(destinationPath(TfDestination.settings)),
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.headlineLarge),
            ),
            const SizedBox(height: TfSpacing.s6),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A titled block of a settings page: heading, one line of help, the control.
class SettingsBlock extends StatelessWidget {
  const SettingsBlock({
    super.key,
    required this.title,
    this.body,
    required this.child,
  });

  final String title;
  final String? body;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          if (body != null)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s1),
              child: Text(
                body!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
          const SizedBox(height: TfSpacing.s3),
          child,
        ],
      ),
    );
  }
}
