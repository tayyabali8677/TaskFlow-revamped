/// Quick capture (S-02): one text field, manual chips for due date, project,
/// priority and tags, and live parse chips for what the text says.
///
/// As the person types, `TaskParser` finds a date, a time, an estimate, a
/// priority, a project, tags, a category and a repeat phrase, instantly and
/// with no await. Each shows as a chip (detected, confirmed, rejected, or
/// needing a choice) and as a highlight in the text itself. A person confirms
/// or rejects each chip; rejecting leaves its words in the title. What the
/// chips say and the title that is left are saved in ONE transaction, and the
/// title is never empty (Add refuses, with the reason, instead of inventing
/// one). See `capture_interpret.dart` for the rules.
///
/// Enter adds the task and keeps the overlay open for the next one (rapid
/// entry); Ctrl+Enter adds and closes; Escape closes (asking first when a
/// title is typed). A dialog on desktop, a bottom sheet on Android (the sheet
/// rises above the keyboard by itself).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/shortcuts/shortcut_registry.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/forms/open_editors.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../recurrence/recurrence_form.dart';
import '../recurrence/rule_draft.dart';
import '../recurrence/rule_text.dart';
import '../tasks/form/action_row.dart';
import '../tasks/form/form_labels.dart';
import '../tasks/form/form_providers.dart';
import '../tasks/task_display.dart' show estimateText;
import '../tasks/form/task_form_values.dart';
import 'capture_interpret.dart';
import 'capture_launcher.dart';
import 'voice/voice_panel.dart';

/// Project and priority remembered from the last capture, when the user turns
/// "Remember project and priority" on. In memory for the session.
final class CaptureSticky {
  bool enabled = false;
  String? projectId;
  Priority? priority;
}

final captureStickyProvider = Provider<CaptureSticky>((ref) => CaptureSticky());

/// Opens capture; resolves with the prefilled form values when the user chose
/// "More options" (the caller opens the full form), else null.
Future<TaskFormInitial?> showQuickCapture(
  BuildContext context,
  CaptureRequest request,
) {
  final l10n = context.l10n;
  if (request.asSheet) {
    return showTfSheet<TaskFormInitial>(
      context,
      title: l10n.captureTitle,
      dismissLabel: l10n.commonClose,
      builder: (_) => QuickCaptureBody(request: request, asSheet: true),
    );
  }
  // Not through `showTfDialog`: that queues as a modal, and the unsaved-changes
  // dialog of the guard inside capture must be able to open on top of it.
  return tfPushOverlay<TaskFormInitial>(
    context,
    () => tfDialogRoute<TaskFormInitial>(
      context,
      barrierDismissible: true,
      barrierLabel: l10n.commonClose,
      builder: (_) => TfDismissOnEscape(
        child: TfDialog(
          title: l10n.captureTitle,
          maxWidth: 560,
          body: QuickCaptureBody(request: request, asSheet: false),
          actions: const [],
        ),
      ),
    ),
  );
}

class QuickCaptureBody extends ConsumerStatefulWidget {
  const QuickCaptureBody({
    super.key,
    required this.request,
    required this.asSheet,
  });

  final CaptureRequest request;
  final bool asSheet;

  @override
  ConsumerState<QuickCaptureBody> createState() => _QuickCaptureBodyState();
}

class _Picked<T> {
  const _Picked(this.value);
  final T value;
}

