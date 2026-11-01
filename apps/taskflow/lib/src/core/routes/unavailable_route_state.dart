import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// What a detail route shows when its id is malformed, names nothing, or names
/// something deleted: a calm "no longer available" with one way out.
///
/// Not an error: a stale link or a task deleted on another device is ordinary.
/// [actionLabel] and [onAction] take the user to the list (or wherever the
/// owning screen decides).
class UnavailableRouteState extends StatelessWidget {
  const UnavailableRouteState({
    super.key,
    required this.actionLabel,
    required this.onAction,
  });

  /// For example "Go to Tasks".
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: TfEmptyState.unavailable(
        key: const ValueKey('route-unavailable'),
        title: l10n.routeUnavailableTitle,
        message: l10n.routeUnavailableBody,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }
}
