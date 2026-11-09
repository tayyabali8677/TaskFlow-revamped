/// The custom fields panel of the task detail (S-08, S-89): one editor per
/// field, each saving on its own so one failing value never blocks another.
///
/// The section isolates its own errors: if fields cannot be loaded the rest
/// of the detail still works.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/errors/error_reporter.dart';
import '../../core/feedback/write_failed.dart';
import '../../di/p7_providers.dart';
import '../../di/providers.dart';
import '../../di/url_opener.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../tasks/detail/own_task_write.dart';
import '../tasks/form/form_labels.dart';
import 'custom_fields_providers.dart';
import 'custom_fields_screen.dart' show kindLabel;
import 'world_clock.dart';

class TaskFieldsSection extends ConsumerWidget {
  const TaskFieldsSection({
    super.key,
    required this.taskId,
    required this.ownWrite,
  });

  final String taskId;
  final OwnTaskWrite ownWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final fields = ref.watch(customFieldViewsProvider);
    return Column(
      key: const ValueKey('task-fields-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.cfieldPanelTitle, style: text.titleMedium),
        ),
        const SizedBox(height: TfSpacing.s3),
        ErrorBoundary<List<FieldView>>(
          value: fields,
          level: ErrorBoundaryLevel.component,
          reportAs: 'TaskFieldsSection',
          onRetry: () => ref.invalidate(customFieldViewsProvider),
          loading: (_) =>
              TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 2),
          data: (context, list) {
            final usable = [
              for (final f in list)
                if (f.kind != null) f,
            ];
            if (usable.isEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.cfieldPanelEmpty, style: text.bodyMedium),
                  TfButton.tertiary(
                    label: l10n.cfieldPanelManage,
                    onPressed: () => context.go(
                      '${destinationPath(TfDestination.settings)}/$customFieldsPath',
                    ),
                  ),
                ],
              );
            }
            return _Values(taskId: taskId, fields: usable, ownWrite: ownWrite);
          },
        ),
      ],
    );
  }
}

class _Values extends ConsumerWidget {
  const _Values({
    required this.taskId,
    required this.fields,
    required this.ownWrite,
  });

  final String taskId;
  final List<FieldView> fields;
  final OwnTaskWrite ownWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final values = ref.watch(taskFieldValuesProvider(taskId));
    return ErrorBoundary<Map<String, CustomFieldValueRow>>(
      value: values,
      level: ErrorBoundaryLevel.component,
      reportAs: 'TaskFieldValues',
      onRetry: () => ref.invalidate(taskFieldValuesProvider(taskId)),
      loading: (_) =>
          TfSkeletonList(semanticLabel: context.l10n.commonLoading, rows: 2),
      data: (context, map) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final f in fields)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s4),
              child: FieldEditor(
                key: ValueKey('field-${f.id}'),
                taskId: taskId,
                field: f,
                stored: map[f.id]?.valueJson,
                ownWrite: ownWrite,
              ),
            ),
        ],
      ),
    );
  }
}

/// One field's editor. Public so the gallery and tests can mount it alone.
class FieldEditor extends ConsumerStatefulWidget {
  const FieldEditor({
    super.key,
    required this.taskId,
    required this.field,
    required this.stored,
    required this.ownWrite,
  });

  final String taskId;
  final FieldView field;

  /// The stored value json, or null for empty.
  final String? stored;
  final OwnTaskWrite ownWrite;

  @override
  ConsumerState<FieldEditor> createState() => _FieldEditorState();
}

class _FieldEditorState extends ConsumerState<FieldEditor> {
  late final TextEditingController _text = TextEditingController();
  final TextEditingController _lat = TextEditingController();
  final TextEditingController _lng = TextEditingController();
  final FocusNode _focus = FocusNode();
  String? _error;
  // Kept for dispose, where `ref` is no longer safe.
  late final CustomFieldRepository _repo =
      ref.read(customFieldRepositoryProvider);
  late final ErrorReporter _reporter = ref.read(errorReporterProvider);

