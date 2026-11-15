/// Every write the dashboard editor makes (P7-T29), each through the widget
/// repository with a guarded Undo.
///
/// An Undo only runs when the row still has the clock the action stamped; a
/// widget edited, moved or deleted since (here or on another device) makes it
/// decline with the "it changed" message instead of clobbering that edit.
///
/// The default layout is not stored. The first change writes the four default
/// panels (deterministic ids, so two devices that do this write the same
/// rows), then makes the change. A panel the person hid is hidden, never
/// deleted, so the default is never written a second time.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/dashboard_providers.dart';
import '../../l10n/l10n.dart';
import '../onboarding/modules.dart';
import '../projects/undo_toaster.dart';
import 'dashboard_model.dart';
import 'today_board_providers.dart';

class DashboardActions {
  DashboardActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  DashboardWidgetRepository get _repo =>
      ref.read(dashboardWidgetRepositoryProvider);

  AppLocalizations get _l10n => context.l10n;

  /// The stored id of [item]; a default panel that is not stored yet gets the
  /// id the seeding will give it.
  String idOf(DashboardItem item) => item.id.startsWith('default:')
      ? builtinDashboardWidgetId(item.kind.name)
      : item.id;

  /// Writes the default layout when [layout] is only the default, and makes
  /// Today show the Custom layout from now on (P12-T06: arranging is choosing
  /// Custom). The layout preference is a convenience: a failure to store it
  /// never fails the arrangement itself.
  Future<void> _store(DashboardLayout layout) async {
    await _useCustom();
    if (layout.stored) return;
    await _repo.seedDefaults([for (final k in defaultDashboardKinds) k.name]);
  }

  Future<void> _useCustom() async {
    final notifier = ref.read(todayLayoutProvider.notifier);
    if (ref.read(todayLayoutProvider).value == TodayLayout.custom) return;
    try {
      await notifier.set(TodayLayout.custom);
    } on Object {
      // Today keeps its current layout; the rows are still written.
    }
  }

