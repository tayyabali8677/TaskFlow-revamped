/// Focus sound (S-49): an ambient sound picker, optional binaural tones, a
/// volume for each, a sleep timer, and a saved default.
///
/// Everything is chosen first and played with one button; nothing starts by
/// itself. Where this build cannot play sound the screen says so plainly and
/// still lets the person choose (the choice is remembered), and a sound that
/// fails to start becomes a notice. The focus timer is never involved.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../shell/page_column.dart';
import 'focus_sound_controller.dart';
import 'focus_sound_labels.dart';

class FocusSoundScreen extends ConsumerWidget {
  const FocusSoundScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final s = ref.watch(focusSoundProvider);
    final c = ref.read(focusSoundProvider.notifier);
    final gutter =
        MediaQuery.sizeOf(context).width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    const gap = SizedBox(height: TfSpacing.s5);
    return PageColumn(
      child: SingleChildScrollView(
        key: const ValueKey('fsound-scroll'),
        padding: EdgeInsets.all(gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.fsoundTitle,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.fsoundSubtitle,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: TfColorSet.of(context).textSecondary,
                  ),
            ),
            gap,
            if (!s.available) ...[
              _Notice(
                key: const ValueKey('fsound-unavailable'),
                title: l10n.fsoundUnavailableTitle,
                body: l10n.fsoundUnavailableBody,
              ),
              gap,
            ],
            if (s.problem != null) ...[
              _Notice(
                key: const ValueKey('fsound-problem'),
                title: l10n.fsoundProblemTitle,
                body: l10n.fsoundProblemBody,
                action: TfButton.tertiary(
                  key: const ValueKey('fsound-problem-dismiss'),
                  label: l10n.fsoundDismiss,
                  onPressed: c.dismissProblem,
                ),
                error: true,
              ),
              gap,
            ],
            _NowPlaying(state: s, controller: c),
            gap,
            _Ambient(state: s, controller: c),
            gap,
            _Binaural(state: s, controller: c),
            gap,
            _TimerAndDefault(state: s, controller: c),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child, this.panelKey});

  final String title;
  final Widget child;
  final Key? panelKey;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return DecoratedBox(
      key: panelKey,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(height: TfSpacing.s4),
            child,
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    super.key,
    required this.title,
    required this.body,
    this.action,
    this.error = false,
  });

  final String title;
  final String body;
  final Widget? action;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      liveRegion: error,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: error ? c.dangerSoft : c.infoSoft,
          borderRadius: BorderRadius.circular(TfRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.labelLarge),
              const SizedBox(height: TfSpacing.s2),
              Text(body, style: text.bodyMedium),
              if (action != null) ...[
                const SizedBox(height: TfSpacing.s3),
                IntrinsicWidth(child: action),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.state, required this.controller});

  final FocusSoundState state;
  final FocusSoundController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final s = state;
    final canPlay = s.available && s.hasSelection;
    final reason = !s.available
        ? l10n.fsoundPlayUnavailable
        : !s.hasSelection
            ? l10n.fsoundPlayNothing
            : null;
    return _Panel(
      title: l10n.fsoundNowPlaying,
      panelKey: const ValueKey('fsound-now'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            selectionSummary(l10n, s.ambient, s.binaural),
            key: const ValueKey('fsound-summary'),
            style: text.headlineSmall,
          ),
          if (s.playing && s.remainingSeconds != null)
            Text(
              l10n.fsoundTimerLeft(clock(s.remainingSeconds!)),
              key: const ValueKey('fsound-remaining'),
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
          if (s.endedByTimer)
            Text(
              l10n.fsoundTimerEnded,
              key: const ValueKey('fsound-timer-ended'),
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
          const SizedBox(height: TfSpacing.s4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IntrinsicWidth(
              child: s.playing
                  ? TfButton.primary(
                      key: const ValueKey('fsound-toggle'),
                      label: l10n.fsoundStop,
                      onPressed: controller.stop,
                    )
                  : TfButton.primary(
                      key: const ValueKey('fsound-toggle'),
                      label: l10n.fsoundPlay,
                      disabledReason: reason,
                      onPressed: canPlay ? controller.play : null,
                    ),
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          _VolumeSlider(
            sliderKey: const ValueKey('fsound-volume-ambient'),
            label: l10n.fsoundVolumeAmbient,
            value: s.ambientVolume,
            onChanged: (v) => controller.setAmbientVolume(v),
            onCommit: (v) => controller.setAmbientVolume(v, commit: true),
          ),
          if (s.binaural != null)
            _VolumeSlider(
              sliderKey: const ValueKey('fsound-volume-binaural'),
              label: l10n.fsoundVolumeBinaural,
              value: s.binauralVolume,
              onChanged: (v) => controller.setBinauralVolume(v),
              onCommit: (v) => controller.setBinauralVolume(v, commit: true),
            ),
        ],
      ),
    );
  }
}

