/// Modal dialogs, C-44, O-01 to O-05.
///
/// Five ready-made kinds, all queued so only one is ever open:
///  * [showTfConfirmDialog]: a question, cancel, confirm (O-01);
///  * [showTfDestructiveDialog]: states the consequence with real counts,
///    cancel focused first (O-02);
///  * [showTfTypedConfirmDialog]: confirm stays disabled until a phrase is
///    typed (O-03);
///  * [showTfUnsavedChangesDialog]: discard, cancel, save (O-04);
///  * [showTfProgressDialog]: operation name, determinate progress, count and
///    cancel (O-05).
///
/// [TfDialog] is the shell they share, and [showTfDialog] queues any content
/// (a form) in it. Escape and Android back dismiss every dialog except the
/// blocking one, where they ask it to cancel instead. A scrim tap never
/// dismisses a destructive, typed, unsaved-changes or progress dialog
/// (03 section 1: explicit action only).
///
/// Quiet by design: no icon in a tinted circle, a plain title in Inter, one
/// primary action, the destructive action in the danger fill.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../foundation/density_scope.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../foundation/overlay_route.dart';
import '../tokens/motion.dart';
import 'button.dart';
import 'overlay_scope.dart';
import 'skeleton.dart';
import 'text_field.dart';
import 'validation_message.dart';

/// How far a dialog rises while it fades in.
const double tfDialogRise = 8;

/// Wraps [builder]'s content so it keeps the theme and density of [context]
/// even though the route sits under the navigator, and animates it in as a
/// dialog: a short rise and fade, or a 100ms crossfade when motion is reduced.
Route<T> tfDialogRoute<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = false,
  String? barrierLabel,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final density = TfDensityScope.of(context);
  final motion = TfMotion.of(context);
  final colors = TfColorSet.of(context);
  return TfOverlayRoute<T>(
    reverseDuration: motion.base,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: colors.scrim,
    transitionDuration: motion.slow,
    pageBuilder: (ctx, _, __) => themes.wrap(
      TfDensityScope(
        density: density,
        child: SafeArea(child: Builder(builder: builder)),
      ),
    ),
    transitionBuilder: (ctx, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: motion.emphasized,
        reverseCurve: motion.exit,
      );
      // A fade with a short rise (a few pixels, never a slide across the
      // screen); reduced motion keeps the fade only.
      return FadeTransition(
        opacity: curved,
        child: motion.allowsMovement
            ? AnimatedBuilder(
                animation: curved,
                child: child,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, (1 - curved.value) * tfDialogRise),
                  child: child,
                ),
              )
            : child,
      );
    },
  );
}

/// Queues [builder] as the next modal dialog and resolves with what it pops.
/// Focus returns to the trigger afterwards.
Future<T?> showTfDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = false,
  String? barrierLabel,
}) =>
    tfPushOverlay<T>(
      context,
      () => tfDialogRoute<T>(
        context,
        builder: builder,
        barrierDismissible: barrierDismissible,
        barrierLabel: barrierLabel,
      ),
      modal: true,
    );

TextStyle _titleStyle(BuildContext context) {
  final base = Theme.of(context).textTheme.bodyLarge!;
  return base.copyWith(
    fontWeight: FontWeight.w600,
    fontVariations: const [FontVariation.weight(600)],
    height: 1.4,
  );
}

/// The shell: surface, title, scrollable content, an optional error line, a
/// busy bar and a right-aligned action row.
///
/// [actions] are laid out in order, so put the primary action last. When the
/// content is taller than the window it scrolls and the actions stay put.
final class TfDialog extends StatelessWidget {
  const TfDialog({
    required this.title,
    required this.actions,
    this.message,
    this.body,
    this.errorText,
    this.busy = false,
    this.busyLabel,
    this.maxWidth = 480,
    super.key,
  }) : assert(!busy || busyLabel != null, 'a busy dialog needs a busyLabel');

  final String title;
  final String? message;