  /// Shows or hides [item].
  Future<void> setEnabled(
    DashboardLayout layout,
    DashboardItem item, {
    required bool enabled,
  }) async {
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    final id = idOf(item);
    String? hlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'dashboard.enabled',
      message: l10n.dashwWriteFailed,
      write: () async {
        await _store(layout);
        hlc = (await repo.update(id, enabled: enabled)).hlc;
      },
    );
    if (!ok || hlc == null) return;
    final done = hlc!;
    toaster.show(
      message: enabled ? l10n.dashwShown : l10n.dashwHidden,
      debugLabel: 'dashboard.enabled',
      undo: () => _ifUnchanged(repo, id, done, () async {
        await repo.update(id, enabled: !enabled);
      }),
    );
  }

  /// Moves [item] one place up or down among the widgets the person sees.
  Future<void> move(
    DashboardLayout layout,
    ModuleSelection modules,
    DashboardItem item, {
    required bool up,
  }) async {
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    final id = idOf(item);
    String? hlc;
    ({String? afterId, String? beforeId})? back;
    final ok = await runWrite(
      context,
      ref,
      where: 'dashboard.move',
      message: l10n.dashwWriteFailed,
      write: () async {
        await _store(layout);
        final rows = await repo.list();
        final full = [for (final r in rows) r.id];
        final shown = {
          for (final i in layout.arrangeable(modules)) idOf(i),
        };
        final arranged = [
          for (final r in rows)
            if (shown.contains(r.id)) r.id,
        ];
        final to = neighboursForMove(full, arranged, id, up: up);
        if (to == null) return;
        back = neighboursNow(full, id);
        hlc = (await repo.move(id, afterId: to.afterId, beforeId: to.beforeId))
            .hlc;
      },
    );
    final previous = back;
    if (!ok || hlc == null || previous == null) return;
    final done = hlc!;
    toaster.show(
      message: l10n.dashwMoved,
      debugLabel: 'dashboard.move',
      undo: () => _ifUnchanged(repo, id, done, () async {
        await repo.move(
          id,
          afterId: previous.afterId,
          beforeId: previous.beforeId,
        );
      }),
    );
  }

  /// Changes the size hint of [item].
  Future<void> setSize(
    DashboardLayout layout,
    DashboardItem item,
    DashboardSize size,
  ) async {
    if (size == item.size) return;
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    final id = idOf(item);
    final before = item.size;
    String? hlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'dashboard.size',
      message: l10n.dashwWriteFailed,
      write: () async {
        await _store(layout);
        hlc = (await repo.update(id, size: size.name)).hlc;
      },
    );
    if (!ok || hlc == null) return;
    final done = hlc!;
    toaster.show(
      message: l10n.dashwResized,
      debugLabel: 'dashboard.size',
      undo: () => _ifUnchanged(repo, id, done, () async {
        await repo.update(id, size: before.name);
      }),
    );
  }

  /// Saves new settings for [item].
  Future<void> configure(
    DashboardLayout layout,
    DashboardItem item,
    DashboardConfig config,
  ) async {
    if (config == item.config) return;
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    final id = idOf(item);
    final before = item.config.encode();
    String? hlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'dashboard.configure',
      message: l10n.dashwWriteFailed,
      write: () async {
        await _store(layout);
        hlc = (await repo.update(id, configJson: config.encode())).hlc;
      },
    );
    if (!ok || hlc == null) return;
    final done = hlc!;
    toaster.show(
      message: l10n.dashwSaved,
      debugLabel: 'dashboard.configure',
      undo: () => _ifUnchanged(repo, id, done, () async {
        await repo.update(id, configJson: before);
      }),
    );
  }

  /// Adds a widget of [kind] at the end.
  Future<void> add(
    DashboardLayout layout,
    DashboardKind kind,
    DashboardConfig config,
  ) async {
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    DashboardWidgetRow? row;
    final ok = await runWrite(
      context,
      ref,
      where: 'dashboard.add',
      message: l10n.dashwWriteFailed,
      write: () async {
        await _store(layout);
        row = await repo.add(
          kind: kind.name,
          configJson: config.encode(),
          size: _defaultSize(kind).name,
        );
      },
    );
    final added = row;
    if (!ok || added == null) return;
    toaster.show(
      message: l10n.dashwAdded,
      debugLabel: 'dashboard.add',
      undo: () => _ifUnchanged(repo, added.id, added.hlc, () async {
        await repo.remove(added.id);
      }),
    );
  }

  /// Deletes a widget after asking. Only the new kinds are deleted; the
  /// built-in panels are hidden instead.
  Future<void> remove(DashboardItem item, String name) async {
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.dashwRemoveTitle(name),
      message: l10n.dashwRemoveMessage,
      confirmLabel: l10n.dashwRemoveConfirm,
      cancelLabel: l10n.dashwCancel,
    );
    if (!confirmed || !context.mounted) return;
    SubtreeCounts? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'dashboard.remove',
      message: l10n.dashwWriteFailed,
      write: () async {
        await _useCustom();
        done = await repo.remove(item.id);
      },
    );
    final hlc = done?.deleteHlc;
    if (!ok || hlc == null) return;
    toaster.show(
      message: l10n.dashwRemoved,
      debugLabel: 'dashboard.remove',
      undo: () async {
        try {
          await repo.restore(item.id, expectedHlc: hlc);
        } on Object {
          throw const UndoRefused();
        }
      },
    );
  }

  /// Runs [undo] only while the row still carries [hlc].
  ///
  /// Static and handed the repository: an Undo outlives the widget that made
  /// it, so it must not reach for that widget's `ref`.
  static Future<void> _ifUnchanged(
    DashboardWidgetRepository repo,
    String id,
    String hlc,
    Future<void> Function() undo,
  ) async {
    final now = await repo.find(id);
    if (now == null || now.hlc != hlc) throw const UndoRefused();
    try {
      await undo();
    } on ArgumentError {
      throw const UndoRefused();
    } on StateError {
      throw const UndoRefused();
    }
  }
}

/// The size a new widget starts with.
DashboardSize _defaultSize(DashboardKind kind) => switch (kind) {
      DashboardKind.number ||
      DashboardKind.countdown ||
      DashboardKind.focus =>
        DashboardSize.small,
      DashboardKind.progress ||
      DashboardKind.note ||
      DashboardKind.url =>
        DashboardSize.medium,
      _ => DashboardSize.large,
    };