/// The text field's controller: draws the words the parser recognised so they
/// stand out from the rest of the title (and never by colour alone: applied
/// words are also underlined). The tokens are set by the state just before
/// each build; one whose span no longer matches the text is ignored, so a
/// stale token can never style the wrong characters.
class _TokenController extends TextEditingController {
  List<ParsedToken> tokens = const [];
  ChipDecisions decisions = ChipDecisions.none;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (tokens.isEmpty || (withComposing && value.isComposingRangeValid)) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    final c = TfColorSet.of(context);
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final t in tokens) {
      if (t.start < cursor ||
          t.end > text.length ||
          text.substring(t.start, t.end) != t.text) {
        continue;
      }
      if (t.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, t.start)));
      }
      final TextStyle? mark = switch (chipStateOf(t, decisions)) {
        TfTokenState.detected || TfTokenState.confirmed => TextStyle(
            backgroundColor: c.infoSoft,
            decoration: TextDecoration.underline,
            decorationColor: c.infoFill,
          ),
        TfTokenState.ambiguous => TextStyle(
            backgroundColor: c.warningSoft,
            decoration: TextDecoration.underline,
            decorationStyle: TextDecorationStyle.dashed,
            decorationColor: c.warningFill,
          ),
        TfTokenState.rejected => null,
      };
      spans.add(TextSpan(text: t.text, style: mark));
      cursor = t.end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
    return TextSpan(style: style, children: spans);
  }
}

/// What saving would write, from the manual chips and the parse chips
/// together. A parsed token that applies wins over the manual choice for its
/// field (the manual chips say so by showing the parsed value).
class _Effective {
  const _Effective({
    required this.title,
    required this.projectId,
    required this.projectLabel,
    required this.projectIsNew,
    required this.pendingProjects,
    required this.tagIds,
    required this.pendingTags,
    this.due,
    this.timeMinute,
    this.estimateMinutes,
    this.priority,
    this.category,
    this.recurrence,
  });

  final String title;
  final String? projectId;
  final String? projectLabel;
  final bool projectIsNew;
  final List<PendingProject> pendingProjects;
  final Set<String> tagIds;
  final List<PendingTag> pendingTags;
  final LocalDate? due;
  final int? timeMinute;
  final int? estimateMinutes;
  final Priority? priority;
  final String? category;
  final RecurrenceHint? recurrence;
}

class _QuickCaptureBodyState extends ConsumerState<QuickCaptureBody> {
  final _title = _TokenController();

  /// Whether the voice panel (ST-12) is open under the field.
  bool _voiceOpen = false;
  final _focus = FocusNode();
  late final TaskParser _parser = TaskParser(clock: ref.read(clockProvider));
  ChipDecisions _decisions = ChipDecisions.none;
  LocalDate? _due;
  String? _projectId;
  Priority? _priority;
  Set<String> _tagIds = {};

  /// Tags made from the picker, by temporary id. Written with the task.
  final Map<String, String> _pendingTags = {};
  bool _sticky = false;
  bool _busy = false;

  late final OpenEditors _editors = ref.read(openEditorsProvider);

  @override
  void initState() {
    super.initState();
    _editors.opened();
    final sticky = ref.read(captureStickyProvider);
    _sticky = sticky.enabled;
    _projectId =
        widget.request.projectId ?? (sticky.enabled ? sticky.projectId : null);
    _priority = sticky.enabled ? sticky.priority : null;
    // A default of where capture was opened (Today: due today). The text and
    // the chips can change it; it is not an edit (the guard asks only about
    // typed words).
    _due = widget.request.dueDate;
    final tag = widget.request.tagId;
    if (tag != null) _tagIds = {tag};
  }

  @override
  void dispose() {
    _editors.closed();
    _title.dispose();
    _focus.dispose();
    super.dispose();
  }

  LocalDate get _today => ref.read(todayProvider);

  // ─── What the text says ────────────────────────────────────────────────

  ParseResult _parse() {
    final projects = ref.read(formProjectsProvider).value ?? const [];
    final tags = ref.read(formTagsProvider).value ?? const [];
    return _parser.parse(
      _title.text,
      projectNames: [
        for (final p in projects)
          if (p.status != ProjectStatus.archived.dbValue) p.name,
      ],
      knownTags: [for (final t in tags) t.name],
    );
  }

