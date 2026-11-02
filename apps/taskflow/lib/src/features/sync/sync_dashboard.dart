/// The Sync screen once sync is set up: status, devices, pairing code, health,
/// what needs a look, and turning sync off. Every state is said in plain words;
/// no exception text, enum name or table name reaches the user.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/tf_sync.dart' show ParkReason;
import 'package:tf_ui/tf_ui.dart';

import '../../di/sync_providers.dart';
import '../../l10n/l10n.dart';
import '../settings/data_backup/confirm_dialog.dart';
import 'sync_controller.dart';
import 'sync_runtime.dart';
import 'sync_settings.dart';
import 'sync_widgets.dart';

class SyncDashboard extends ConsumerWidget {
  const SyncDashboard({super.key, required this.settings});

  final SyncSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runtime = ref.watch(syncRuntimeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StatusBlock(),
        const SyncDivider(),
        _DevicesBlock(settings: settings, runtime: runtime.value),
        const SyncDivider(),
        _CodeBlock(settings: settings),
        const SyncDivider(),
        const _HealthBlock(),
        const SyncDivider(),
        const _AttentionBlock(),
        const SyncDivider(),
        const _TurnOffBlock(),
      ],
    );
  }
}

// ---------------------------------------------------------------- status

class _StatusBlock extends ConsumerWidget {
  const _StatusBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(syncControllerProvider);
    final kind = ref.watch(syncSettingsProvider).value?.transport;
    final last = state.last;
    final diag = ref.watch(syncDiagnosticsProvider).value;

    final (String title, String? body, TfBannerKind tone) = state.running
        ? (l10n.syncStatusRunning, null, TfBannerKind.info)
        : switch (last?.status) {
            null => (l10n.syncStatusIdle, null, TfBannerKind.info),
            SyncRunStatus.upToDate => (
                l10n.syncStatusUpToDate,
                null,
                TfBannerKind.info
              ),
            SyncRunStatus.partial => (
                l10n.syncStatusPartial,
                last!.unreachableDevices.isEmpty
                    ? null
                    : l10n.syncStatusPartialBody(
                        last.unreachableDevices.join(', '),
                      ),
                TfBannerKind.warning,
              ),
            SyncRunStatus.unreachable => (
                l10n.syncStatusUnreachable,
                kind == SyncTransportKind.folder
                    ? l10n.syncStatusUnreachableFolder
                    : l10n.syncStatusUnreachableLan,
                TfBannerKind.warning,
              ),
            SyncRunStatus.updateRequired => (
                l10n.syncStatusUpdate,
                l10n.syncStatusUpdateBody,
                TfBannerKind.warning,
              ),
            SyncRunStatus.catchingUp => (
                l10n.syncStatusCatchingUp,
                l10n.syncStatusCatchingUpBody,
                TfBannerKind.info,
              ),
            SyncRunStatus.failed => (
                l10n.syncStatusFailed,
                l10n.syncStatusFailedBody,
                TfBannerKind.error,
              ),
          };

    final lastOk = state.lastOkMs;
    final when =
        lastOk == null ? null : DateTime.fromMillisecondsSinceEpoch(lastOk);
    final clock = (diag?.clockProblems ?? 0) > 0 || (last?.parkedSkew ?? 0) > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: body == null
              ? TfBanner(message: title, kind: tone)
              : TfBanner(title: title, message: body, kind: tone),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(
          when == null ? l10n.syncNeverSynced : l10n.syncLastSync(when, when),
          style: theme.textTheme.bodyMedium,
        ),
        if (clock) ...[
          const SizedBox(height: TfSpacing.s3),
          TfBanner(
            title: l10n.syncClockTitle,
            message: l10n.syncClockBody,
            kind: TfBannerKind.warning,
          ),
        ],
        const SizedBox(height: TfSpacing.s4),
        SyncButtonRow(
          children: [
            TfButton.primary(
              label: l10n.syncNow,
              onPressed: state.running
                  ? null
                  : () => ref.read(syncControllerProvider.notifier).syncNow(),
              disabledReason: state.running ? l10n.syncNowRunning : null,
            ),
          ],
        ),
      ],
    );
  }
}

// --------------------------------------------------------------- devices