  CustomFieldKind get _kind => widget.field.kind!;

  @override
  void initState() {
    super.initState();
    _repo;
    _reporter;
    _sync();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commitText();
    });
  }

  @override
  void didUpdateWidget(FieldEditor old) {
    super.didUpdateWidget(old);
    if (old.stored != widget.stored && !_focus.hasFocus) _sync();
  }

  @override
  void dispose() {
    _flushOnDispose();
    _text.dispose();
    _lat.dispose();
    _lng.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Text typed and not yet committed (the detail closed with the cursor still
  /// in the field) is written, not dropped. Uses only the repository: there is
  /// no context left. An invalid entry is dropped (there is nowhere to say so).
  void _flushOnDispose() {
    final String? json;
    switch (_kind) {
      case CustomFieldKind.text:
      case CustomFieldKind.url:
      case CustomFieldKind.number:
        final r = parseFieldInput(_kind, _text.text);
        if (r is FieldOk) {
          json = r.json;
        } else if (r is FieldCleared && widget.stored != null) {
          json = null;
        } else {
          return;
        }
      case CustomFieldKind.location:
        final address = _text.text.trim();
        if (address.isEmpty) return;
        final lat = parseNumberInput(_lat.text)?.toDouble();
        final lng = parseNumberInput(_lng.text)?.toDouble();
        final hasPoint =
            _lat.text.trim().isNotEmpty || _lng.text.trim().isNotEmpty;
        if (hasPoint && (lat == null || lng == null)) return;
        json = LocationValue(
          address: address,
          lat: hasPoint ? lat : null,
          lng: hasPoint ? lng : null,
        ).encode();
      default:
        return;
    }
    if (json == widget.stored) return;
    final repo = _repo;
    final taskId = widget.taskId;
    final fieldId = widget.field.id;
    final reporter = _reporter;
    unawaited(() async {
      try {
        if (json == null) {
          await repo.clearValue(taskId, fieldId);
        } else {
          await repo.setValue(taskId, fieldId, json);
        }
      } on Object catch (e, st) {
        reporter.report(e, st, where: 'detail.field.set.dispose');
      }
    }());
  }

  void _sync() {
    final s = widget.stored;
    if (s == null) {
      _text.text = '';
      return;
    }
    switch (_kind) {
      case CustomFieldKind.text:
      case CustomFieldKind.url:
      case CustomFieldKind.number:
        _text.text = _plain(s);
      case CustomFieldKind.location:
        final v = LocationValue.decode(s);
        _text.text = v?.address ?? '';
        _lat.text = v?.lat?.toString() ?? '';
        _lng.text = v?.lng?.toString() ?? '';
      default:
        break;
    }
  }

  String _plain(String json) {
    try {
      final v = jsonDecode(json);
      if (v is num && v == v.toInt()) return '${v.toInt()}';
      return '$v';
    } on FormatException {
      return json;
    }
  }

  /// Stores [json], or clears the value when null.
  Future<bool> _store(String? json) {
    final repo = ref.read(customFieldRepositoryProvider);
    return runWrite(
      context,
      ref,
      where: 'detail.field.set',
      message: context.l10n.cfieldValueFailed,
      write: () async {
        if (json == null) {
          await repo.clearValue(widget.taskId, widget.field.id);
        } else {
          await repo.setValue(widget.taskId, widget.field.id, json);
        }
      },
    );
  }

  Future<void> _commitText() async {
    if (!mounted) return;
    final l10n = context.l10n;
    switch (_kind) {
      case CustomFieldKind.text:
      case CustomFieldKind.url:
      case CustomFieldKind.number:
        final r = parseFieldInput(_kind, _text.text);
        switch (r) {
          case FieldInvalid(:final problem):
            setState(() => _error = problemText(l10n, problem));
          case FieldCleared():
            setState(() => _error = null);
            if (widget.stored != null) await _store(null);
          case FieldOk(:final json):
            setState(() => _error = null);
            if (json != widget.stored) await _store(json);
        }
      case CustomFieldKind.location:
        await _commitLocation();
      default:
        break;
    }
  }

  Future<void> _commitLocation() async {
    final l10n = context.l10n;
    final address = _text.text.trim();
    if (address.isEmpty && _lat.text.trim().isEmpty && _lng.text.isEmpty) {
      setState(() => _error = null);
      if (widget.stored != null) await _store(null);
      return;
    }
    final lat = parseNumberInput(_lat.text)?.toDouble();
    final lng = parseNumberInput(_lng.text)?.toDouble();
    final hasPoint = _lat.text.trim().isNotEmpty || _lng.text.trim().isNotEmpty;
    if (address.isEmpty || (hasPoint && (lat == null || lng == null))) {
      setState(() => _error = l10n.cfieldErrorLocation);
      return;
    }
    final value = LocationValue(
      address: address,
      lat: hasPoint ? lat : null,
      lng: hasPoint ? lng : null,
    );
    if (LocationValue.decode(value.encode()) == null) {
      setState(() => _error = l10n.cfieldErrorLocation);
      return;
    }
    setState(() => _error = null);
    if (value.encode() != widget.stored) await _store(value.encode());
  }

  Future<void> _openMap(LocationValue v) async {
    final opener = ref.read(urlOpenerProvider);
    if (!await opener.open(v.geoUri())) {
      if (!await opener.open(v.webUri()) && mounted) {
        TfOverlayScope.maybeOf(context)?.showToast(
          TfToastData(
            message: context.l10n.cfieldMapFailed,
            dismissLabel: context.l10n.commonDismiss,
            kind: TfToastKind.error,
          ),
        );
      }
    }
  }

  Future<void> _press() async {
    final l10n = context.l10n;
    final spec = widget.field.button;
    if (spec == null) return;
    final now = ref.read(clockProvider)().millisecondsSinceEpoch;
    final tasks = ref.read(taskRepositoryProvider);
    final id = widget.taskId;
    var ok = true;
    switch (spec.action) {
      case ButtonAction.complete:
        ok = await runWrite(
          context,
          ref,
          where: 'detail.field.button',
          message: l10n.cfieldValueFailed,
          write: () => widget.ownWrite(() async {
            final r = await tasks.bulkUpdate({
              id,
            }, const TaskPatch(status: Value(TaskStatus.completed)));
            if (!r.isComplete) throw StateError('complete refused');
            return r.hlcs[id];
          }),
        );
      case ButtonAction.duplicate:
        ok = await runWrite(
          context,
          ref,
          where: 'detail.field.button',
          message: l10n.cfieldValueFailed,
          write: () async {
            await tasks.duplicate(id);
          },
        );
      case ButtonAction.notify:
      case ButtonAction.log:
        break;
    }
    if (!ok || !mounted) return;
    await _store(nextButtonValue(widget.stored, now));
    if (!mounted) return;
    TfOverlayScope.maybeOf(context)?.showToast(
      TfToastData(
        message: switch (spec.action) {
          ButtonAction.complete => l10n.cfieldButtonDoneComplete,
          ButtonAction.duplicate => l10n.cfieldButtonDoneDuplicate,
          ButtonAction.notify => l10n.cfieldButtonDoneNotify(spec.label),
          ButtonAction.log => l10n.cfieldButtonDoneLog,
        },
        dismissLabel: l10n.commonDismiss,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = widget.field;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final stored = widget.stored;
    // A stored value that no longer fits is shown as empty, with a note.
    final bad = stored != null &&
        _kind != CustomFieldKind.button &&
        validateFieldValue(_kind, stored, options: f.options) != null;
    final Widget body = switch (_kind) {
      CustomFieldKind.text ||
      CustomFieldKind.url ||
      CustomFieldKind.number =>
        TfTextField(
          controller: _text,
          focusNode: _focus,
          semanticLabel: f.name,
          hasError: _error != null,
          reserveErrorSpace: false,
          keyboardType:
              _kind == CustomFieldKind.number ? TextInputType.number : null,
          onSubmitted: (_) => _commitText(),
        ),
      CustomFieldKind.checkbox => TfCheckbox(
          value: stored == 'true',
          label: f.name,
          onChanged: (v) => _store(v == true ? 'true' : null),
        ),
      CustomFieldKind.select => TfSelect<String>(
          semanticLabel: f.name,
          sheetTitle: f.name,
          emptyMessage: l10n.cfieldOptionsNone,
          hintText: l10n.cfieldSelectHint,
          value: bad ? null : (stored == null ? null : _plain(stored)),
          options: [
            for (final o in f.options) TfSelectOption(value: o, label: o),
          ],
          onChanged: (v) => _store(jsonEncode(v)),
        ),
      CustomFieldKind.rating => _Stars(
          name: f.name,
          value: bad ? 0 : int.tryParse(stored ?? '') ?? 0,
          onChanged: (n) => _store(n == 0 ? null : '$n'),
        ),
      CustomFieldKind.date => TfDateField(
          value: bad || stored == null
              ? null
              : toTfDate(LocalDate.tryParse(_plain(stored))),
          displayText: stored == null || bad
              ? null
              : dateText(context, LocalDate.parse(_plain(stored))),
          hintText: l10n.taskFormDateHint,
          semanticLabel: f.name,
          labels: datePickerLabels(context),
          today: tfToday(ref.watch(todayProvider)),
          onChanged: (d) => _store(d == null ? null : '"${fromTfDate(d)}"'),
        ),
      CustomFieldKind.worldClock => _ClockEditor(
          field: f,
          stored: bad ? null : stored,
          onChanged: _store,
        ),
      CustomFieldKind.location => _locationEditor(context, bad ? null : stored),
      CustomFieldKind.button => _buttonBody(context),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_kind != CustomFieldKind.checkbox &&
            _kind != CustomFieldKind.button)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s1),
            child: Text(
              f.name,
              style: text.labelMedium?.copyWith(color: c.textSecondary),
            ),
          ),
        body,
        if (_error != null)
          Text(_error!, style: text.bodySmall?.copyWith(color: c.dangerText)),
        if (bad)
          Text(
            l10n.cfieldValueUnreadable(kindLabel(l10n, _kind)),
            style: text.bodySmall?.copyWith(color: c.textSecondary),
          ),
      ],
    );
  }

  Widget _buttonBody(BuildContext context) {
    final l10n = context.l10n;
    final spec = widget.field.button;
    final clicks = buttonClicks(widget.stored);
    if (spec == null) {
      return Text(l10n.cfieldButtonBroken(widget.field.name));
    }
    return Row(
      children: [
        Flexible(
          child: TfButton.secondary(label: spec.label, onPressed: _press),
        ),
        const SizedBox(width: TfSpacing.s3),
        Flexible(
          child: Text(
            l10n.cfieldButtonClicks(clicks),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  Widget _locationEditor(BuildContext context, String? stored) {
    final l10n = context.l10n;
    final value = stored == null ? null : LocationValue.decode(stored);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfTextField(
          controller: _text,
          focusNode: _focus,
          semanticLabel: widget.field.name,
          hintText: l10n.cfieldLocationHint,
          reserveErrorSpace: false,
          onSubmitted: (_) => _commitText(),
        ),
        const SizedBox(height: TfSpacing.s2),
        Row(
          children: [
            Expanded(
              child: TfTextField(
                controller: _lat,
                semanticLabel: l10n.cfieldLatitude,
                hintText: l10n.cfieldLatitude,
                reserveErrorSpace: false,
                onSubmitted: (_) => _commitText(),
              ),
            ),
            const SizedBox(width: TfSpacing.s2),
            Expanded(
              child: TfTextField(
                controller: _lng,
                semanticLabel: l10n.cfieldLongitude,
                hintText: l10n.cfieldLongitude,
                reserveErrorSpace: false,
                onSubmitted: (_) => _commitText(),
              ),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.tertiary(
              label: l10n.cfieldOpenInMaps,
              onPressed: value == null ? null : () => _openMap(value),
              disabledReason: value == null ? l10n.cfieldOpenInMapsNone : null,
            ),
          ),
        ),
      ],
    );
  }
}

String problemText(AppLocalizations l10n, FieldProblem p) => switch (p) {
      FieldProblem.notANumber => l10n.cfieldErrorNumber,
      FieldProblem.notAUrl => l10n.cfieldErrorUrl,
      FieldProblem.notADate => l10n.cfieldErrorDate,
      FieldProblem.notAnOption => l10n.cfieldErrorOption,
      FieldProblem.outOfRange => l10n.cfieldErrorRange,
      FieldProblem.wrongShape => l10n.cfieldErrorShape,
    };

/// Five stars; tapping the current one clears the rating.
class _Stars extends StatelessWidget {
  const _Stars({
    required this.name,
    required this.value,
    required this.onChanged,
  });

  final String name;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            tooltip: l10n.cfieldRatingStar(i, name),
            isSelected: i <= value,
            icon: Icon(i <= value ? Icons.star : Icons.star_border),
            onPressed: () => onChanged(i == value ? 0 : i),
          ),
      ],
    );
  }
}

