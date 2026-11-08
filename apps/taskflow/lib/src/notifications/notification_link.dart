/// Deep links carried by notifications.
///
/// A reminder's payload (Android and Windows) and a Windows toast button's
/// launch arguments are `taskflow://` URIs. Parsing them in one place keeps the
/// two platforms identical: the platform layer only hands over a string.
///
/// Supported today:
///   `taskflow://task/<id>`                 -> `/tasks/<id>`
///   `taskflow://task/<id>?action=<action>` -> same location, plus the action
///   `taskflow://note/<id>`                 -> `/notes/<id>` (the editor)
///   `taskflow://today`                     -> `/today`
/// `/tasks/<id>` is `TaskDetailRoute` (a placeholder until P1-T10 builds the
/// detail panel); `app_routes.dart` is the single place that builds it.
library;

import 'package:tf_ui/tf_ui.dart';

import '../router/app_router.dart';
import '../router/app_routes.dart';

/// The URI scheme of every in-app link.
const String linkScheme = 'taskflow';

/// A parsed `taskflow://` link.
class NotificationLink {
  const NotificationLink({
    required this.location,
    this.action,
    this.taskId,
    this.occurrence,
  });

  /// Router location to open.
  final String location;

  /// The `action` query parameter, for a toast button, or null.
  final String? action;

  /// The task a `task` link names, else null.
  final String? taskId;

  /// The `occ` query parameter (`YYYY-MM-DD`): which occurrence of a
  /// recurring task the reminder was for. Null for one-off reminders.
  final String? occurrence;

  /// The link for task [taskId], optionally for a button [action] and for one
  /// [occurrence] of a recurring task.
  static String forTask(String taskId, {String? action, String? occurrence}) =>
      Uri(
        scheme: linkScheme,
        host: 'task',
        pathSegments: [taskId],
        queryParameters: {
          if (action != null) 'action': action,
          if (occurrence != null) 'occ': occurrence,
        }.isEmpty
            ? null
            : {
                if (action != null) 'action': action,
                if (occurrence != null) 'occ': occurrence,
              },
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
        return NotificationLink(
          location: TaskDetailRoute(uri.pathSegments.first).location,
          action: action,
          taskId: uri.pathSegments.first,
          occurrence: uri.queryParameters['occ'],
        );
      case 'note':
        if (uri.pathSegments.isEmpty || uri.pathSegments.first.isEmpty) {
          return null;
        }
        return NotificationLink(
          location: NoteDetailRoute(uri.pathSegments.first).location,
        );
      case 'focus':
        return NotificationLink(location: const FocusRoute().location);
      case 'today':
        return NotificationLink(
          location: destinationPath(TfDestination.today),
          action: action,
        );
    }
    return null;
  }
}
