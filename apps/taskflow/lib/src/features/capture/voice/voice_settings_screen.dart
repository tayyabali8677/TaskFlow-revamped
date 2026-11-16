/// Settings > Voice input (ST-12, P15-T10): the on switch, what the speech
/// model is, where it comes from and how big it is, the download with its
/// consent, progress and cancel, and Delete.
///
/// Honest: on a platform without an engine (Windows in this build) the page
/// says voice input is Android only and shows no switch.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/voice_providers.dart';
import '../../../di/locale_providers.dart' show activeLocaleProvider;
import '../../../l10n/l10n.dart';
import '../../../l10n/locale_support.dart' show nativeNameOf;
import '../../../platform/voice/voice_model.dart';
import '../../../platform/voice/voice_model_store.dart';
import '../../settings/data_backup/formatting.dart';
import '../../settings/settings_page.dart';
import 'voice_settings_controller.dart';

class VoiceSettingsScreen extends ConsumerWidget {
  const VoiceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final supported = ref.watch(voiceSupportedProvider);
    return SettingsPage(
      listKey: const ValueKey('voice-settings'),
      title: l10n.vmodelTitle,
      backLabel: l10n.vmodelBack,
      children: supported
          ? const [_Switch(), _Language(), _Model(), _Privacy()]
          : [
              SettingsBlock(
                title: l10n.vmodelUnsupportedTitle,
                body: l10n.vmodelUnsupportedBody,
                child: const SizedBox.shrink(),
              ),
            ],
    );
  }
}

class _Switch extends ConsumerWidget {
  const _Switch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final s = ref.watch(voiceSettingsProvider);
    return SettingsBlock(
      title: l10n.vmodelSwitchTitle,
      body: l10n.vmodelSwitchBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfToggle(
            key: const ValueKey('vmodel-enabled'),
            value: s.enabled,
            label: l10n.vmodelSwitchLabel,
            onChanged: s.loaded
                ? ref.read(voiceSettingsProvider.notifier).setEnabled
                : null,
          ),
          if (s.saveFailed)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s2),
              child: Text(l10n.vmodelSaveFailed,
                  key: const ValueKey('vmodel-save-failed')),
            ),
          if (s.enabled && s.phase == VoiceModelPhase.missing)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s2),
              child: Text(
                l10n.vmodelNeedsModel,
                key: const ValueKey('vmodel-needs-model'),
              ),
            ),
        ],
      ),
    );
  }
}

/// The name of a model's language, in that language.
String voiceLanguageName(VoiceModelSpec spec) =>
    nativeNameOf(Locale(spec.language));

/// The language voice input listens for (P16-K7): the app's language by
/// default, or one chosen by hand; a language without a model says so.
class _Language extends ConsumerWidget {
  const _Language();

  static const String _auto = '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final s = ref.watch(voiceSettingsProvider);
    final chosen = ref.watch(voiceModelChoiceProvider).value;
    final app = ref.watch(activeLocaleProvider);
    final appName = nativeNameOf(app);
    final appModel = ref.watch(voiceAppLanguageModelProvider);
    final busy = s.phase == VoiceModelPhase.downloading;
    final missing = {
      for (final code in voiceLanguagesWithoutModel) nativeNameOf(Locale(code)),
    };
    return SettingsBlock(
      title: l10n.vmodelLanguageTitle,
      body: l10n.vmodelLanguageBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfSelect<String>(
            key: const ValueKey('vmodel-language'),
            options: [
              TfSelectOption(
                value: _auto,
                label: appModel == null
                    ? l10n.vmodelLanguageAutoFallback(appName)
                    : l10n.vmodelLanguageAuto(appName),
              ),
              for (final m in voiceModelCatalogue)
                TfSelectOption(value: m.id, label: voiceLanguageName(m)),
            ],
            value: chosen ?? _auto,
            semanticLabel: l10n.vmodelLanguageTitle,
            sheetTitle: l10n.vmodelLanguageTitle,
            emptyMessage: l10n.vmodelLanguageTitle,
            reserveErrorSpace: false,
            disabledReason: busy ? l10n.vmodelLanguageLocked : null,
            onChanged: busy
                ? null
                : (v) => ref
                    .read(voiceSettingsProvider.notifier)
                    .chooseModel(v == _auto ? null : v),
          ),
          for (final name in missing)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s2),
              child: Text(
                l10n.vmodelLanguageNone(name),
                key: const ValueKey('vmodel-language-none'),
                style: text.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}

class _Model extends ConsumerWidget {
  const _Model();