class _ClockEditor extends ConsumerWidget {
  const _ClockEditor({
    required this.field,
    required this.stored,
    required this.onChanged,
  });

  final FieldView field;
  final String? stored;
  final Future<bool> Function(String? json) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final value = stored == null ? null : WorldClockValue.decode(stored!);
    final now = ref.watch(clockProvider)();
    final reading = value == null
        ? null
        : readZone(value.zone, now, deviceOffset: now.timeZoneOffset);
    final locale = Localizations.localeOf(context).toString();
    final zones = [
      ...commonTimeZones,
      if (value != null && !commonTimeZones.contains(value.zone)) value.zone,
    ];
    String delta(Duration d) {
      final total = d.inMinutes.abs();
      final h = total ~/ 60;
      final m = total % 60;
      final amount = m == 0
          ? l10n.cfieldClockHours(h)
          : h == 0
              ? l10n.cfieldClockMinutes(m)
              : l10n.cfieldClockHoursMinutes(h, m);
      if (d.inMinutes == 0) return l10n.cfieldClockSame;
      return d.isNegative
          ? l10n.cfieldClockBehind(amount)
          : l10n.cfieldClockAhead(amount);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfSelect<String>(
          semanticLabel: field.name,
          sheetTitle: field.name,
          emptyMessage: l10n.cfieldOptionsNone,
          hintText: l10n.cfieldClockPick,
          value: value?.zone,
          options: [
            for (final z in zones) TfSelectOption(value: z, label: zoneCity(z)),
          ],
          onChanged: (z) =>
              onChanged(WorldClockValue(zone: z, label: zoneCity(z)).encode()),
        ),
        if (value != null) ...[
          const SizedBox(height: TfSpacing.s2),
          Semantics(
            container: true,
            child: reading == null
                ? Text(l10n.cfieldClockUnknown(value.zone))
                : Text(
                    l10n.cfieldClockNow(
                      value.label.isEmpty ? zoneCity(value.zone) : value.label,
                      DateFormat.Hm(locale).format(reading.local),
                      DateFormat.E(locale).format(reading.local),
                      delta(reading.offsetFromDevice),
                    ),
                  ),
          ),
          TfButton.tertiary(
            label: l10n.cfieldClockClear,
            onPressed: () => onChanged(null),
          ),
        ],
      ],
    );
  }
}
