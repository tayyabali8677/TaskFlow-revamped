/// The voice input panel of quick capture (P7-T34, ST-12): the nine states in
/// one place, under the text field.
///
/// Every state says what is true: where this build has no recognition engine
/// the panel says so and offers typing, a refused permission says which kind
/// of refusal it is and what fixes it, and the transcript is shown in an
/// editable field before anything is used. "Use this text" hands the text to
/// the caller and nothing else happens: no task is saved from here.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/providers.dart' show clockProvider;
import '../../../l10n/l10n.dart';
import 'voice_controller.dart';

class VoiceCapturePanel extends ConsumerStatefulWidget {
  const VoiceCapturePanel({
    super.key,
    required this.onUse,
    required this.onClose,
    this.language,
    this.onOpenVoiceSettings,
  });

  /// Receives the confirmed text.
  final ValueChanged<String> onUse;

  /// "Type instead", and Discard: the panel is no longer wanted.
  final VoidCallback onClose;

  /// BCP 47 code of the app's language, for engines that take one.
  final String? language;

  /// Opens Settings > Voice input, where voice is switched on and its model
  /// downloaded. Null hides the button.
  final VoidCallback? onOpenVoiceSettings;

  @override
  ConsumerState<VoiceCapturePanel> createState() => _VoiceCapturePanelState();
}

class _VoiceCapturePanelState extends ConsumerState<VoiceCapturePanel> {
  bool _settingsFailed = false;

