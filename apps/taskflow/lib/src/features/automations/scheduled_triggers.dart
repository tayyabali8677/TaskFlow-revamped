/// Scheduled triggers (S-81): a time, the days it applies to and a message that
/// is shown as a notification, fired by the automation ticker on the primary
/// device while TaskFlow is open.
///
/// **Honesty (S-81, like S-24).** A trigger never claims to work where it
/// cannot: the card above the list says whether THIS device runs triggers
/// (and lets the person change that, since only one device should) and
/// whether notifications are allowed; each trigger repeats a notice when it
/// cannot fire here. "Test fire" shows the message right now through the same
/// path, so a refusal is visible at once.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/automation_providers.dart';
import '../../di/rpg_providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';
import '../tasks/form/form_labels.dart' show timePickerLabels, uses24Hour;
import 'automation_data.dart';
import 'automation_labels.dart';

const int triggerNameMax = 60;
const int triggerMessageMax = 200;

/// The ISO weekdays set in [mask] (bit 0 is Monday).
Set<int> maskDays(int mask) => {
      for (var d = 1; d <= 7; d++)
        if (mask & (1 << (d - 1)) != 0) d,
    };

int daysMask(Iterable<int> days) =>
    days.fold<int>(0, (m, d) => m | (1 << (d - 1)));

/// "Every day", "Every weekday", "Every weekend", "Every Mon".
String frequencyText(AppLocalizations l10n, int mask) =>
    weekdaysText(l10n, maskDays(mask));

