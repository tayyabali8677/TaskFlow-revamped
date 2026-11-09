/// What the Today dashboard is made of (P7-T29): the widget kinds, a widget's
/// settings, and the rules for laying a list of them out.
///
/// Pure Dart: nothing here reads storage or builds a widget, so the rules are
/// tested without a screen. A widget is stored as a row (kind, JSON settings,
/// order key, size hint, whether it shows); this file turns a row into a
/// [DashboardItem].
library;

import 'dart:convert';

import 'package:tf_data/tf_data.dart' show DashboardWidgetRow;
import 'package:tf_domain/tf_domain.dart';

import '../onboarding/modules.dart';

/// The kinds of widget. The first four are the existing Today panels; the rest
/// are new. [name] is what is stored, so never rename a value.
enum DashboardKind {
  quickAdd(builtin: true),
  routine(builtin: true, module: AppModule.habits),
  tasks(builtin: true),
  rituals(builtin: true),
  number,
  progress,
  countdown,
  note,
  url,
  focus(module: AppModule.focus);

  const DashboardKind({this.builtin = false, this.module});

  /// One of the panels Today always had: it takes the full width, cannot be
  /// deleted (only hidden) and has nothing to configure.
  final bool builtin;

  /// The module that owns it; the widget disappears with the module.
  final AppModule? module;

  /// Whether the person can change its settings.
  bool get configurable => switch (this) {
        number || progress || countdown || note || url => true,
        _ => false,
      };

  /// Whether the size hint means anything (the built-in panels are always the
  /// full width).
  bool get sizeable => !builtin;

  static DashboardKind? fromName(String name) {
    for (final k in values) {
      if (k.name == name) return k;
    }
    return null;
  }
}

/// The layout a person who never customised sees: today's panels in today's
/// order.
const List<DashboardKind> defaultDashboardKinds = [
  DashboardKind.quickAdd,
  DashboardKind.routine,
  DashboardKind.tasks,
  DashboardKind.rituals,
];

/// The widget sizes, narrowest first (the same words the table stores).
enum DashboardSize {
  small,
  medium,
  large;

  static DashboardSize fromName(String name) =>
      values.firstWhere((s) => s.name == name, orElse: () => medium);
}

/// What the Number widget counts.
enum NumberSource { openTasks, overdue, dueToday, completedToday }

/// How the Progress widget draws.
enum ProgressStyle { bar, ring }

/// A widget's settings: a small JSON object. Reading is forgiving (damaged
/// JSON, a wrong type or an unknown value gives the default); only what is set
/// is written.
final class DashboardConfig {
  const DashboardConfig([this.values = const {}]);

  final Map<String, Object?> values;

  static const DashboardConfig empty = DashboardConfig();

  factory DashboardConfig.decode(String? json) {
    if (json == null || json.trim().isEmpty) return empty;
    try {
      final decoded = jsonDecode(json);
      if (decoded is Map<String, dynamic>) {
        return DashboardConfig(Map<String, Object?>.unmodifiable(decoded));
      }
    } on FormatException {
      // Falls through to the default.
    }
    return empty;
  }

  /// Canonical JSON: sorted keys, so equal settings store equal text.
  String encode() {
    final keys = values.keys.toList()..sort();
    return jsonEncode({for (final k in keys) k: values[k]});
  }

  String? text(String key) {
    final v = values[key];
    return v is String && v.trim().isNotEmpty ? v : null;
  }

  /// A copy with [key] set; a null or blank value removes the key.
  DashboardConfig set(String key, Object? value) {
    final next = Map<String, Object?>.of(values);
    if (value == null || (value is String && value.trim().isEmpty)) {
      next.remove(key);
    } else {
      next[key] = value is String ? value.trim() : value;
    }
    return DashboardConfig(Map.unmodifiable(next));
  }

  String? get title => text('title');
  String? get body => text('text');
  String? get url => text('url');

  LocalDate? get date {
    final raw = text('date');
    return raw == null ? null : LocalDate.tryParse(raw);
  }

  NumberSource get numberSource => NumberSource.values.firstWhere(
        (s) => s.name == text('source'),
        orElse: () => NumberSource.openTasks,
      );

  ProgressStyle get progressStyle => ProgressStyle.values.firstWhere(
        (s) => s.name == text('style'),
        orElse: () => ProgressStyle.bar,
      );

  @override
  bool operator ==(Object other) =>
      other is DashboardConfig && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

/// One widget of the layout, ready to draw.
final class DashboardItem {
  const DashboardItem({
    required this.id,
    required this.kind,
    required this.config,
    required this.size,
    required this.enabled,
    required this.hlc,
  });

  factory DashboardItem.fromRow(DashboardWidgetRow row, DashboardKind kind) =>
      DashboardItem(
        id: row.id,
        kind: kind,
        config: DashboardConfig.decode(row.configJson),
        size: DashboardSize.fromName(row.size),
        enabled: row.enabled,
        hlc: row.hlc,
      );

