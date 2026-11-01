import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../notifications/notification_link.dart';
import '../../../notifications/notification_providers.dart';
import '../../../notifications/notification_scheduler.dart';

/// Developer check for P0-T27/T28: schedule a reminder, close the app, and see
/// whether the toast or notification appears, its buttons work, and tapping it
/// brings the app back to the right place. Reached only by long-pressing the
/// version row in Settings > About. Not a product feature.
class NotificationSpikeScreen extends ConsumerStatefulWidget {
  const NotificationSpikeScreen({super.key});

  /// Fixed ids so a repeated press replaces, not stacks, and Cancel finds them.
  static const List<int> reminderIds = [9001, 9002];

  @override
  ConsumerState<NotificationSpikeScreen> createState() =>
      _NotificationSpikeScreenState();
}

class _NotificationSpikeScreenState
    extends ConsumerState<NotificationSpikeScreen> {
  String? _status;

  NotificationScheduler get _scheduler =>
      ref.read(notificationSchedulerProvider);

  /// Runs [action], showing its result or the error. Localisations are looked
  /// up before the first await so no [BuildContext] is used across a gap.
  Future<void> _run(
    Future<String> Function(
      AppLocalizations l10n,
      MaterialLocalizations material,
    ) action,
  ) async {
    final l10n = context.l10n;
    final material = MaterialLocalizations.of(context);
    try {
      final message = await action(l10n, material);
      if (mounted) setState(() => _status = message);
    } on Object catch (error) {
      if (mounted) setState(() => _status = l10n.spikeError(error.toString()));
    }
  }

  Future<void> _requestPermission() => _run((l10n, material) async {
        final result = await _scheduler.requestPermission();
        return l10n.spikePermissionResult(result.name);
      });

  Future<void> _schedule(int id, Duration after) =>
      _run((l10n, material) async {
        final when = DateTime.now().add(after);
        await _scheduler.scheduleOnce(
          id: id,
          title: l10n.spikeReminderTitle,
          body: l10n.spikeReminderBody,
          when: when,
          payload: NotificationLink.forTask('spike-$id'),
          actions: [
            ReminderAction(id: 'open', label: l10n.spikeActionOpen),
            ReminderAction(id: 'done', label: l10n.spikeActionDone),
          ],
        );
        final pending = await _scheduler.pendingIds();
        return l10n.spikeScheduled(
          material.formatTimeOfDay(
            TimeOfDay.fromDateTime(when),
            alwaysUse24HourFormat: true,
          ),
          pending.length,
        );
      });

  Future<void> _cancelAll() => _run((l10n, material) async {
        for (final id in NotificationSpikeScreen.reminderIds) {
          await _scheduler.cancel(id);
        }
        final pending = await _scheduler.pendingIds();
        return l10n.spikeCancelled(pending.length);
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final last = ref.watch(lastActivationProvider);
    return ListView(
      padding: const EdgeInsets.all(TfSpacing.s6),
      children: [
        Text(l10n.spikeNotifTitle, style: theme.textTheme.headlineLarge),
        const SizedBox(height: TfSpacing.s4),
        Text(l10n.spikeNotifIntro, style: theme.textTheme.bodyLarge),
        const SizedBox(height: TfSpacing.s5),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.secondary(
              label: l10n.spikeRequestPermission,
              onPressed: () => unawaited(_requestPermission()),
            ),
            TfButton.primary(
              label: l10n.spikeFireIn10s,
              onPressed: () =>
                  unawaited(_schedule(9001, const Duration(seconds: 10))),
            ),
            TfButton.primary(
              label: l10n.spikeFireIn2m,
              onPressed: () =>
                  unawaited(_schedule(9002, const Duration(minutes: 2))),
            ),
            TfButton.secondary(
              label: l10n.spikeCancelAll,
              onPressed: () => unawaited(_cancelAll()),
            ),
          ],
        ),
        if (_status != null) ...[
          const SizedBox(height: TfSpacing.s5),
          Text(_status!, style: theme.textTheme.bodyLarge),
        ],
        if (last != null) ...[
          const SizedBox(height: TfSpacing.s4),
          Text(
            l10n.spikeActivated(
              last.link?.location ?? last.activation.payload ?? '',
              last.activation.actionId ??
                  last.link?.action ??
                  l10n.spikeActionNone,
            ),
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ],
    );
  }
}
