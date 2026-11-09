/// The settings dialog of a dashboard widget (P7-T29), for adding one and for
/// changing one. Returns the new settings, or null when cancelled.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart';
import 'dashboard_labels.dart';
import 'dashboard_model.dart';

const int dashboardTextMax = 500;
const int dashboardTitleMax = 60;

Future<DashboardConfig?> showDashboardConfigDialog(
  BuildContext context, {
  required DashboardKind kind,
  required DashboardConfig initial,
  required bool adding,
}) =>
    showTfDialog<DashboardConfig>(
      context,
      barrierLabel: context.l10n.dashwCancel,
      builder: (_) => TfDismissOnEscape(
        child: _ConfigDialog(kind: kind, initial: initial, adding: adding),
      ),
    );

class _ConfigDialog extends ConsumerStatefulWidget {
  const _ConfigDialog({
    required this.kind,
    required this.initial,
    required this.adding,
  });

  final DashboardKind kind;
  final DashboardConfig initial;
  final bool adding;

  @override
  ConsumerState<_ConfigDialog> createState() => _ConfigDialogState();
}

class _ConfigDialogState extends ConsumerState<_ConfigDialog> {
  late final _title = TextEditingController(text: widget.initial.title ?? '');
  late final _text = TextEditingController(text: widget.initial.body ?? '');
  late final _url = TextEditingController(text: widget.initial.url ?? '');
  late NumberSource _source = widget.initial.numberSource;
  late ProgressStyle _style = widget.initial.progressStyle;
  late LocalDate? _date = widget.initial.date;
  String? _titleError;
  String? _dateError;
  String? _textError;
  String? _urlError;

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    _url.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = context.l10n;
    final kind = widget.kind;
    final title = _title.text.trim();
    String? titleError;
    String? dateError;
    String? textError;
    String? urlError;
    if (title.length > dashboardTitleMax) {
      titleError = l10n.dashwErrTitleLong(dashboardTitleMax);
    }
    if (kind == DashboardKind.countdown) {
      if (title.isEmpty) titleError = l10n.dashwErrTitle;
      if (_date == null) dateError = l10n.dashwErrDate;
    }
    if (kind == DashboardKind.note) {
      final body = _text.text.trim();
      if (body.isEmpty) {
        textError = l10n.dashwErrText;
      } else if (body.length > dashboardTextMax) {
        textError = l10n.dashwErrTextLong(dashboardTextMax);
      }
    }
    if (kind == DashboardKind.url && safeWebAddress(_url.text) == null) {
      urlError = l10n.dashwErrUrl;
    }
    if (titleError != null ||
        dateError != null ||
        textError != null ||
        urlError != null) {
      setState(() {
        _titleError = titleError;
        _dateError = dateError;
        _textError = textError;
        _urlError = urlError;
      });
      return;
    }
    var config = DashboardConfig.empty.set('title', title);
    switch (kind) {
      case DashboardKind.number:
        config = config.set('source', _source.name);
      case DashboardKind.progress:
        config = config.set('style', _style.name);
      case DashboardKind.countdown:
        config = config.set('date', _date.toString());
      case DashboardKind.note:
        config = config.set('text', _text.text);
      case DashboardKind.url:
        config = config.set('url', _url.text);
      default:
        break;
    }
    Navigator.of(context).pop(config);
  }

  Widget _titleField({required bool optional}) {
    final l10n = context.l10n;
    return TfFormField(
      label: l10n.dashwFieldTitle,
      markerText: optional ? l10n.dashwOptional : null,
      errorText: _titleError,
      reserveErrorSpace: false,
      child: TfTextField(
        controller: _title,
        hasError: _titleError != null,
        reserveErrorSpace: false,
        semanticLabel: l10n.dashwFieldTitle,
        onSubmitted: (_) => _save(),
      ),
    );
  }

  List<Widget> _fields() {
    final l10n = context.l10n;
    const gap = SizedBox(height: TfSpacing.s4);
    return switch (widget.kind) {
      DashboardKind.number => [
          TfFormField(
            label: l10n.dashwFieldSource,
            reserveErrorSpace: false,
            child: TfSelect<NumberSource>(
              options: [
                for (final s in NumberSource.values)
                  TfSelectOption(value: s, label: numberSourceName(l10n, s)),
              ],
              value: _source,
              emptyMessage: l10n.dashwFieldSource,
              semanticLabel: l10n.dashwFieldSource,
              reserveErrorSpace: false,
              onChanged: (v) => setState(() => _source = v),
            ),
          ),
          gap,
          _titleField(optional: true),
        ],
      DashboardKind.progress => [
          TfFormField(
            label: l10n.dashwFieldStyle,
            reserveErrorSpace: false,
            child: TfSegmentedControl<ProgressStyle>(
              semanticLabel: l10n.dashwFieldStyle,
              segments: [
                TfSegment(value: ProgressStyle.bar, label: l10n.dashwStyleBar),
                TfSegment(
                  value: ProgressStyle.ring,
                  label: l10n.dashwStyleRing,
                ),
              ],
              value: _style,
              onChanged: (v) => setState(() => _style = v),
            ),
          ),
          gap,
          _titleField(optional: true),
        ],
      DashboardKind.countdown => [
          _titleField(optional: false),
          gap,
          TfFormField(
            label: l10n.dashwFieldDate,
            errorText: _dateError,
            reserveErrorSpace: false,
            child: TfDateField(
              value: toTfDate(_date),
              displayText: _date == null ? null : dateText(context, _date!),
              hintText: l10n.dashwDateHint,
              semanticLabel: l10n.dashwFieldDate,
              labels: datePickerLabels(context),
              today: tfToday(ref.read(todayProvider)),
              hasError: _dateError != null,
              reserveErrorSpace: false,
              onChanged: (d) => setState(() => _date = fromTfDate(d)),
            ),
          ),
        ],
      DashboardKind.note => [
          _titleField(optional: true),
          gap,
          TfFormField(
            label: l10n.dashwFieldText,
            errorText: _textError,
            reserveErrorSpace: false,
            child: TfTextArea(
              controller: _text,
              hasError: _textError != null,
              reserveErrorSpace: false,
              semanticLabel: l10n.dashwFieldText,
            ),
          ),
        ],
      DashboardKind.url => [
          _titleField(optional: true),
          gap,
          TfFormField(
            label: l10n.dashwFieldUrl,
            errorText: _urlError,
            reserveErrorSpace: false,
            child: TfTextField(
              controller: _url,
              hasError: _urlError != null,
              reserveErrorSpace: false,
              semanticLabel: l10n.dashwFieldUrl,
              keyboardType: TextInputType.url,
              onSubmitted: (_) => _save(),
            ),
          ),
        ],
      _ => const [],
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = dashboardKindName(l10n, widget.kind);
    return TfDialog(
      title: widget.adding
          ? l10n.dashwConfigAddTitle(name)
          : l10n.dashwConfigTitle(name),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _fields(),
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.dashwCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('dash-config-save'),
          label: widget.adding ? l10n.dashwAddConfirm : l10n.dashwSave,
          onPressed: _save,
        ),
      ],
    );
  }
}