  _Effective _effective(ParseResult result) {
    final interp = interpret(result, _decisions);
    final projects = ref.read(formProjectsProvider).value ?? const [];
    final tags = ref.read(formTagsProvider).value ?? const [];

    final names = resolveNames(
      interp,
      projects: projects,
      tags: tags,
      fallbackProjectId: _projectId,
      baseTagIds: _tagIds,
      basePendingTags: [
        for (final e in _pendingTags.entries)
          if (_tagIds.contains(e.key)) PendingTag(tempId: e.key, name: e.value),
      ],
    );

    var due = interp.due ?? _due;
    // A time of day needs a day: "at 4pm" on its own means today.
    if (interp.timeMinute != null && due == null) due = _today;
    return _Effective(
      title: interp.title,
      projectId: names.projectId,
      projectLabel: names.projectLabel,
      projectIsNew: names.projectIsNew,
      pendingProjects: names.pendingProjects,
      tagIds: names.tagIds,
      pendingTags: names.pendingTags,
      due: due,
      timeMinute: interp.timeMinute,
      estimateMinutes: interp.estimateMinutes,
      priority: interp.priority ?? _priority,
      category: interp.category,
      recurrence: interp.recurrence,
    );
  }

  bool _tooLong(_Effective e) => e.title.length > taskTitleMaxLength;
  bool _canAdd(_Effective e) => e.title.isNotEmpty && !_tooLong(e) && !_busy;

  /// The person set a field by hand: the words that were filling it become
  /// plain text again, so the field has one author.
  void _handOver(Set<TokenType> types) {
    final tokens = _parse().tokens.where(
          (t) => types.contains(t.type) && applies(t, _decisions),
        );
    if (tokens.isNotEmpty) _decisions = _decisions.reject(tokens);
  }

  void _closeVoice() {
    if (!mounted) return;
    setState(() => _voiceOpen = false);
    _focus.requestFocus();
  }

  /// Closes capture and opens Settings > Voice input (P15-T10), where voice
  /// is switched on and its model downloaded.
  Future<void> _openVoiceSettings() async {
    final router = GoRouter.maybeOf(context);
    await Navigator.of(context).maybePop();
    router?.go('${destinationPath(TfDestination.settings)}/$voiceSettingsPath');
  }

  /// The confirmed transcript joins what is typed. Nothing is saved: it is
  /// text in the field, with its chips, until the person presses Add.
  void _useVoice(String text) {
    final typed = _title.text.trimRight();
    _title.text = typed.isEmpty ? text : '$typed $text';
    _title.selection = TextSelection.collapsed(offset: _title.text.length);
    _decisions = _decisions.keepOnly(_parse().tokens);
    _closeVoice();
  }