  Future<void> _download(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final spec = ref.read(voiceModelSpecProvider);
    final size = formatBytes(l10n, spec.totalBytes);
    final ok = await showTfConfirmDialog(
      context,
      title: l10n.vmodelConsentTitle,
      message: l10n.vmodelConsentFor(
        voiceLanguageName(spec),
        size,
        spec.host,
        spec.mirrorHost ?? spec.host,
      ),
      confirmLabel: l10n.vmodelConsentConfirm,
      cancelLabel: l10n.vmodelConsentCancel,
    );
    if (!ok) return;
    unawaited(ref.read(voiceSettingsProvider.notifier).download());
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await showTfConfirmDialog(
      context,
      title: l10n.vmodelDeleteTitle,
      message: l10n.vmodelDeleteBody,
      confirmLabel: l10n.vmodelDeleteConfirm,
      cancelLabel: l10n.vmodelConsentCancel,
    );
    if (ok) await ref.read(voiceSettingsProvider.notifier).deleteModel();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final secondary = text.bodyMedium?.copyWith(color: c.textSecondary);
    final s = ref.watch(voiceSettingsProvider);
    final spec = ref.watch(voiceModelSpecProvider);
    final size = formatBytes(l10n, spec.totalBytes);
    final controller = ref.read(voiceSettingsProvider.notifier);

    final status = switch (s.phase) {
      VoiceModelPhase.unknown => l10n.vmodelStatusChecking,
      VoiceModelPhase.missing => l10n.vmodelStatusMissing,
      VoiceModelPhase.downloading => l10n.vmodelStatusDownloading(
          formatBytes(l10n, s.received),
          formatBytes(l10n, s.total),
        ),
      VoiceModelPhase.installed => l10n.vmodelStatusInstalled(size),
      VoiceModelPhase.failed => switch (s.problem) {
          VoiceDownloadProblem.offline => l10n.vmodelFailedOffline,
          VoiceDownloadProblem.checksum => l10n.vmodelFailedChecksum,
          VoiceDownloadProblem.cancelled => l10n.vmodelFailedCancelled,
          VoiceDownloadProblem.storage || null => l10n.vmodelFailedStorage,
        },
    };

    return SettingsBlock(
      title: l10n.vmodelModelTitle,
      body: l10n.vmodelModelBody(size),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              status,
              key: const ValueKey('vmodel-status'),
              style: text.bodyLarge,
            ),
          ),
          if (s.phase == VoiceModelPhase.downloading) ...[
            const SizedBox(height: TfSpacing.s2),
            Semantics(
              label: l10n.vmodelProgressLabel,
              value:
                  s.fraction == null ? null : '${(s.fraction! * 100).round()}%',
              child: ExcludeSemantics(
                child: LinearProgressIndicator(
                  key: const ValueKey('vmodel-progress'),
                  value: s.fraction,
                  minHeight: 8,
                  backgroundColor: c.surfaceSubtle,
                  color: c.primary,
                ),
              ),
            ),
          ],
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s2,
            children: [
              if (s.phase == VoiceModelPhase.missing ||
                  s.phase == VoiceModelPhase.failed)
                IntrinsicWidth(
                  child: TfButton.primary(
                    key: const ValueKey('vmodel-download'),
                    label: l10n.vmodelDownload(size),
                    onPressed: () => _download(context, ref),
                  ),
                ),
              if (s.phase == VoiceModelPhase.downloading)
                IntrinsicWidth(
                  child: TfButton.secondary(
                    key: const ValueKey('vmodel-cancel'),
                    label: l10n.vmodelCancel,
                    onPressed: controller.cancel,
                  ),
                ),
              if (s.phase == VoiceModelPhase.installed)
                IntrinsicWidth(
                  child: TfButton.destructive(
                    key: const ValueKey('vmodel-delete'),
                    label: l10n.vmodelDelete,
                    onPressed: () => _delete(context, ref),
                  ),
                ),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            spec.language == 'ar'
                ? l10n.vmodelUnderstandsMulti
                : l10n.vmodelUnderstandsOne(voiceLanguageName(spec)),
            key: const ValueKey('vmodel-understands'),
            style: secondary,
          ),
        ],
      ),
    );
  }
}

class _Privacy extends StatelessWidget {
  const _Privacy();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SettingsBlock(
      title: l10n.vmodelPrivacyTitle,
      body: l10n.vmodelPrivacyBody,
      child: const SizedBox.shrink(),
    );
  }
}