  @override
  void initState() {
    super.initState();
    // Starting needs the provider, which is not allowed inside initState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(voiceCaptureProvider.notifier).begin(
              language: widget.language,
            );
      }
    });
  }

  VoiceCaptureController get _c => ref.read(voiceCaptureProvider.notifier);

  Future<void> _openSettings() async {
    final ok = await _c.openSettings();
    if (mounted) setState(() => _settingsFailed = !ok);
  }

  Future<void> _again() async {
    await _c.cancel();
    if (mounted) await _c.begin(language: widget.language);
  }

  void _use() {
    final text = _c.confirm();
    if (text != null) widget.onUse(text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = ref.watch(voiceCaptureProvider);
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final secondary = text.bodyMedium?.copyWith(color: c.textSecondary);

    Widget title(String t) => Semantics(
          header: true,
          liveRegion: true,
          child: Text(t, style: text.titleMedium),
        );

    Widget button(
      String key,
      String label,
      VoidCallback? onPressed, {
      bool primary = false,
      String? disabledReason,
    }) =>
        IntrinsicWidth(
          child: primary
              ? TfButton.primary(
                  key: ValueKey(key),
                  label: label,
                  onPressed: onPressed,
                  disabledReason: disabledReason,
                )
              : TfButton.secondary(
                  key: ValueKey(key),
                  label: label,
                  onPressed: onPressed,
                ),
        );

    Widget actions(List<Widget> children) => Padding(
          padding: const EdgeInsets.only(top: TfSpacing.s3),
          child: Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: children,
          ),
        );

    final body = switch (s.state) {
      VoiceCaptureState.idle => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title(l10n.voiceTitle),
            const SizedBox(height: TfSpacing.s2),
            Text(l10n.voiceIdleBody, style: secondary),
            actions([
              button('voice-start', l10n.voiceStart, () => _again(),
                  primary: true),
              button('voice-close', l10n.voiceTypeInstead, widget.onClose),
            ]),
          ],
        ),
      VoiceCaptureState.permissionRequest => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title(l10n.voiceAskingTitle),
            const SizedBox(height: TfSpacing.s2),
            Text(l10n.voiceAskingBody, style: secondary),
            actions([
              button('voice-cancel', l10n.voiceCancel, () {
                _c.cancel();
                widget.onClose();
              }),
            ]),
          ],
        ),
      VoiceCaptureState.listening || VoiceCaptureState.understanding => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title(l10n.voiceListening),
            const SizedBox(height: TfSpacing.s3),
            Semantics(
              label: l10n.voiceLevelLabel,
              value: '${(s.level * 100).round()}%',
              child: ExcludeSemantics(
                child: LinearProgressIndicator(
                  key: const ValueKey('voice-level'),
                  value: s.level,
                  minHeight: 8,
                  backgroundColor: c.surfaceSubtle,
                  color: c.primary,
                ),
              ),
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.voiceElapsed(_mmss(s.elapsed)),
              key: const ValueKey('voice-elapsed'),
              style: secondary,
            ),
            if (s.partial.isNotEmpty) ...[
              const SizedBox(height: TfSpacing.s3),
              Text(l10n.voiceHeardSoFar, style: text.labelLarge),
              Text(
                s.partial,
                key: const ValueKey('voice-partial'),
                style: text.bodyLarge,
              ),
            ],
            actions([
              button('voice-stop', l10n.voiceStop, _c.stop, primary: true),
              button('voice-cancel', l10n.voiceCancel, () {
                _c.cancel();
                widget.onClose();
              }),
            ]),
          ],
        ),
      VoiceCaptureState.transcribing => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title(l10n.voiceTranscribing),
            const SizedBox(height: TfSpacing.s3),
            Semantics(
              label: l10n.voiceProgressLabel,
              value:
                  s.progress == null ? null : '${(s.progress! * 100).round()}%',
              child: ExcludeSemantics(
                child: LinearProgressIndicator(
                  key: const ValueKey('voice-progress'),
                  value: s.progress,
                  minHeight: 8,
                  backgroundColor: c.surfaceSubtle,
                  color: c.primary,
                ),
              ),
            ),
            actions([
              button('voice-cancel', l10n.voiceCancel, () {
                _c.cancel();
                widget.onClose();
              }),
            ]),
          ],
        ),
      VoiceCaptureState.review => _Review(
          key: const ValueKey('voice-review'),
          initial: s.transcript,
          onChanged: _c.edit,
          onUse: _use,
          onDiscard: () {
            _c.cancel();
            widget.onClose();
          },
          onAgain: _again,
          liveText: s.transcript,
          title: title(l10n.voiceReviewTitle),
          button: button,
          actions: actions,
        ),
      VoiceCaptureState.noSpeech => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title(l10n.voiceNoSpeechTitle),
            const SizedBox(height: TfSpacing.s2),
            Text(l10n.voiceNoSpeechBody, style: secondary),
            actions([
              button('voice-retry', l10n.voiceTryAgain, _again, primary: true),
              button('voice-close', l10n.voiceTypeInstead, widget.onClose),
            ]),
          ],
        ),
      VoiceCaptureState.permissionDenied => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title(l10n.voiceDeniedTitle),
            const SizedBox(height: TfSpacing.s2),
            Text(
              s.blocked ? l10n.voiceDeniedBlockedBody : l10n.voiceDeniedBody,
              style: secondary,
            ),
            if (_settingsFailed)
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s2),
                child: Text(
                  l10n.voiceOpenSettingsFailed,
                  key: const ValueKey('voice-settings-failed'),
                  style: text.bodyMedium,
                ),
              ),
            actions([
              if (s.blocked)
                button('voice-settings', l10n.voiceOpenSettings, _openSettings,
                    primary: true)
              else
                button('voice-ask', l10n.voiceAskAgain, _again, primary: true),
              button('voice-close', l10n.voiceTypeInstead, widget.onClose),
            ]),
          ],
        ),
      VoiceCaptureState.unavailable => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title(l10n.voiceUnavailableTitle),
            const SizedBox(height: TfSpacing.s2),
            Text(
              switch (s.reason ?? VoiceUnavailableReason.notInThisBuild) {
                VoiceUnavailableReason.notInThisBuild =>
                  l10n.voiceUnavailableNotInBuild,
                VoiceUnavailableReason.noRecognizer =>
                  l10n.voiceUnavailableNoRecognizer,
                VoiceUnavailableReason.noMicrophone =>
                  l10n.voiceUnavailableNoMic,
                VoiceUnavailableReason.engineFailed =>
                  l10n.voiceUnavailableFailed,
                VoiceUnavailableReason.switchedOff => l10n.vmodelPanelOff,
                VoiceUnavailableReason.noModel => l10n.vmodelPanelNoModel,
              },
              key: const ValueKey('voice-unavailable-body'),
              style: secondary,
            ),
            actions([
              if (widget.onOpenVoiceSettings != null &&
                  (s.reason == VoiceUnavailableReason.switchedOff ||
                      s.reason == VoiceUnavailableReason.noModel))
                button(
                  'voice-open-voice-settings',
                  l10n.vmodelPanelOpenSettings,
                  widget.onOpenVoiceSettings,
                  primary: true,
                ),
              button('voice-close', l10n.voiceTypeInstead, widget.onClose,
                  primary: widget.onOpenVoiceSettings == null ||
                      (s.reason != VoiceUnavailableReason.switchedOff &&
                          s.reason != VoiceUnavailableReason.noModel)),
            ]),
          ],
        ),
    };

    return DecoratedBox(
      key: ValueKey('voice-panel-${s.state.name}'),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: body,
      ),
    );
  }
}