  Future<void> _add({required bool close}) async {
    final parse = _parse();
    final eff = _effective(parse);
    if (!_canAdd(eff)) return;
    final coordinator = ref.read(taskSaveCoordinatorProvider);
    final tasks = ref.read(taskRepositoryProvider);
    final tagRepo = ref.read(tagRepositoryProvider);
    final l10n = context.l10n;
    final title = eff.title;
    final typed = _title.text;
    final decisions = _decisions;
    final scope = TfOverlayScope.maybeOf(context);
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    if (close) {
      // Add-and-close keeps the dialog (and Add disabled) until it is done.
      _busy = true;
    } else {
      // Rapid entry: the field is free for the next title at once, so a key
      // pressed while this one saves lands in an empty field, not after the
      // old text. A failure puts the old text back (below).
      _title.clear();
      _decisions = ChipDecisions.none;
    }
    setState(() {});
    final draft = TaskDraft(
      title: title,
      projectId: eff.projectId,
      priority: eff.priority ?? Priority.medium,
      dueDate: eff.due,
      dueTimeMinute: eff.timeMinute,
      estimateMinutes: eff.estimateMinutes,
      category: eff.category,
      tagIds: eff.tagIds,
      pendingProjects: eff.pendingProjects,
      pendingTags: eff.pendingTags,
    );
    TaskBundle? saved;
    final ok = await runWrite(
      context,
      ref,
      where: 'capture.add',
      message: l10n.captureFailed,
      revert: () {
        _busy = false;
        if (!close) {
          // Nothing typed since: the text comes back as it was, with what
          // the person had decided about its chips. Something typed since:
          // both are kept, the failed one first.
          final now = _title.text;
          if (now.trim().isEmpty) {
            _title.text = typed;
            _decisions = decisions;
          } else {
            _title.text = '$typed $now';
          }
          _title.selection = TextSelection.collapsed(
            offset: _title.text.length,
          );
        }
        if (mounted) setState(() {});
      },
      write: () async {
        saved = await coordinator.create(draft);
      },
    );
    _busy = false;
    if (!mounted) return;
    if (!ok) return;
    final id = saved!.task.id;
    final hlc = saved!.task.hlc;
    showUndoToast(
      context,
      ref,
      message: l10n.captureAdded(title),
      debugLabel: 'capture add',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await tasks.find(id))?.hlc == hlc,
        undo: () async {
          await tasks.delete(id);
        },
      ),
    );
    final repeat = eff.recurrence;
    if (repeat != null && scope != null) {
      // The rule form is the one place a repeat is made: offer it, prefilled
      // with what was typed. The overlay may be gone by then, so it opens
      // over the root navigator.
      final prefill = ruleDraftFor(repeat, from: eff.due ?? _today);
      scope.showToast(
        TfToastData(
          message: l10n.capparseRepeatOffer(
            frequencyName(l10n, repeat.frequency),
          ),
          dismissLabel: l10n.commonDismiss,
          actionLabel: l10n.capparseRepeatAction,
          onAction: () => unawaited(
            openRecurrenceForm(rootContext, taskId: id, prefill: prefill),
          ),
        ),
      );
    }
    final sticky = ref.read(captureStickyProvider);
    sticky.enabled = _sticky;
    if (_sticky) {
      sticky.projectId = _projectId;
      sticky.priority = _priority;
    } else {
      sticky.projectId = null;
      sticky.priority = null;
    }
    if (close) {
      Navigator.of(context).pop();
      return;
    }
    // The tags made for this task exist now; the next task starts clean of
    // what the text said but keeps the chips chosen by hand (their real ids).
    final keep = {
      for (final e in _pendingTags.entries)
        if (_tagIds.contains(e.key)) e.value.toLowerCase(),
    };
    final real = _tagIds.where((i) => !_pendingTags.containsKey(i)).toSet();
    final made = keep.isEmpty ? const <TagRow>[] : await tagRepo.list();
    if (!mounted) return;
    _tagIds = {
      ...real,
      for (final t in made)
        if (keep.contains(t.name.toLowerCase())) t.id,
    };
    _pendingTags.clear();
    setState(() {});
    _focus.requestFocus();
  }

  void _more() {
    final eff = _effective(_parse());
    final tagIds = <String>{};
    final pendingTags = <String, String>{};
    for (final id in eff.tagIds) {
      final pending = eff.pendingTags.where((p) => p.tempId == id);
      if (pending.isEmpty) {
        tagIds.add(id);
      } else {
        pendingTags[id] = pending.first.name;
        tagIds.add(id);
      }
    }
    Navigator.of(context).pop(TaskFormInitial(
      title: eff.title,
      // A project that does not exist yet is not carried: the form creates
      // none from a name.
      projectId: eff.projectIsNew ? null : eff.projectId,
      priority: eff.priority,
      dueDate: eff.due,
      dueTimeMinute: eff.timeMinute,
      tagIds: tagIds,
      pendingTags: pendingTags,
      carried: true,
    ));
  }

  Future<_Picked<T>?> _pick<T>(
    BuildContext anchor,
    String label,
    Widget Function(TfPickerClose<_Picked<T>> close) panel,
  ) async {
    return showTfAdaptivePicker<_Picked<T>>(
      context,
      anchor: anchor,
      semanticLabel: label,
      closeLabel: context.l10n.taskFormPickerClose,
      title: label,
      builder: (ctx, close) => panel(close),
    );
  }

  Future<void> _pickDate(BuildContext anchor) async {
    final l10n = context.l10n;
    final current = _effective(_parse()).due;
    final picked = await _pick<TfDate?>(
      anchor,
      l10n.captureDuePick,
      (close) => TfDatePickerPanel(
        labels: datePickerLabels(context),
        today: tfToday(_today),
        selected: toTfDate(current),
        autofocus: true,
        onPicked: (d) => close(_Picked(d)),
      ),
    );
    // Dismissing reports nothing; choosing "No date" reports a null date.
    if (!mounted || picked == null) return;
    setState(() {
      _handOver({TokenType.date, TokenType.time});
      _due = fromTfDate(picked.value);
    });
  }

  Future<void> _pickProject(BuildContext anchor) async {
    final l10n = context.l10n;
    final projects =
        ref.read(formProjectsProvider).value ?? const <ProjectRow>[];
    final current = _effective(_parse()).projectId;
    final picked = await _pick<String?>(
      anchor,
      l10n.captureProject,
      (close) => TfEntityPickerPanel<String>(
        options: [
          for (final p in projects)
            if (p.status != ProjectStatus.archived.dbValue)
              TfEntityOption(value: p.id, label: p.name),
        ],
        selected: current == null || current.startsWith('pending-')
            ? const []
            : [current],
        labels: projectPickerLabels(context),
        onChanged: (v) => close(_Picked(v.isEmpty ? null : v.first)),
      ),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _handOver({TokenType.project});
      _projectId = picked.value;
    });
  }

  Future<void> _pickPriority(BuildContext anchor) async {
    final l10n = context.l10n;
    final current = _effective(_parse()).priority;
    final picked = await _pick<Priority>(
      anchor,
      l10n.capturePriority,
      (close) => TfEntityPickerPanel<Priority>(
        searchable: false,
        options: [
          for (final p in Priority.values)
            TfEntityOption.priority(p, priorityLevel(p), priorityName(l10n, p)),
        ],
        selected: current == null ? const [] : [current],
        labels: TfEntityPickerLabels(
          searchHint: l10n.capturePriority,
          searchLabel: l10n.capturePriority,
          noResults: l10n.capturePriority,
          emptyOptions: l10n.capturePriority,
          pickerLabel: l10n.capturePriority,
          closeLabel: l10n.taskFormPickerClose,
          loadingLabel: l10n.commonLoading,
          doneLabel: l10n.taskFormPickerDone,
        ),
        onChanged: (v) {
          if (v.isNotEmpty) close(_Picked(v.first));
        },
      ),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _handOver({TokenType.priority});
      _priority = picked.value;
    });
  }

  Future<void> _pickTags(BuildContext anchor) async {
    final l10n = context.l10n;
    final tags = ref.read(formTagsProvider).value ?? const <TagRow>[];
    var selected = _tagIds.toList();
    await _pick<void>(
      anchor,
      l10n.captureTags,
      (close) => TfEntityPickerPanel<String>(
        multiple: true,
        options: [
          for (final t in tags) TfEntityOption(value: t.id, label: t.name),
          for (final e in _pendingTags.entries)
            TfEntityOption(value: e.key, label: e.value),
        ],
        selected: selected,
        labels: tagPickerLabels(context),
        onChanged: (v) => selected = v,
        onDone: () => close(const _Picked<void>(null)),
        // Nothing is written here: the tag is made with the task on Add.
        onCreate: (name) async {
          final clean = name.trim();
          if (clean.isEmpty) return null;
          final id = newPendingId('tag');
          _pendingTags[id] = clean;
          return TfEntityOption(value: id, label: clean);
        },
      ),
    );
    if (!mounted) return;
    setState(() => _tagIds = selected.toSet());
  }

  // ─── The parse chips ───────────────────────────────────────────────────

  String _typeName(AppLocalizations l10n, ParsedToken t) => switch (t.type) {
        TokenType.date => l10n.capparseTypeDate,
        TokenType.time => l10n.capparseTypeTime,
        TokenType.estimate => l10n.capparseTypeEstimate,
        TokenType.priority => l10n.capparseTypePriority,
        TokenType.project => l10n.capparseTypeProject,
        TokenType.tag => l10n.capparseTypeTag,
        TokenType.category => l10n.capparseTypeCategory,
        TokenType.recurrence => l10n.capparseTypeRepeat,
      };

  String _valueText(BuildContext context, ParsedToken t) {
    final l10n = context.l10n;
    switch (t.type) {
      case TokenType.date:
        final d = t.value as LocalDate;
        if (d == _today) return l10n.captureDueToday;
        if (d == _today.addDays(1)) return l10n.captureDueTomorrow;
        return dateText(context, d);
      case TokenType.time:
        final m = t.value as int;
        return MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay(hour: m ~/ 60, minute: m % 60),
          alwaysUse24HourFormat: uses24Hour(context),
        );
      case TokenType.estimate:
        return estimateText(l10n, t.value as int) ?? t.text;
      case TokenType.priority:
        return priorityName(l10n, t.value as Priority);
      case TokenType.project:
        return t.match == TokenMatch.unknown
            ? l10n.capparseNewProject(t.value as String)
            : t.value as String;
      case TokenType.tag:
      case TokenType.category:
        return t.text;
      case TokenType.recurrence:
        return frequencyName(l10n, (t.value as RecurrenceHint).frequency);
    }
  }

  Future<void> _choose(BuildContext anchor, ParsedToken t) async {
    final l10n = context.l10n;
    final keep = TfMenuItem(
      label: l10n.capparseKeepText,
      onSelected: () => setState(() => _decisions = _decisions.reject([t])),
    );
    final value = _valueText(context, t);
    final List<TfMenuEntry> entries;
    if (t.type == TokenType.project && t.match == TokenMatch.ambiguous) {
      entries = [
        for (final name in t.candidates)
          TfMenuItem(
            label: name,
            onSelected: () => setState(
              () => _decisions = _decisions.confirm(t, projectName: name),
            ),
          ),
        const TfMenuDivider(),
        keep,
      ];
    } else if (t.type == TokenType.project) {
      entries = [
        TfMenuItem(
          label: l10n.capparseCreateProject(t.value as String),
          onSelected: () => setState(() => _decisions = _decisions.confirm(t)),
        ),
        const TfMenuDivider(),
        keep,
      ];
    } else {
      entries = [
        TfMenuItem(
          label: l10n.capparseUseReading(value),
          onSelected: () => setState(() => _decisions = _decisions.confirm(t)),
        ),
        const TfMenuDivider(),
        keep,
      ];
    }
    await showTfMenu(
      anchor,
      entries: entries,
      semanticLabel: l10n.capparseChoiceMenu(_typeName(l10n, t)),
    );
  }

  Widget _chip(BuildContext context, ParsedToken t) {
    final l10n = context.l10n;
    final state = chipStateOf(t, _decisions);
    final type = _typeName(l10n, t);
    final value = _valueText(context, t);
    final stateText = switch (state) {
      TfTokenState.detected => l10n.capparseStateDetected,
      TfTokenState.confirmed => l10n.capparseStateConfirmed,
      TfTokenState.rejected => l10n.capparseStateRejected,
      TfTokenState.ambiguous => l10n.capparseStateChoose,
    };
    final hint = switch (state) {
      TfTokenState.detected => l10n.capparseHintDetected,
      TfTokenState.confirmed => l10n.capparseHintConfirmed,
      TfTokenState.rejected => l10n.capparseHintRejected,
      TfTokenState.ambiguous => l10n.capparseHintChoose,
    };
    return Builder(
      builder: (anchor) => TfParsedTokenChip(
        key: ValueKey('capture-chip-${tokenKey(t)}'),
        type: chipTypeOf(t.type),
        state: state,
        label: value,
        semanticLabel: l10n.capparseChipSemantic(type, value, stateText, hint),
        rejectLabel: l10n.capparseRemove(type),
        onPrimary: switch (state) {
          TfTokenState.detected => () =>
              setState(() => _decisions = _decisions.confirm(t)),
          TfTokenState.confirmed => null,
          TfTokenState.rejected => () =>
              setState(() => _decisions = _decisions.restore(t)),
          TfTokenState.ambiguous => () => unawaited(_choose(anchor, t)),
        },
        onReject: () => setState(() => _decisions = _decisions.reject([t])),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final projects = ref.watch(formProjectsProvider).value;
    final tags = ref.watch(formTagsProvider).value;
    final parse = _parse();
    final eff = _effective(parse);
    // The text field draws the words the parser found.
    _title
      ..tokens = parse.tokens
      ..decisions = _decisions;
    String? projectName = eff.projectLabel;
    for (final p in projects ?? const <ProjectRow>[]) {
      if (p.id == eff.projectId) projectName = p.name;
    }
    final tagNames = [
      for (final t in tags ?? const <TagRow>[])
        if (eff.tagIds.contains(t.id)) t.name,
      for (final p in eff.pendingTags) p.name,
    ];
    final today = _today;
    final tomorrow = today.addDays(1);
    final due = eff.due;
    final customDue = due != null && due != today && due != tomorrow;

    final typedSomething = _title.text.trim().isNotEmpty;
    final String? reason = !typedSomething
        ? l10n.captureBlank
        : eff.title.isEmpty
            ? l10n.capparseNeedsTitle
            : null;
    final chips = Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s3,
      children: [
        TfChip.selectable(
          key: const ValueKey('capture-due-today'),
          label: l10n.captureDueToday,
          selected: due == today,
          onSelectedChanged: (on) => setState(() {
            _handOver({TokenType.date, TokenType.time});
            _due = on ? today : null;
          }),
        ),
        TfChip.selectable(
          key: const ValueKey('capture-due-tomorrow'),
          label: l10n.captureDueTomorrow,
          selected: due == tomorrow,
          onSelectedChanged: (on) => setState(() {
            _handOver({TokenType.date, TokenType.time});
            _due = on ? tomorrow : null;
          }),
        ),
        Builder(
          builder: (ctx) => TfChip.selectable(
            key: const ValueKey('capture-due-pick'),
            label: customDue ? dateText(context, due) : l10n.captureDuePick,
            selected: customDue,
            onSelectedChanged: (_) => unawaited(_pickDate(ctx)),
          ),
        ),
        Builder(
          builder: (ctx) => TfChip.selectable(
            key: const ValueKey('capture-project'),
            label: projectName ?? l10n.captureProject,
            selected: projectName != null,
            onSelectedChanged: (_) => unawaited(_pickProject(ctx)),
          ),
        ),
        Builder(
          builder: (ctx) => TfChip.selectable(
            key: const ValueKey('capture-priority'),
            label: eff.priority == null
                ? l10n.capturePriority
                : priorityName(l10n, eff.priority!),
            selected: eff.priority != null,
            onSelectedChanged: (_) => unawaited(_pickPriority(ctx)),
          ),
        ),
        Builder(
          builder: (ctx) => TfChip.selectable(
            key: const ValueKey('capture-tags'),
            label: tagNames.isEmpty ? l10n.captureTags : tagNames.join(', '),
            selected: tagNames.isNotEmpty,
            onSelectedChanged: (_) => unawaited(_pickTags(ctx)),
          ),
        ),
      ],
    );

    final muted =
        Theme.of(context).textTheme.bodySmall?.copyWith(color: c.textMuted);
    final parsedBlock = parse.tokens.isEmpty
        ? null
        : Semantics(
            container: true,
            label: l10n.capparseHeading,
            child: DecoratedBox(
              key: const ValueKey('capture-parsed'),
              decoration: BoxDecoration(
                color: c.surfaceSubtle,
                borderRadius: BorderRadius.circular(TfRadius.md),
              ),
              child: Padding(
                padding: const EdgeInsets.all(TfSpacing.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.capparseHeading, style: muted),
                    const SizedBox(height: TfSpacing.s3),
                    Wrap(
                      spacing: TfSpacing.s3,
                      runSpacing: TfSpacing.s3,
                      children: [
                        for (final t in parse.tokens) _chip(context, t),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
    final form = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfTextField(
          key: const ValueKey('capture-title'),
          controller: _title,
          focusNode: _focus,
          autofocus: true,
          hintText: l10n.captureInputHint,
          semanticLabel: l10n.captureInputLabel,
          errorText: _tooLong(eff)
              ? l10n.taskFormErrTitleTooLong(taskTitleMaxLength)
              : null,
          reserveErrorSpace: false,
          textInputAction: TextInputAction.done,
          inputFormatters: titleFormatters,
          contentDirection: true,
          foldPastedLineBreaks: true,
          onChanged: (_) => setState(() {
            _decisions = _decisions.keepOnly(_parse().tokens);
          }),
          onSubmitted: (_) => unawaited(_add(close: false)),
        ),
        if (!typedSomething) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(l10n.capparseTeach, style: muted),
        ],
        if (parsedBlock != null) ...[
          const SizedBox(height: TfSpacing.s4),
          parsedBlock,
        ],
        if (typedSomething && eff.title.isEmpty) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.capparseNeedsTitle,
            key: const ValueKey('capture-needs-title'),
            style: muted,
          ),
        ],
        const SizedBox(height: TfSpacing.s2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.tertiary(
              key: const ValueKey('capture-voice'),
              label: l10n.voiceMic,
              onPressed:
                  _voiceOpen ? null : () => setState(() => _voiceOpen = true),
            ),
          ),
        ),
        if (_voiceOpen) ...[
          const SizedBox(height: TfSpacing.s3),
          VoiceCapturePanel(
            key: const ValueKey('capture-voice-panel'),
            language: Localizations.localeOf(context).toLanguageTag(),
            onClose: _closeVoice,
            onUse: _useVoice,
            onOpenVoiceSettings: _openVoiceSettings,
          ),
        ],
        const SizedBox(height: TfSpacing.s4),
        chips,
        const SizedBox(height: TfSpacing.s4),
        Text(
          eff.projectIsNew
              ? l10n.capparseDestinationNew(projectName ?? '')
              : projectName == null
                  ? l10n.captureDestinationInbox
                  : l10n.captureDestinationProject(projectName),
          style: muted,
        ),
        const SizedBox(height: TfSpacing.s3),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfCheckbox(
              key: const ValueKey('capture-sticky'),
              value: _sticky,
              label: l10n.captureSticky,
              onChanged: (v) => setState(() => _sticky = v ?? false),
            )),
        if (!widget.asSheet) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(l10n.captureKeys, style: muted),
        ],
        const SizedBox(height: TfSpacing.s5),
        ActionRow(
          children: [
            TfButton.tertiary(
              key: const ValueKey('capture-more'),
              label: l10n.captureMore,
              onPressed: _busy ? null : _more,
            ),
            TfButton.secondary(
              key: const ValueKey('capture-close'),
              label: l10n.captureClose,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            TfButton.primary(
              key: const ValueKey('capture-add'),
              label: l10n.captureAdd,
              disabledReason: reason,
              onPressed: _canAdd(eff) ? () => _add(close: false) : null,
            ),
          ],
        ),
      ],
    );

    return UnsavedGuard(
      dirty: typedSomething,
      child: CallbackShortcuts(
        bindings: {
          for (final a in AppShortcutRegistry.formSave.activators)
            a: () => unawaited(_add(close: true)),
        },
        child: Padding(
          padding: widget.asSheet
              ? const EdgeInsets.fromLTRB(
                  TfSpacing.s5, 0, TfSpacing.s5, TfSpacing.s5)
              : EdgeInsets.zero,
          child: form,
        ),
      ),
    );
  }
}
