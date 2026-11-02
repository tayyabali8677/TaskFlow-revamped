/// The gratitude lines of one day: three inputs and one Save button, in a
/// sheet from the hub and inline on the Gratitude screen.
///
/// A blank line removes that slot; a line left alone is not written again.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/forms/unsaved_guard.dart';
import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'wellness_actions.dart';
import 'wellness_model.dart';
import 'wellness_providers.dart';

/// Longest gratitude line.
const int gratitudeMaxLength = 300;

/// Opens the lines of [date] in a sheet.
Future<bool?> openGratitudeSheet(BuildContext context, LocalDate date) {
  final l10n = context.l10n;
  return showTfPanel<bool>(
    context,
    title: l10n.wellGratSheetTitle(dateTimeOf(date)),
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.wellGratResize,
    compact: TfPanelCompact.bottomSheet,
    builder: (ctx) => Consumer(
      builder: (context, ref, _) {
        final rows = ref.watch(gratitudeOnDayProvider(date));
        return rows.when(
          loading: () => TfSkeleton(
            semanticLabel: l10n.commonLoading,
            child: const Padding(
              padding: EdgeInsets.all(TfSpacing.s5),
              child: TfSkeletonLines(lines: 4),
            ),
          ),
          error: (_, __) => Padding(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: TfErrorState.component(
              title: l10n.wellGratErrorTitle,
              message: l10n.wellCardError,
              retryLabel: l10n.wellRetry,
              onRetry: () => ref.invalidate(gratitudeOnDayProvider(date)),
            ),
          ),
          data: (data) => SingleChildScrollView(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: GratitudeLines(
              date: date,
              rows: data,
              closeOnSave: true,
            ),
          ),
        );
      },
    ),
  );
}

class GratitudeLines extends ConsumerStatefulWidget {
  const GratitudeLines({
    super.key,
    required this.date,
    required this.rows,
    this.closeOnSave = false,
  });

  final LocalDate date;

  /// The day's stored lines.
  final List<GratitudeEntryRow> rows;

  /// Pops the enclosing sheet after a successful save.
  final bool closeOnSave;

  @override
  ConsumerState<GratitudeLines> createState() => _GratitudeLinesState();
}

class _GratitudeLinesState extends ConsumerState<GratitudeLines> {
  late final WellnessActions _actions = WellnessActions(context, ref);
  late final List<TextEditingController> _fields = [
    for (var i = 0; i < gratitudeSlots; i++)
      TextEditingController(text: _stored(i)),
  ];
  late final List<bool> _touched = List.filled(gratitudeSlots, false);
  bool _saving = false;

  String _stored(int slot, [List<GratitudeEntryRow>? rows]) {
    for (final r in rows ?? widget.rows) {
      if (r.position == slot) return r.body;
    }
    return '';
  }

  bool get _dirty {
    for (var i = 0; i < gratitudeSlots; i++) {
      if (_fields[i].text.trim() != _stored(i)) return true;
    }
    return false;
  }

  @override
  void didUpdateWidget(GratitudeLines old) {
    super.didUpdateWidget(old);
    // Stored lines changed (this save arrived, or another device wrote): take
    // them for every line the person is not editing.
    for (var i = 0; i < gratitudeSlots; i++) {
      if (!_touched[i] && _stored(i, old.rows) != _stored(i)) {
        _fields[i].text = _stored(i);
      }
    }
  }

  @override
  void dispose() {
    for (final f in _fields) {
      f.dispose();
    }
    super.dispose();
  }

  Future<bool> _save() async {
    if (_saving) return false;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final ok = await _actions.setGratitude(
      widget.date,
      [for (final f in _fields) f.text],
    );
    if (!mounted) return false;
    setState(() {
      _saving = false;
      if (ok) {
        for (var i = 0; i < gratitudeSlots; i++) {
          _touched[i] = false;
        }
      }
    });
    if (ok && widget.closeOnSave) navigator.pop(true);
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < gratitudeSlots; i++) ...[
            TfFormField(
              label: l10n.wellGratLine(i + 1),
              reserveErrorSpace: false,
              child: TfTextArea(
                controller: _fields[i],
                autofocus: i == 0 && widget.closeOnSave,
                semanticLabel: l10n.wellGratLine(i + 1),
                hintText: l10n.wellGratHint,
                reserveErrorSpace: false,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(gratitudeMaxLength),
                ],
                onChanged: (_) => setState(() => _touched[i] = true),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                l10n.wellCount(
                  _fields[i].text.characters.length,
                  gratitudeMaxLength,
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: c.textMuted),
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfButton.primary(
              label: l10n.wellGratSave,
              disabledReason: _dirty ? null : l10n.wellNothingChanged,
              onPressed: !_dirty || _saving ? null : () => _save(),
            ),
          ),
        ],
      ),
    );
  }
}