class _VolumeSlider extends StatelessWidget {
  const _VolumeSlider({
    required this.sliderKey,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.onCommit,
  });

  final Key sliderKey;
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onCommit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: TfSpacing.s3,
          children: [
            Text(label, style: text.labelLarge),
            Text(
              l10n.fsoundVolumeValue(value),
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: c.primary,
            thumbColor: c.primary,
            inactiveTrackColor: c.surfaceSubtle,
          ),
          child: Slider(
            key: sliderKey,
            value: value.toDouble(),
            min: 0,
            max: 100,
            divisions: 20,
            semanticFormatterCallback: (v) =>
                '$label, ${l10n.fsoundVolumeValue(v.round())}',
            onChanged: (v) => onChanged(v.round()),
            onChangeEnd: (v) => onCommit(v.round()),
          ),
        ),
      ],
    );
  }
}

class _Ambient extends StatelessWidget {
  const _Ambient({required this.state, required this.controller});

  final FocusSoundState state;
  final FocusSoundController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Panel(
      title: l10n.fsoundAmbientTitle,
      panelKey: const ValueKey('fsound-ambient'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.fsoundAmbientHint,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: TfColorSet.of(context).textSecondary,
                ),
          ),
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              for (final sound in AmbientSound.values)
                IntrinsicWidth(
                  child: TfChip.selectable(
                    key: ValueKey('fsound-ambient-${sound.name}'),
                    label: ambientName(l10n, sound),
                    selected: state.ambient == sound,
                    onSelectedChanged: (on) =>
                        controller.selectAmbient(on ? sound : null),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Binaural extends StatelessWidget {
  const _Binaural({required this.state, required this.controller});

  final FocusSoundState state;
  final FocusSoundController controller;

  static const _off = 'off';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    return _Panel(
      title: l10n.fsoundBinauralTitle,
      panelKey: const ValueKey('fsound-binaural'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.fsoundBinauralIntro,
            style: text.bodyMedium?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.fsoundHeadphones,
            key: const ValueKey('fsound-headphones'),
            style: text.bodyMedium,
          ),
          const SizedBox(height: TfSpacing.s4),
          TfRadioGroup<String>(
            semanticLabel: l10n.fsoundBinauralTitle,
            groupValue: state.binaural?.name ?? _off,
            spacing: TfSpacing.s2,
            onChanged: (v) => controller.selectBinaural(
              v == _off ? null : BinauralPreset.fromName(v),
            ),
            children: [
              TfRadio<String>(
                key: const ValueKey('fsound-binaural-off'),
                value: _off,
                label: l10n.fsoundBinauralOff,
              ),
              for (final p in BinauralPreset.values)
                TfRadio<String>(
                  key: ValueKey('fsound-binaural-${p.name}'),
                  value: p.name,
                  label: l10n.fsoundPresetLabel(
                    presetName(l10n, p),
                    presetNote(l10n, p),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerAndDefault extends StatelessWidget {
  const _TimerAndDefault({required this.state, required this.controller});

  final FocusSoundState state;
  final FocusSoundController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Panel(
      title: l10n.fsoundTimerTitle,
      panelKey: const ValueKey('fsound-timer'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.fsoundTimerLabel,
            reserveErrorSpace: false,
            child: TfSelect<int>(
              options: [
                for (final m in soundTimerOptions)
                  TfSelectOption(
                    value: m,
                    label: m == 0
                        ? l10n.fsoundTimerOff
                        : l10n.fsoundTimerMinutes(m),
                  ),
              ],
              value: state.timerMinutes,
              emptyMessage: l10n.fsoundTimerOff,
              semanticLabel: l10n.fsoundTimerLabel,
              reserveErrorSpace: false,
              onChanged: controller.setTimer,
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              IntrinsicWidth(
                child: TfButton.secondary(
                  key: const ValueKey('fsound-save-default'),
                  label: l10n.fsoundSaveDefault,
                  onPressed: controller.saveDefault,
                ),
              ),
              IntrinsicWidth(
                child: TfButton.secondary(
                  key: const ValueKey('fsound-use-default'),
                  label: l10n.fsoundUseDefault,
                  disabledReason:
                      state.hasDefault ? null : l10n.fsoundNoDefault,
                  onPressed: state.hasDefault ? controller.applyDefault : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
