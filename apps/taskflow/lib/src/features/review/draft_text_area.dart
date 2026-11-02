/// A text area that saves what is typed as it is typed (S-05, S-31).
///
/// A ritual or a review is long text the person may spend minutes on, so
/// nothing waits for a "Save" press: the text is written a moment after the
/// last key, when the app goes to the background, and, last of all, when the
/// field is torn down (back navigation, switching step, closing the screen).
/// Leaving never loses what was typed.
///
/// The field never overwrites typed text with a stored value. When the stored
/// value changes underneath (another device synced) and the person has
/// unsaved typing, the typing stays and is written on the next save; the
/// repositories' Class 6 handling keeps the other text as the conflict loser.
/// When there is nothing unsaved the field follows the stored value.
///
/// Writes are serialised: a save never starts while the previous one runs, and
/// a failed save leaves the text in place, says so, and offers a retry.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// Saves [text]; throws when the write fails.
typedef DraftSave = Future<void> Function(String text);

/// How long after the last key the text is written.
const Duration draftSaveDelay = Duration(milliseconds: 600);

class DraftTextArea extends StatefulWidget {
  const DraftTextArea({
    super.key,
    required this.stored,
    required this.save,
    required this.label,
    this.hint,
    this.onError,
    this.autofocus = false,
    this.epoch = 0,
  });

  /// What is stored now (null when nothing is).
  final String? stored;

  final DraftSave save;

  /// The accessible name of the field.
  final String label;
  final String? hint;

  /// Reports a failed save (the field itself shows a calm line).
  final void Function(Object error, StackTrace stack)? onError;
  final bool autofocus;

  /// Changing this drops anything typed and unsaved and reloads [stored]:
  /// the parent bumps it when the draft is discarded, so typing that was
  /// still waiting to be written is not written back.
  final int epoch;

  @override
  State<DraftTextArea> createState() => _DraftTextAreaState();
}

enum _Status { idle, pending, saving, saved, failed }

class _DraftTextAreaState extends State<DraftTextArea>
    with WidgetsBindingObserver {
  late final TextEditingController _controller =
      TextEditingController(text: widget.stored ?? '');
  Timer? _timer;
  String _lastSaved = '';
  _Status _status = _Status.idle;
  Future<void> _chain = Future<void>.value();

  // Captured so the final save can still run once the widget is gone.
  late final DraftSave _save = widget.save;
  late final void Function(Object, StackTrace)? _onError = widget.onError;

  @override
  void initState() {
    super.initState();
    _lastSaved = widget.stored ?? '';
    WidgetsBinding.instance.addObserver(this);
  }

  bool get _dirty => _controller.text != _lastSaved;

  @override
  void didUpdateWidget(DraftTextArea old) {
    super.didUpdateWidget(old);
    if (widget.epoch != old.epoch) {
      _timer?.cancel();
      final stored = widget.stored ?? '';
      _controller.value = TextEditingValue(
        text: stored,
        selection: TextSelection.collapsed(offset: stored.length),
      );
      _lastSaved = stored;
      _status = _Status.idle;
      return;
    }
    final stored = widget.stored ?? '';
    if (stored != (old.stored ?? '') && !_dirty && _status != _Status.saving) {
      // Nothing unsaved: follow the stored value (another device, or an undo).
      _controller.value = TextEditingValue(
        text: stored,
        selection: TextSelection.collapsed(offset: stored.length),
      );
      _lastSaved = stored;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_flush());
  }

  void _changed(String _) {
    _timer?.cancel();
    if (!_dirty) {
      setState(() => _status = _Status.idle);
      return;
    }
    setState(() => _status = _Status.pending);
    _timer = Timer(draftSaveDelay, () => unawaited(_flush()));
  }

  /// Writes the text now if it differs from what was last written.
  Future<void> _flush() {
    _timer?.cancel();
    return _chain = _chain.then((_) => _write());
  }

  Future<void> _write() async {
    final text = _controller.text;
    if (text == _lastSaved) return;
    if (mounted) setState(() => _status = _Status.saving);
    try {
      await _save(text);
      _lastSaved = text;
      if (mounted) {
        setState(() => _status = _dirty ? _Status.pending : _Status.saved);
        if (_dirty) _timer = Timer(draftSaveDelay, () => unawaited(_flush()));
      }
    } catch (error, stack) {
      _onError?.call(error, stack);
      if (mounted) setState(() => _status = _Status.failed);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    // The last write, so leaving the screen never drops typing. The text is
    // read before the controller goes.
    final text = _controller.text;
    if (text != _lastSaved) {
      final previous = _chain;
      unawaited(() async {
        await previous;
        try {
          await _save(text);
        } catch (error, stack) {
          _onError?.call(error, stack);
        }
      }());
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final (text, colour) = switch (_status) {
      _Status.idle => ('', c.textSecondary),
      _Status.pending => (l10n.reviewDraftPending, c.textSecondary),
      _Status.saving => (l10n.reviewDraftSaving, c.textSecondary),
      _Status.saved => (l10n.reviewDraftSaved, c.textSecondary),
      _Status.failed => (l10n.reviewDraftFailed, c.textSecondary),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfTextArea(
          controller: _controller,
          hintText: widget.hint,
          semanticLabel: widget.label,
          autofocus: widget.autofocus,
          reserveErrorSpace: false,
          onChanged: _changed,
        ),
        const SizedBox(height: TfSpacing.s2),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s3,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                text,
                key: const ValueKey('draft-status'),
                style: theme.textTheme.bodySmall?.copyWith(color: colour),
              ),
            ),
            if (_status == _Status.failed)
              TfButton.tertiary(
                label: l10n.reviewDraftRetry,
                onPressed: () => unawaited(_flush()),
              ),
          ],
        ),
      ],
    );
  }
}