String _mmss(Duration d) {
  final seconds = d.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

typedef _ButtonBuilder = Widget Function(
  String key,
  String label,
  VoidCallback? onPressed, {
  bool primary,
  String? disabledReason,
});

/// The review state: the transcript in an editable field, how many details
/// the parser found in it, and the three ways out.
class _Review extends ConsumerStatefulWidget {
  const _Review({
    super.key,
    required this.initial,
    required this.liveText,
    required this.onChanged,
    required this.onUse,
    required this.onDiscard,
    required this.onAgain,
    required this.title,
    required this.button,
    required this.actions,
  });

  final String initial;
  final String liveText;
  final ValueChanged<String> onChanged;
  final VoidCallback onUse;
  final VoidCallback onDiscard;
  final VoidCallback onAgain;
  final Widget title;
  final _ButtonBuilder button;
  final Widget Function(List<Widget>) actions;

  @override
  ConsumerState<_Review> createState() => _ReviewState();
}

class _ReviewState extends ConsumerState<_Review> {
  late final TextEditingController _text =
      TextEditingController(text: widget.initial);
  final FocusNode _focus = FocusNode(debugLabel: 'voice transcript');

  @override
  void initState() {
    super.initState();
    // The text to check is the next thing to read and edit: focus it, even
    // though the capture field above already holds focus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final secondary = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: TfColorSet.of(context).textSecondary,
        );
    final parser = TaskParser(clock: ref.read(clockProvider));
    final details = parser.parse(widget.liveText).tokens.length;
    final blank = widget.liveText.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.title,
        const SizedBox(height: TfSpacing.s2),
        Text(l10n.voiceReviewHint, style: secondary),
        const SizedBox(height: TfSpacing.s3),
        TfFormField(
          label: l10n.voiceReviewLabel,
          reserveErrorSpace: false,
          child: TfTextField(
            key: const ValueKey('voice-transcript'),
            controller: _text,
            focusNode: _focus,
            semanticLabel: l10n.voiceReviewLabel,
            reserveErrorSpace: false,
            contentDirection: true,
            onChanged: widget.onChanged,
            onSubmitted: (_) {
              if (!blank) widget.onUse();
            },
          ),
        ),
        if (details > 0) ...[
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.voiceParsed(details),
            key: const ValueKey('voice-parsed'),
            style: secondary,
          ),
        ],
        widget.actions([
          widget.button(
            'voice-use',
            l10n.voiceUse,
            blank ? null : widget.onUse,
            primary: true,
            disabledReason: blank ? l10n.voiceUseBlank : null,
          ),
          widget.button('voice-again', l10n.voiceAgain, widget.onAgain),
          widget.button('voice-discard', l10n.voiceDiscard, widget.onDiscard),
        ]),
      ],
    );
  }
}