  /// Extra content under [message]: a form, a counts list.
  final Widget? body;

  /// With-error state: a specific reason shown above the actions.
  final String? errorText;

  /// Submitting state: shows an indeterminate bar. Disable the actions
  /// yourself while busy.
  final bool busy;
  final String? busyLabel;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: TfSpacing.s5,
          end: TfSpacing.s5,
          top: TfSpacing.s5,
          bottom: TfSpacing.s5 + media.viewInsets.bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: title,
            // The shadow is the outer layer: drawn inside the Material it would
            // wash over the surface.
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(TfRadius.xl),
                boxShadow: TfElevation.high,
              ),
              child: Material(
                color: c.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TfRadius.xl),
                  side: BorderSide(color: c.borderDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(TfSpacing.s6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ExcludeSemantics(
                        child: Text(title, style: _titleStyle(context)),
                      ),
                      const SizedBox(height: TfSpacing.s3),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (message != null)
                                Text(
                                  message!,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: c.textSecondary,
                                  ),
                                ),
                              if (body != null) ...[
                                if (message != null)
                                  const SizedBox(height: TfSpacing.s5),
                                body!,
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: TfSpacing.s4),
                        TfValidationMessage(
                          kind: TfValidationKind.error,
                          message: errorText!,
                        ),
                      ],
                      if (busy) ...[
                        const SizedBox(height: TfSpacing.s4),
                        TfProgressBar(semanticLabel: busyLabel!),
                      ],
                      const SizedBox(height: TfSpacing.s6),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: TfSpacing.s3,
                        runSpacing: TfSpacing.s3,
                        // A button fills the width it is offered; fit each to its
                        // label so the row reads as a row.
                        children: [
                          for (final a in actions) IntrinsicWidth(child: a),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One line of a destructive dialog's consequence list.
@immutable
final class TfConsequence {
  const TfConsequence({required this.label, required this.count});

  /// What is affected, for example "Tasks".
  final String label;

  /// The real number, already formatted, for example "47".
  final String count;
}

/// The counts a destructive confirm states: label on the left, figure on the
/// right in tabular numerals. The numbers must come from the same walk that
/// does the deletion (04 section 5.3.3).
final class TfConsequenceList extends StatelessWidget {
  const TfConsequenceList({required this.items, super.key});

  final List<TfConsequence> items;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.bodyMedium!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TfSpacing.s4,
          vertical: TfSpacing.s3,
        ),
        child: Column(
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(item.label, style: style)),
                    const SizedBox(width: TfSpacing.s4),
                    Text(
                      item.count,
                      style: style.copyWith(
                        fontWeight: FontWeight.w600,
                        fontVariations: const [FontVariation.weight(600)],
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// O-01. Resolves true when confirmed; false for cancel, Escape and back.
Future<bool> showTfConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
}) async {
  final result = await showTfDialog<bool>(
    context,
    barrierDismissible: true,
    barrierLabel: cancelLabel,
    builder: (ctx) => TfDialog(
      title: title,
      message: message,
      actions: [
        TfButton.secondary(
          label: cancelLabel,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        TfButton.primary(
          label: confirmLabel,
          autofocus: true,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ).withEscape(),
  );
  return result ?? false;
}

/// O-02. [message] states the consequence ("This deletes 47 tasks."),
/// [consequences] lists the real counts. Cancel has focus first, so Enter
/// never destroys anything. Resolves true only on the destructive action.
Future<bool> showTfDestructiveDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  List<TfConsequence> consequences = const [],
}) async {
  final result = await showTfDialog<bool>(
    context,
    builder: (ctx) => TfDialog(
      title: title,
      message: message,
      body:
          consequences.isEmpty ? null : TfConsequenceList(items: consequences),
      actions: [
        TfButton.secondary(
          label: cancelLabel,
          autofocus: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        TfButton.destructive(
          label: confirmLabel,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ).withEscape(),
  );
  return result ?? false;
}

/// O-03. The confirm button is disabled, with [disabledReason], until the
/// field holds [phrase] (compared after trimming; case-insensitively unless
/// [caseSensitive]). Enter in the field confirms once it matches.
Future<bool> showTfTypedConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String phrase,
  required String fieldLabel,
  required String disabledReason,
  required String confirmLabel,
  required String cancelLabel,
  List<TfConsequence> consequences = const [],
  bool caseSensitive = false,
}) async {
  final result = await showTfDialog<bool>(
    context,
    builder: (ctx) => _TypedConfirm(
      title: title,
      message: message,
      phrase: phrase,
      fieldLabel: fieldLabel,
      disabledReason: disabledReason,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      consequences: consequences,
      caseSensitive: caseSensitive,
    ).withEscape(),
  );
  return result ?? false;
}

final class _TypedConfirm extends StatefulWidget {
  const _TypedConfirm({
    required this.title,
    required this.message,
    required this.phrase,
    required this.fieldLabel,
    required this.disabledReason,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.consequences,
    required this.caseSensitive,
  });

  final String title;
  final String message;
  final String phrase;
  final String fieldLabel;
  final String disabledReason;
  final String confirmLabel;
  final String cancelLabel;
  final List<TfConsequence> consequences;
  final bool caseSensitive;

  @override
  State<_TypedConfirm> createState() => _TypedConfirmState();
}

final class _TypedConfirmState extends State<_TypedConfirm> {
  final TextEditingController _text = TextEditingController();

  bool get _matches {
    final typed = _text.text.trim();
    return widget.caseSensitive
        ? typed == widget.phrase
        : typed.toLowerCase() == widget.phrase.toLowerCase();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _confirm() {
    if (_matches) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => TfDialog(
        title: widget.title,
        message: widget.message,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.consequences.isNotEmpty) ...[
              TfConsequenceList(items: widget.consequences),
              const SizedBox(height: TfSpacing.s5),
            ],
            TfTextField(
              controller: _text,
              autofocus: true,
              semanticLabel: widget.fieldLabel,
              hintText: widget.fieldLabel,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _confirm(),
              reserveErrorSpace: false,
            ),
          ],
        ),
        actions: [
          TfButton.secondary(
            label: widget.cancelLabel,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TfButton.destructive(
            label: widget.confirmLabel,
            disabledReason: widget.disabledReason,
            onPressed: _matches ? _confirm : null,
          ),
        ],
      );
}

enum TfUnsavedChoice { discard, cancel, save }

/// O-04. Escape and back mean [TfUnsavedChoice.cancel]: keep editing. A scrim
/// tap does nothing (explicit action only, 03 section 1). Pass a null [saveLabel] for a form that cannot save from here.
Future<TfUnsavedChoice> showTfUnsavedChangesDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String discardLabel,
  required String cancelLabel,
  String? saveLabel,
}) async {
  final result = await showTfDialog<TfUnsavedChoice>(
    context,
    builder: (ctx) => TfDialog(
      title: title,
      message: message,
      actions: [
        TfButton.tertiary(
          underline: false,
          label: discardLabel,
          onPressed: () => Navigator.of(ctx).pop(TfUnsavedChoice.discard),
        ),
        TfButton.secondary(
          label: cancelLabel,
          autofocus: saveLabel == null,
          onPressed: () => Navigator.of(ctx).pop(TfUnsavedChoice.cancel),
        ),
        if (saveLabel != null)
          TfButton.primary(
            label: saveLabel,
            autofocus: true,
            onPressed: () => Navigator.of(ctx).pop(TfUnsavedChoice.save),
          ),
      ],
    ).withEscape(),
  );
  return result ?? TfUnsavedChoice.cancel;
}

/// A snapshot of a long operation.
@immutable
final class TfProgress {
  const TfProgress({this.done, this.total, this.detail});

  final int? done;
  final int? total;

  /// The count, formatted by the caller, for example "3 of 12 files".
  final String? detail;

  /// 0..1 when both counts are known and positive, else null (indeterminate).
  double? get fraction {
    final d = done;
    final t = total;
    if (d == null || t == null || t <= 0) return null;
    return (d / t).clamp(0.0, 1.0);
  }
}

/// Controls a dialog opened by [showTfProgressDialog].
final class TfProgressDialogHandle {
  TfProgressDialogHandle._(TfProgress initial)
      : _progress = ValueNotifier<TfProgress>(initial);

  final ValueNotifier<TfProgress> _progress;
  final Completer<void> _closed = Completer<void>();
  Route<void>? _route;
  bool _closeRequested = false;

  /// Completes when the dialog has gone, however it went.
  Future<void> get closed => _closed.future;

  /// Whether the user asked to cancel.
  final ValueNotifier<bool> cancelRequested = ValueNotifier<bool>(false);

  void update(TfProgress progress) => _progress.value = progress;

  /// Closes the dialog. Safe to call before it has opened (it waits behind
  /// another modal) and more than once.
  void close() {
    _closeRequested = true;
    final route = _route;
    if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }
}

/// O-05. Blocks the UI while [title]'s operation runs. Shows the count and a
/// percentage, and a cancel button that calls [onCancel] and then reads
/// [cancellingLabel] until the caller calls [TfProgressDialogHandle.close].
/// Escape and back are treated as cancel.
TfProgressDialogHandle showTfProgressDialog(
  BuildContext context, {
  required String title,
  required String cancelLabel,
  required String cancellingLabel,
  required VoidCallback onCancel,
  String? message,
  TfProgress initial = const TfProgress(),
}) {
  final handle = TfProgressDialogHandle._(initial);
  unawaited(
    tfPushOverlay<void>(
      context,
      () {
        final route = tfDialogRoute<void>(
          context,
          builder: (ctx) => _ProgressBody(
            handle: handle,
            title: title,
            message: message,
            cancelLabel: cancelLabel,
            cancellingLabel: cancellingLabel,
            onCancel: onCancel,
          ),
        );
        handle._route = route;
        return route;
      },
      modal: true,
    ).whenComplete(() {
      handle._route = null;
      if (!handle._closed.isCompleted) handle._closed.complete();
    }),
  );
  return handle;
}

final class _ProgressBody extends StatelessWidget {
  const _ProgressBody({
    required this.handle,
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.cancellingLabel,
    required this.onCancel,
  });

  final TfProgressDialogHandle handle;
  final String title;
  final String? message;
  final String cancelLabel;
  final String cancellingLabel;
  final VoidCallback onCancel;

  void _cancel() {
    if (handle.cancelRequested.value) return;
    handle.cancelRequested.value = true;
    onCancel();
  }

  @override
  Widget build(BuildContext context) {
    if (handle._closeRequested) {
      // Closed while still queued: leave as soon as there is a frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
    }
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.bodyMedium!;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: TfDismissOnEscape(
        onEscape: _cancel,
        child: ValueListenableBuilder<bool>(
          valueListenable: handle.cancelRequested,
          builder: (context, cancelling, _) =>
              ValueListenableBuilder<TfProgress>(
            valueListenable: handle._progress,
            builder: (context, progress, _) {
              final fraction = progress.fraction;
              return TfDialog(
                title: title,
                message: message,
                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TfProgressBar(value: fraction, semanticLabel: title),
                    const SizedBox(height: TfSpacing.s3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            progress.detail ?? '',
                            style: style.copyWith(color: c.textSecondary),
                          ),
                        ),
                        if (fraction != null)
                          Text(
                            '${(fraction * 100).round()}%',
                            style: style.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                actions: [
                  TfButton.secondary(
                    label: cancelling ? cancellingLabel : cancelLabel,
                    autofocus: true,
                    onPressed: cancelling ? null : _cancel,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

extension on Widget {
  /// Escape pops the dialog (a normal dismissal).
  Widget withEscape() => TfDismissOnEscape(child: this);
}