  final String id;
  final DashboardKind kind;
  final DashboardConfig config;
  final DashboardSize size;
  final bool enabled;

  /// The row's clock when it was read; an Undo compares it.
  final String hlc;
}

/// The widgets in display order, or the default layout when nothing was ever
/// stored.
final class DashboardLayout {
  const DashboardLayout({required this.items, required this.stored});

  /// Nothing stored yet: the default panels, not rows.
  factory DashboardLayout.defaults() => DashboardLayout(
        items: [
          for (final k in defaultDashboardKinds)
            DashboardItem(
              id: 'default:${k.name}',
              kind: k,
              config: DashboardConfig.empty,
              size: DashboardSize.large,
              enabled: true,
              hlc: '',
            ),
        ],
        stored: false,
      );

  /// Every widget, hidden ones too, in order.
  final List<DashboardItem> items;

  /// False while [items] are the defaults and no row exists.
  final bool stored;

  /// The widgets that show, in order, without those of a hidden module.
  List<DashboardItem> visible(ModuleSelection modules) => [
        for (final i in items)
          if (i.enabled && _moduleShown(i.kind, modules)) i,
      ];

  /// Every item the person can arrange (those of a hidden module are left
  /// out), hidden-by-choice ones included.
  List<DashboardItem> arrangeable(ModuleSelection modules) => [
        for (final i in items)
          if (_moduleShown(i.kind, modules)) i,
      ];
}

bool _moduleShown(DashboardKind kind, ModuleSelection modules) {
  final m = kind.module;
  return m == null || modules.isEnabled(m);
}

/// The kinds the add panel offers: the new kinds always (a second note is
/// fine), a built-in only while it is missing from the layout, and none of a
/// hidden module.
List<DashboardKind> addableKinds(
  DashboardLayout layout,
  ModuleSelection modules,
) {
  final present = {for (final i in layout.items) i.kind};
  return [
    for (final k in DashboardKind.values)
      if (_moduleShown(k, modules) && (!k.builtin || !present.contains(k))) k,
  ];
}

/// How many columns a content width holds: three, two or one.
int dashboardColumns(double width) {
  if (width >= 700) return 3;
  if (width >= 460) return 2;
  return 1;
}

/// How many columns an item spans in a grid of [columns]. The built-in panels
/// take the full width; small spans one, medium two (or the one column there
/// is), large all.
int dashboardSpan(DashboardItem item, int columns) {
  if (item.kind.builtin) return columns;
  return switch (item.size) {
    DashboardSize.small => 1,
    DashboardSize.medium => columns < 2 ? columns : 2,
    DashboardSize.large => columns,
  };
}

/// The neighbours an item takes when it moves one place up (or down) among
/// [arranged] (the ids the person sees, in order), as the `afterId` and
/// `beforeId` the repository's `move` takes. [full] is every stored id in
/// order, hidden ones included, so the item lands between stored rows. Null
/// when it is already at that end.
({String? afterId, String? beforeId})? neighboursForMove(
  List<String> full,
  List<String> arranged,
  String id, {
  required bool up,
}) {
  final i = arranged.indexOf(id);
  if (i < 0) return null;
  if (up) {
    if (i == 0) return null;
    final target = full.indexOf(arranged[i - 1]);
    return (
      afterId: target > 0 ? full[target - 1] : null,
      beforeId: full[target],
    );
  }
  if (i == arranged.length - 1) return null;
  final target = full.indexOf(arranged[i + 1]);
  return (
    afterId: full[target],
    beforeId: target + 1 < full.length ? full[target + 1] : null,
  );
}

/// The neighbours an item has now (to move it back on Undo).
({String? afterId, String? beforeId}) neighboursNow(
  List<String> order,
  String id,
) {
  final i = order.indexOf(id);
  return (
    afterId: i > 0 ? order[i - 1] : null,
    beforeId: i >= 0 && i + 1 < order.length ? order[i + 1] : null,
  );
}

/// A web address the link card may open: http or https with a host. A bare
/// `example.com` is read as https.
Uri? safeWebAddress(String? text) {
  if (text == null) return null;
  var raw = text.trim();
  if (raw.isEmpty) return null;
  if (!raw.contains('://')) {
    // `mailto:x` and `javascript:x` are schemes, not hosts; `host:8080` is.
    if (RegExp(r'^[A-Za-z][A-Za-z0-9+.\-]*:(?!\d)').hasMatch(raw)) return null;
    raw = 'https://$raw';
  }
  final uri = Uri.tryParse(raw);
  if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  return uri;
}

/// Percent done as a whole number (0..100), or null when nothing is due.
int? percentDone(int done, int open) {
  final total = done + open;
  if (total <= 0) return null;
  return (done * 100) ~/ total;
}