class ScheduledTab extends ConsumerWidget {
  const ScheduledTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final data = ref.watch(scheduledTriggersProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PrimaryDeviceCard(),
        const SizedBox(height: TfSpacing.s5),
        ErrorBoundary<List<TriggerLine>>(
          value: data,
          level: ErrorBoundaryLevel.component,
          reportAs: 'ScheduledTriggers',
          onRetry: () => ref.invalidate(scheduledTriggersProvider),
          loading: (_) => TfSkeletonList(
            semanticLabel: l10n.commonLoading,
            rows: 3,
            twoLines: true,
          ),
          data: (context, lines) {
            if (lines.isEmpty) {
              return TfEmptyState.firstUse(
                title: l10n.autoSchedEmptyTitle,
                message: l10n.autoSchedEmptyBody,
                actionLabel: l10n.autoSchedNew,
                onAction: () => showTriggerForm(context),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IntrinsicWidth(
                    child: TfButton.primary(
                      key: const ValueKey('trigger-new'),
                      label: l10n.autoSchedNew,
                      onPressed: () => showTriggerForm(context),
                    ),
                  ),
                ),
                const SizedBox(height: TfSpacing.s4),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                    child: _TriggerRow(
                      key: ValueKey('trigger-${line.row.id}'),
                      line: line,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Whether this device runs triggers and time-based rules, and whether the
/// system would show their notifications.
class PrimaryDeviceCard extends ConsumerWidget {
  const PrimaryDeviceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final primary = ref.watch(automationPrimaryProvider);
    final canNotify = ref.watch(automationCanNotifyProvider);
    final isPrimary = primary.asData?.value ?? false;
    final blocked = isPrimary && (canNotify.asData?.value == false);
    return Container(
      key: const ValueKey('primary-card'),
      padding: const EdgeInsets.all(TfSpacing.s5),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child:
                Text(l10n.autoPrimaryTitle, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: TfSpacing.s2),
          if (primary.isLoading)
            TfSkeleton(
              semanticLabel: l10n.commonLoading,
              child: const TfSkeletonBlock(height: 40),
            )
          else ...[
            TfToggle(
              key: const ValueKey('primary-toggle'),
              value: isPrimary,
              label: l10n.autoPrimaryToggle,
              onChanged: (v) async {
                await ref
                    .read(automationRunnerProvider)
                    .setPrimaryDevice(primary: v);
                ref.invalidate(automationPrimaryProvider);
              },
            ),
            const SizedBox(height: TfSpacing.s3),
            Text(
              isPrimary ? l10n.autoPrimaryOn : l10n.autoPrimaryOff,
              key: const ValueKey('primary-note'),
              style:
                  theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
          if (blocked) ...[
            const SizedBox(height: TfSpacing.s4),
            TfBanner(
              key: const ValueKey('notify-off'),
              kind: TfBannerKind.warning,
              title: l10n.autoNotifyOffTitle,
              message: l10n.autoNotifyOffBody,
              actionLabel: l10n.autoNotifyOffAction,
              onAction: () => context.go('/settings/notifications'),
            ),
          ],
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.autoOpenOnlyNote,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _TriggerRow extends ConsumerWidget {
  const _TriggerRow({super.key, required this.line});

  final TriggerLine line;

  ScheduledTriggerRow get row => line.row;

  Future<void> _test(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    try {
      await ref.read(automationNotifierProvider).notify(
            title: row.name,
            body: row.message.trim().isEmpty
                ? l10n.autoNotifyDefaultBody
                : row.message,
          );
      scope?.showToast(
        TfToastData(
          message: l10n.autoSchedTested,
          dismissLabel: l10n.commonDismiss,
        ),
      );
    } on UnsupportedError {
      scope?.showToast(
        TfToastData(
          message: l10n.autoLogNotifyOff,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
    } on Object {
      scope?.showToast(
        TfToastData(
          message: l10n.autoSchedTestFailed,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final repo = ref.read(scheduledTriggerRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.autoSchedDeleteTitle(row.name),
      message: l10n.autoSchedDeleteBody,
      confirmLabel: l10n.autoDeleteConfirm,
      cancelLabel: l10n.autoCancel,
    );
    if (!confirmed || !context.mounted) return;
    SubtreeCounts? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'automation.trigger.delete',
      write: () async => done = await repo.delete(row.id),
    );
    if (!ok) return;
    final hlc = done!.deleteHlc!;
    toaster.show(
      message: l10n.autoSchedDeleted(row.name),
      debugLabel: 'automation.trigger.delete',
      undo: () async {
        try {
          await repo.restore(row.id, expectedHlc: hlc);
        } on Object {
          throw const UndoRefused();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final primary = ref.watch(automationPrimaryProvider).asData?.value ?? true;
    final canNotify =
        ref.watch(automationCanNotifyProvider).asData?.value ?? true;
    final cannot = !primary
        ? l10n.autoSchedNotHere
        : (!canNotify ? l10n.autoSchedNoPermission : null);
    final fired = line.lastFired;
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s4),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfToggle(
            key: ValueKey('trigger-toggle-${row.id}'),
            value: row.enabled,
            label: row.name,
            onChanged: (v) async {
              final ok = await runWrite(
                context,
                ref,
                where: 'automation.trigger.toggle',
                write: () async => ref
                    .read(scheduledTriggerRepositoryProvider)
                    .update(row.id, enabled: Value(v)),
              );
              if (!ok) throw StateError('toggle failed');
            },
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.autoSchedWhen(
              frequencyText(l10n, row.weekdaysMask),
              hhmm(row.minuteOfDay),
            ),
            key: ValueKey('trigger-when-${row.id}'),
            style: theme.textTheme.bodyMedium,
          ),
          if (row.message.trim().isNotEmpty)
            Text(
              row.message,
              style:
                  theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
            ),
          Text(
            fired == null
                ? l10n.autoSchedNeverFired
                : l10n.autoSchedLastFired(
                    DateTime(fired.year, fired.month, fired.day),
                  ),
            key: ValueKey('trigger-fired-${row.id}'),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          if (cannot != null) ...[
            const SizedBox(height: TfSpacing.s2),
            TfValidationMessage(
              key: ValueKey('trigger-cannot-${row.id}'),
              kind: TfValidationKind.warning,
              message: cannot,
            ),
          ],
          const SizedBox(height: TfSpacing.s2),
          Wrap(
            spacing: TfSpacing.s1,
            children: [
              TfIconButton(
                key: ValueKey('trigger-test-${row.id}'),
                icon: TfIcons.reminder,
                semanticLabel: l10n.autoSchedTest(row.name),
                onPressed: () => _test(context, ref),
              ),
              TfIconButton(
                key: ValueKey('trigger-edit-${row.id}'),
                icon: TfIcons.edit,
                semanticLabel: l10n.autoSchedEdit(row.name),
                onPressed: () => showTriggerForm(context, row: row),
              ),
              TfIconButton(
                key: ValueKey('trigger-delete-${row.id}'),
                icon: TfIcons.delete,
                semanticLabel: l10n.autoSchedDelete(row.name),
                onPressed: () => _delete(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── the form ────────────────────────────────────────────────────────────────

Future<void> showTriggerForm(BuildContext context,
        {ScheduledTriggerRow? row}) =>
    showTfDialog<void>(
      context,
      barrierLabel: context.l10n.autoCancel,
      builder: (_) => TfDismissOnEscape(child: _TriggerForm(row: row)),
    );

enum _Frequency { everyDay, weekdays, weekends, chosen }

_Frequency _frequencyOf(int mask) => switch (mask) {
      127 => _Frequency.everyDay,
      31 => _Frequency.weekdays,
      96 => _Frequency.weekends,
      _ => _Frequency.chosen,
    };

class _TriggerForm extends ConsumerStatefulWidget {
  const _TriggerForm({this.row});

  final ScheduledTriggerRow? row;

  @override
  ConsumerState<_TriggerForm> createState() => _TriggerFormState();
}

class _TriggerFormState extends ConsumerState<_TriggerForm> {
  late final TextEditingController _name =
      TextEditingController(text: widget.row?.name ?? '');
  late final TextEditingController _message =
      TextEditingController(text: widget.row?.message ?? '');
  late int _minute = widget.row?.minuteOfDay ?? 9 * 60;
  late _Frequency _freq = _frequencyOf(widget.row?.weekdaysMask ?? 127);
  late final Set<int> _days = maskDays(widget.row?.weekdaysMask ?? 31);
  String? _nameError;
  String? _daysError;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _message.dispose();
    super.dispose();
  }

  int get _mask => switch (_freq) {
        _Frequency.everyDay => 127,
        _Frequency.weekdays => 31,
        _Frequency.weekends => 96,
        _Frequency.chosen => daysMask(_days),
      };

  Future<void> _save() async {
    final l10n = context.l10n;
    final name = _name.text.trim();
    setState(() {
      _nameError = name.isEmpty ? l10n.autoSchedNameRequired : null;
      _daysError = _mask == 0 ? l10n.autoSchedDaysRequired : null;
    });
    if (_nameError != null || _daysError != null) return;
    final repo = ref.read(scheduledTriggerRepositoryProvider);
    setState(() => _busy = true);
    final ok = await runWrite(
      context,
      ref,
      where: 'automation.trigger.save',
      write: () async {
        final row = widget.row;
        if (row == null) {
          await repo.create(
            name: name,
            minuteOfDay: _minute,
            weekdaysMask: _mask,
            message: _message.text.trim(),
          );
        } else {
          await repo.update(
            row.id,
            name: Value(name),
            minuteOfDay: Value(_minute),
            weekdaysMask: Value(_mask),
            message: Value(_message.text.trim()),
          );
        }
      },
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title:
          widget.row == null ? l10n.autoSchedFormNew : l10n.autoSchedFormEdit,
      busy: _busy,
      busyLabel: l10n.autoSaving,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.autoName,
            errorText: _nameError,
            reserveErrorSpace: false,
            child: TfTextField(
              key: const ValueKey('trigger-name'),
              controller: _name,
              semanticLabel: l10n.autoName,
              hasError: _nameError != null,
              reserveErrorSpace: false,
              autofocus: widget.row == null,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          TfFormField(
            label: l10n.autoSchedTime,
            reserveErrorSpace: false,
            child: TfTimeField(
              key: const ValueKey('trigger-form-time'),
              value: _minute,
              hintText: l10n.taskFormTimeHint,
              semanticLabel: l10n.autoSchedTime,
              labels: timePickerLabels(context),
              is24Hour: uses24Hour(context),
              reserveErrorSpace: false,
              onChanged: (m) {
                if (m != null) setState(() => _minute = m);
              },
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          TfFormField(
            label: l10n.autoSchedFrequency,
            errorText: _daysError,
            reserveErrorSpace: false,
            child: TfSelect<_Frequency>(
              key: const ValueKey('trigger-frequency'),
              semanticLabel: l10n.autoSchedFrequency,
              emptyMessage: l10n.autoNoOptions,
              options: [
                TfSelectOption(
                  value: _Frequency.everyDay,
                  label: l10n.autoDaysEvery,
                ),
                TfSelectOption(
                  value: _Frequency.weekdays,
                  label: l10n.autoDaysWeekdays,
                ),
                TfSelectOption(
                  value: _Frequency.weekends,
                  label: l10n.autoDaysWeekend,
                ),
                TfSelectOption(
                  value: _Frequency.chosen,
                  label: l10n.autoSchedChosen,
                ),
              ],
              value: _freq,
              reserveErrorSpace: false,
              onChanged: (f) => setState(() => _freq = f),
            ),
          ),
          if (_freq == _Frequency.chosen) ...[
            const SizedBox(height: TfSpacing.s3),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                for (var d = 1; d <= 7; d++)
                  TfChip.selectable(
                    key: ValueKey('trigger-form-day-$d'),
                    label: weekdayName(l10n, d),
                    selected: _days.contains(d),
                    onSelectedChanged: (on) => setState(() {
                      on ? _days.add(d) : _days.remove(d);
                      _daysError = null;
                    }),
                  ),
              ],
            ),
          ],
          const SizedBox(height: TfSpacing.s4),
          TfFormField(
            label: l10n.autoSchedMessage,
            reserveErrorSpace: false,
            child: TfTextField(
              key: const ValueKey('trigger-message'),
              controller: _message,
              semanticLabel: l10n.autoSchedMessage,
              hintText: l10n.autoSchedMessageHint,
              reserveErrorSpace: false,
            ),
          ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.autoCancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('trigger-save'),
          label: l10n.autoSave,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
