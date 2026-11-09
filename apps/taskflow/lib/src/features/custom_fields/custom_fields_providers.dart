/// Live custom fields (S-89) and the value each field has on a task.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../core/live/live_query.dart';
import '../../di/p7_providers.dart';

/// A field definition with its type decoded and how many tasks use it.
final class FieldView {
  FieldView({required this.row, required this.usage})
      : kind = CustomFieldKind.fromDb(row.fieldType),
        options = decodeSelectOptions(row.optionsJson),
        button = ButtonSpec.decode(row.optionsJson);

  final CustomFieldDefRow row;

  /// Null for a type this build does not know; such a field is listed but
  /// cannot be edited or shown on a task.
  final CustomFieldKind? kind;
  final List<String> options;
  final ButtonSpec? button;
  final int usage;

  String get id => row.id;
  String get name => row.name;

  /// Whether gallery cards show this field (the "visible views" column is
  /// empty for everywhere, or lists where it shows).
  bool get showsOnCards {
    final v = row.visibleViewsJson;
    return v.trim() == '[]' || v.contains('"gallery"');
  }
}

/// Every live field in display order, with usage counts.
final customFieldViewsProvider =
    StreamProvider.autoDispose<List<FieldView>>((ref) {
  final repo = ref.watch(customFieldRepositoryProvider);
  return liveQuery(ref.watch(customFieldChangesProvider), () async {
    final rows = await repo.listFields();
    return [
      for (final r in rows)
        FieldView(row: r, usage: await repo.usageCount(r.id)),
    ];
  });
});

/// The live values of one task by field id.
final taskFieldValuesProvider = StreamProvider.autoDispose
    .family<Map<String, CustomFieldValueRow>, String>((ref, taskId) {
  final repo = ref.watch(customFieldRepositoryProvider);
  return liveQuery(
    ref.watch(customFieldChangesProvider),
    () => repo.valuesOfTask(taskId),
  );
});
