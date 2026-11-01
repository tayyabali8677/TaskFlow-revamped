/// Deep links carried by notifications.
///
/// A reminder's payload (Android and Windows) and a Windows toast button's
/// launch arguments are `taskflow://` URIs. Parsing them in one place keeps the
/// two platforms identical: the platform layer only hands over a string.
///
/// Supported today:
///   `taskflow://task/<id>`                 -> `/tasks/<id>`
///   `taskflow://task/<id>?action=<action>` -> same location, plus the action
///   `taskflow://today`                     -> `/today`
/// The `/tasks/<id>` route does not exist yet (the task detail arrives in P1);
/// until then it renders the router's not-found page, which still proves the
/// link reached the router.
library;

import '../router/app_router.dart';
import 'package:tf_ui/tf_ui.dart';

/// The URI scheme of every in-app link.
const String linkScheme = 'taskflow';

/// A parsed `taskflow://` link.
class NotificationLink {
  const NotificationLink({required this.location, this.action});

  /// Router location to open.
  final String location;

  /// The `action` query parameter, for a toast button, or null.
  final String? action;

  /// The link for task [taskId], optionally for a button [action].
  static String forTask(String taskId, {String? action}) => Uri(
        scheme: linkScheme,
        host: 'task',
        pathSegments: [taskId],
        queryParameters: action == null ? null : {'action': action},
      ).toString();

  /// Parses [raw]; null for anything that is not a recognised link (wrong
  /// scheme, unknown host, missing id, null or blank input).
  static NotificationLink? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return _parse(raw.trim());
    } on FormatException {
      // Query and path decoding is lazy, so malformed escapes surface here.
      return null;
    }
  }

  static NotificationLink? _parse(String raw) {
    final uri = Uri.parse(raw);
    if (uri.scheme != linkScheme) return null;
    final action = uri.queryParameters['action'];
    switch (uri.host) {
      case 'task':
        if (uri.pathSegments.isEmpty || uri.pathSegments.first.isEmpty) {
          return null;
        }
        final id = Uri.encodeComponent(uri.pathSegments.first);
        return NotificationLink(
          location: '${destinationPath(TfDestination.tasks)}/$id',
          action: action,
        );
      case 'today':
        return NotificationLink(
          location: destinationPath(TfDestination.today),
          action: action,
        );
    }
    return null;
  }
}
