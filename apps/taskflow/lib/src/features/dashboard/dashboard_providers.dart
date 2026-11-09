/// Live state of the Today dashboard (P7-T29): the stored layout, and whether
/// the person is arranging it.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/live/live_query.dart';
import '../../di/dashboard_providers.dart';
import 'dashboard_model.dart';

/// The stored widgets in order. When no row was ever written this is the
/// default layout (the panels Today always had), so a person who never opens
/// the editor never causes a write. A row of a kind this version does not know
/// (made by a newer one) is left out, not an error.
final dashboardLayoutProvider =
    StreamProvider.autoDispose<DashboardLayout>((ref) {
  final repo = ref.watch(dashboardWidgetRepositoryProvider);
  return liveQuery(ref.watch(dashboardChangesProvider), () async {
    final rows = await repo.list();
    if (rows.isEmpty) return DashboardLayout.defaults();
    return DashboardLayout(
      items: [
        for (final r in rows)
          if (DashboardKind.fromName(r.kind) case final kind?)
            DashboardItem.fromRow(r, kind),
      ],
      stored: true,
    );
  });
});

/// Whether the dashboard is being arranged (Customise ... Done).
final class DashboardEditMode extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool editing) => state = editing;
}

final dashboardEditModeProvider =
    NotifierProvider.autoDispose<DashboardEditMode, bool>(
  DashboardEditMode.new,
);