String _platformName(AppLocalizations l10n, String platform) =>
    switch (platform) {
      'windows' => l10n.syncPlatformWindows,
      'android' => l10n.syncPlatformAndroid,
      _ => l10n.syncPlatformOther,
    };

class _DevicesBlock extends ConsumerStatefulWidget {
  const _DevicesBlock({required this.settings, required this.runtime});

  final SyncSettings settings;
  final SyncRuntime? runtime;

  @override
  ConsumerState<_DevicesBlock> createState() => _DevicesBlockState();
}

class _DevicesBlockState extends ConsumerState<_DevicesBlock> {
  late final TextEditingController _name = TextEditingController(
    text: widget.settings.deviceName.isEmpty
        ? ref.read(syncDefaultNameProvider)
        : widget.settings.deviceName,
  );
  final TextEditingController _address = TextEditingController();
  String? _addressError;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _addAddress() async {
    final l10n = context.l10n;
    try {
      await ref.read(syncSettingsProvider.notifier).addManualPeer(
            _address.text,
          );
      if (mounted) setState(() => _addressError = null);
      _address.clear();
    } on FormatException {
      setState(() => _addressError = l10n.syncAddressInvalid);
    }
  }

  Future<void> _forget(PeerHealth peer) async {
    final l10n = context.l10n;
    final name = peer.label.isEmpty ? peer.deviceId : peer.label;
    final yes = await showConfirmDialog(
      context,
      title: l10n.syncForgetTitle(name),
      body: l10n.syncForgetBody,
      confirmLabel: l10n.syncDeviceForget,
      destructive: true,
    );
    if (yes && mounted) {
      await ref.read(syncControllerProvider.notifier).forgetPeer(peer.deviceId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final health = ref.watch(syncHealthProvider).value;
    final runtime = widget.runtime;
    final peers = [
      for (final p in health?.peers ?? const <PeerHealth>[])
        if (p.deviceId != runtime?.deviceId) p,
    ];
    final lan = widget.settings.transport == SyncTransportKind.lan;
    final nearby = runtime?.nearby ?? const [];
    final addresses = runtime?.addresses ?? const <String>[];
    final ownSchema = ref.watch(syncOwnSchemaProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SyncHeading(l10n.syncDevicesTitle),
        TfFormField(
          label: l10n.syncThisDevice,
          child: TfTextField(
            controller: _name,
            semanticLabel: l10n.syncThisDevice,
            textInputAction: TextInputAction.done,
            onSubmitted: (v) =>
                ref.read(syncSettingsProvider.notifier).rename(v),
          ),
        ),
        SyncButtonRow(
          children: [
            TfButton.secondary(
              label: l10n.syncNameSave,
              onPressed: () =>
                  ref.read(syncSettingsProvider.notifier).rename(_name.text),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        if (peers.isEmpty)
          SyncMuted(l10n.syncDeviceNone)
        else
          for (final p in peers)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.label.isEmpty ? p.deviceId : p.label,
                          style: theme.textTheme.bodyLarge,
                        ),
                        SyncMuted(_platformName(l10n, p.platform)),
                        SyncMuted(
                          l10n.syncDeviceSeen(
                            DateTime.fromMillisecondsSinceEpoch(p.lastSeenMs),
                            DateTime.fromMillisecondsSinceEpoch(p.lastSeenMs),
                          ),
                        ),
                        if (p.stale)
                          Text(
                            l10n.syncDeviceStale,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: c.warningText),
                          ),
                        if (ownSchema != null && p.schemaVersion > ownSchema)
                          Text(
                            l10n.syncDeviceNewer,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: c.warningText),
                          ),
                        if (ownSchema != null && p.schemaVersion < ownSchema)
                          Text(
                            l10n.syncDeviceOlder,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: c.warningText),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: TfSpacing.s3),
                  TfButton.tertiary(
                    label: l10n.syncDeviceForget,
                    onPressed: () => _forget(p),
                  ),
                ],
              ),
            ),
        if (lan) ...[
          const SizedBox(height: TfSpacing.s4),
          Text(l10n.syncNearbyTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: TfSpacing.s2),
          if (nearby.isEmpty)
            SyncMuted(l10n.syncNearbyNone)
          else
            for (final n in nearby) Text(n.address),
          const SizedBox(height: TfSpacing.s4),
          Text(l10n.syncAddressTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: TfSpacing.s2),
          SyncMuted(l10n.syncAddressBody),
          if (addresses.isNotEmpty) ...[
            const SizedBox(height: TfSpacing.s2),
            SelectableText(l10n.syncMyAddresses(addresses.join(', '))),
          ],
          const SizedBox(height: TfSpacing.s3),
          TfFormField(
            label: l10n.syncAddressLabel,
            errorText: _addressError,
            child: TfTextField(
              key: const ValueKey('sync-address'),
              controller: _address,
              semanticLabel: l10n.syncAddressLabel,
              hintText: l10n.syncAddressHint,
              hasError: _addressError != null,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _addAddress(),
            ),
          ),
          SyncButtonRow(
            children: [
              TfButton.secondary(
                label: l10n.syncAddressAdd,
                onPressed: _addAddress,
              ),
            ],
          ),
          for (final a in widget.settings.manualPeers)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s2),
              child: Row(
                children: [
                  Expanded(child: Text(a)),
                  TfButton.tertiary(
                    label: l10n.syncAddressRemove,
                    onPressed: () => ref
                        .read(syncSettingsProvider.notifier)
                        .removeManualPeer(a),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------ pairing code

class _CodeBlock extends ConsumerStatefulWidget {
  const _CodeBlock({required this.settings});

  final SyncSettings settings;

  @override
  ConsumerState<_CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends ConsumerState<_CodeBlock> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final code = widget.settings.secretCode ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SyncHeading(l10n.syncCodeTitle),
        SyncMuted(l10n.syncCodeBody),
        const SizedBox(height: TfSpacing.s3),
        if (_shown)
          SelectableText(
            code,
            key: const ValueKey('sync-code'),
            style: Theme.of(context).textTheme.titleLarge,
          )
        else
          Text(
            l10n.syncCodeHidden,
            key: const ValueKey('sync-code-hidden'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        const SizedBox(height: TfSpacing.s3),
        SyncButtonRow(
          children: [
            TfButton.secondary(
              label: _shown ? l10n.syncCodeHide : l10n.syncCodeShow,
              onPressed: () => setState(() => _shown = !_shown),
            ),
            TfButton.secondary(
              label: l10n.syncCodeCopy,
              onPressed: () async {
                await ref.read(textClipboardProvider).write(code);
                if (context.mounted) {
                  showSyncToast(context, l10n.syncCodeCopied);
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------- health

class _HealthBlock extends ConsumerWidget {
  const _HealthBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final health = ref.watch(syncHealthProvider).value;
    final log = ref.watch(syncDigestLogProvider).value ?? const [];
    final daily = log.isEmpty ? null : log.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SyncHeading(l10n.syncHealthTitle),
        if (health != null) ...[
          Text(
            health.outboxRows == 0
                ? l10n.syncHealthNothingWaiting
                : l10n.syncHealthWaiting(health.outboxRows),
          ),
          const SizedBox(height: TfSpacing.s1),
          Text(l10n.syncHealthDeleted(health.tombstoneTotal)),
          const SizedBox(height: TfSpacing.s1),
          Text(l10n.syncHealthHeldBack(health.parkedTotal)),
          const SizedBox(height: TfSpacing.s1),
          Text(l10n.syncHealthReplaced(health.conflicts)),
          const SizedBox(height: TfSpacing.s1),
        ],
        Text(
          daily == null || daily.total == 0
              ? l10n.syncHealthDailyNone
              : daily.differing == 0
                  ? l10n.syncHealthDailyMatch(daily.matched, daily.total)
                  : l10n.syncHealthDailyDiffer(daily.differing, daily.total),
        ),
        const SizedBox(height: TfSpacing.s3),
        SyncButtonRow(
          children: [
            TfButton.secondary(
              label: l10n.syncCompareCopy,
              onPressed: () async {
                final text = await ref
                    .read(syncControllerProvider.notifier)
                    .comparisonText();
                if (text == null) return;
                await ref.read(textClipboardProvider).write(text);
                if (context.mounted) {
                  showSyncToast(context, l10n.syncCompareCopied);
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}

// -------------------------------------------------------------- attention

String _kindName(AppLocalizations l10n, String table) => switch (table) {
      'tasks' => l10n.syncKindTask,
      'subtasks' => l10n.syncKindSubtask,
      'projects' => l10n.syncKindProject,
      'areas' => l10n.syncKindArea,
      'tags' => l10n.syncKindTag,
      'task_tags' => l10n.syncKindTaskTag,
      'recurrence_rules' => l10n.syncKindRepeat,
      'recurrence_overrides' => l10n.syncKindRepeatException,
      'reminders' => l10n.syncKindReminder,
      _ => l10n.syncKindOther,
    };

String _fieldName(AppLocalizations l10n, String column) => switch (column) {
      'notes' => l10n.syncFieldNotes,
      'description' => l10n.syncFieldDescription,
      _ => l10n.syncFieldOther,
    };

String _parkedWhy(AppLocalizations l10n, ParkReason r) => switch (r) {
      ParkReason.clockSkew => l10n.syncParkedClock,
      ParkReason.missingParent => l10n.syncParkedMissingParent,
      ParkReason.awaitingSurvivor => l10n.syncParkedAwaitingSurvivor,
      ParkReason.quarantine => l10n.syncParkedQuarantine,
      ParkReason.constraint => l10n.syncParkedConstraint,
    };

class _AttentionBlock extends ConsumerWidget {
  const _AttentionBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final last = ref.watch(syncControllerProvider).last;
    final diag = ref.watch(syncDiagnosticsProvider).value;
    final unreadable =
        (last?.rejectedSegments ?? 0) + (last?.incompleteReads ?? 0);
    final held = last?.heldSegments ?? 0;
    final conflicts = diag?.conflicts ?? const <ConflictItem>[];
    final parked = diag?.parked ?? const <ParkedItem>[];
    final empty =
        unreadable == 0 && held == 0 && conflicts.isEmpty && parked.isEmpty;

    Widget card(String head, String why, {Widget? extra}) => Padding(
          padding: const EdgeInsets.only(bottom: TfSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(head, style: theme.textTheme.bodyLarge),
              const SizedBox(height: TfSpacing.s1),
              SyncMuted(why),
              if (extra != null) ...[
                const SizedBox(height: TfSpacing.s2),
                extra,
              ],
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SyncHeading(l10n.syncAttnTitle),
        if (empty) SyncMuted(l10n.syncAttnNone),
        if ((last?.rejectedSegments ?? 0) > 0)
          card(
            l10n.syncAttnRejected(last!.rejectedSegments),
            l10n.syncAttnRejectedWhy,
          ),
        if ((last?.incompleteReads ?? 0) > 0)
          card(
            l10n.syncAttnIncomplete(last!.incompleteReads),
            l10n.syncAttnIncompleteWhy,
          ),
        if (held > 0) card(l10n.syncAttnHeld(held), l10n.syncAttnHeldWhy),
        for (final p in parked)
          card(
            p.rowLabel == null
                ? _kindName(l10n, p.table)
                : l10n.syncAttnItem(_kindName(l10n, p.table), p.rowLabel!),
            _parkedWhy(l10n, p.reason),
          ),
        for (final x in conflicts)
          card(
            x.rowLabel == null
                ? _kindName(l10n, x.table)
                : l10n.syncAttnItem(_kindName(l10n, x.table), x.rowLabel!),
            l10n.syncConflictBody(_fieldName(l10n, x.column)),
            extra: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(TfSpacing.s3),
              decoration: BoxDecoration(
                color: c.surfaceSubtle,
                borderRadius: BorderRadius.circular(TfRadius.md),
              ),
              child: SelectableText(
                x.lostText.isEmpty ? l10n.syncConflictEmpty : x.lostText,
              ),
            ),
          ),
      ],
    );
  }
}

// --------------------------------------------------------------- turn off

class _TurnOffBlock extends ConsumerWidget {
  const _TurnOffBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SyncHeading(l10n.syncOffTitle),
        SyncMuted(l10n.syncOffBody),
        const SizedBox(height: TfSpacing.s3),
        SyncButtonRow(
          children: [
            TfButton.destructive(
              label: l10n.syncOffButton,
              onPressed: () async {
                final yes = await showConfirmDialog(
                  context,
                  title: l10n.syncOffConfirmTitle,
                  body: l10n.syncOffConfirmBody,
                  confirmLabel: l10n.syncOffConfirm,
                  destructive: true,
                );
                if (yes) {
                  await ref.read(syncSettingsProvider.notifier).turnOff();
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}
