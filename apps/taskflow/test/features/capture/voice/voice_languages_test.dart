/// Speech models for the app's other languages (P16-K7): the catalogue is
/// pinned (a commit and a SHA-256 per file, checked by downloading on
/// 2026-11-16), the model follows the app language unless one is chosen by
/// hand, Urdu says plainly that no model exists, and each model has its own
/// download state under the same consent flow.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/locale_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/voice_providers.dart';
import 'package:taskflow/src/features/capture/voice/voice_settings_controller.dart';
import 'package:taskflow/src/features/capture/voice/voice_settings_screen.dart';
import 'package:taskflow/src/l10n/locale_support.dart';
import 'package:taskflow/src/platform/voice/fake_voice_model_store.dart';
import 'package:taskflow/src/platform/voice/voice_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';

void main() {
  group('the catalogue', () {
    test('English, Chinese, Arabic and Spanish; Urdu has none', () {
      expect([for (final m in voiceModelCatalogue) m.language],
          ['en', 'zh', 'ar', 'es']);
      expect(voiceLanguagesWithoutModel, {'ur'});
      expect(voiceModelForLanguage('ur'), isNull);
      expect(voiceModelForLanguage('zh-Hans'), chineseStreamingModel);
      expect(voiceModelForLanguage('zh_CN'), chineseStreamingModel);
      expect(voiceModelForLanguage('es-MX'), spanishStreamingModel);
      expect(voiceModelForLanguage('ar'), arabicStreamingModel);
      expect(voiceModelForLanguage('fr'), isNull);
      expect(voiceModelById('zipformer-zh-14m-int8'), chineseStreamingModel);
      expect(voiceModelById('nope'), isNull);
    });

    test('every file is pinned: a commit, a SHA-256 and a size', () {
      final ids = <String>{};
      final commit = RegExp(r'/resolve/[0-9a-f]{40}$');
      final sha = RegExp(r'^[0-9a-f]{64}$');
      for (final m in voiceModelCatalogue) {
        expect(ids.add(m.id), isTrue, reason: 'unique id ${m.id}');
        expect(
            m.sources.map((u) => u.host), ['huggingface.co', 'hf-mirror.com'],
            reason: m.id);
        for (final u in m.sources) {
          expect(u.scheme, 'https');
          expect(commit.hasMatch(u.path), isTrue, reason: '$u');
        }
        expect(m.host, 'huggingface.co');
        expect(m.mirrorHost, 'hf-mirror.com');
        final names = {for (final f in m.files) f.name};
        expect(names, containsAll([m.encoder, m.decoder, m.joiner, m.tokens]),
            reason: m.id);
        for (final f in m.files) {
          expect(sha.hasMatch(f.sha256), isTrue, reason: f.name);
          expect(f.bytes, greaterThan(0), reason: f.name);
        }
      }
    });

    test('the sizes the consent dialog names', () {
      expect(englishStreamingModel.totalBytes, 43649301);
      expect(chineseStreamingModel.totalBytes, 25354625);
      expect(spanishStreamingModel.totalBytes, 155838792);
      expect(arabicStreamingModel.totalBytes, 338873347);
    });
  });

  group('which model', () {
    ProviderContainer container(Locale app, {String? stored}) {
      final prefs = MemoryPreferenceStore();
      if (stored != null) prefs.values[voiceModelChoiceKey] = stored;
      final c = ProviderContainer(overrides: [
        preferenceStoreProvider.overrideWith((ref) async => prefs),
        activeLocaleProvider.overrideWithValue(app),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    test('follows the app language', () async {
      for (final (locale, model) in [
        (const Locale('en'), englishStreamingModel),
        (
          const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
          chineseStreamingModel
        ),
        (const Locale('ar'), arabicStreamingModel),
        (const Locale('es'), spanishStreamingModel),
      ]) {
        final c = container(locale);
        await c.read(voiceModelChoiceProvider.future);
        expect(c.read(voiceModelSpecProvider), model, reason: '$locale');
      }
    });

    test('Urdu has no model, so English is used', () async {
      final c = container(const Locale('ur'));
      await c.read(voiceModelChoiceProvider.future);
      expect(c.read(voiceAppLanguageModelProvider), isNull);
      expect(c.read(voiceModelSpecProvider), englishStreamingModel);
    });

    test('a choice by hand wins, and is stored; null follows the app again',
        () async {
      final c = container(const Locale('ur'), stored: chineseStreamingModel.id);
      await c.read(voiceModelChoiceProvider.future);
      expect(c.read(voiceModelSpecProvider), chineseStreamingModel);
      await c
          .read(voiceModelChoiceProvider.notifier)
          .choose(spanishStreamingModel.id);
      expect(c.read(voiceModelSpecProvider), spanishStreamingModel);
      final prefs = await c.read(preferenceStoreProvider.future);
      expect(await prefs.get(voiceModelChoiceKey), spanishStreamingModel.id);
      await c.read(voiceModelChoiceProvider.notifier).choose(null);
      expect(await prefs.get(voiceModelChoiceKey), isNull);
      expect(c.read(voiceModelSpecProvider), englishStreamingModel);
    });

    test('a stored id this build does not know reads as the app language',
        () async {
      final c = container(const Locale('es'), stored: 'from-a-later-build');
      expect(await c.read(voiceModelChoiceProvider.future), isNull);
      expect(c.read(voiceModelSpecProvider), spanishStreamingModel);
    });
  });

  group('the settings page', () {
    Future<({AppHarness app, FakeVoiceModelStore store})> pump(
      WidgetTester tester, {
      Locale app = const Locale('en'),
      Set<String>? installedIds,
      Size size = const Size(400, 1800),
      double textScale = 1,
      List<Override> overrides = const [],
    }) async {
      final store = FakeVoiceModelStore(
        installed: installedIds != null,
        installedIds: installedIds,
      );
      final harness = await pumpApp(
        tester,
        home: const VoiceSettingsScreen(),
        platform: TfPlatformKind.android,
        size: size,
        textScale: textScale,
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
          voiceSupportedProvider.overrideWithValue(true),
          voiceModelStoreProvider.overrideWithValue(store),
          activeLocaleProvider.overrideWithValue(app),
          ...overrides,
        ],
      );
      await harness.settle();
      return (app: harness, store: store);
    }

    Future<void> choose(
        WidgetTester tester, AppHarness app, String label) async {
      final select = find.byKey(const ValueKey('vmodel-language'));
      await tester.ensureVisible(select);
      await tester.pumpAndSettle();
      await tester.tap(select);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      await app.settle();
    }

    testWidgets('Urdu is named as having no model, in plain words',
        (tester) async {
      final p = await pump(tester, app: const Locale('ur'));
      expect(
          find.byKey(const ValueKey('vmodel-language-none')), findsOneWidget);
      await p.app.dispose();
    });

    testWidgets('in English the Urdu line is there too, and the auto option',
        (tester) async {
      final p = await pump(tester);
      expect(
        find.textContaining('There is no speech model for اردو'),
        findsOneWidget,
      );
      expect(find.text('Same as the app: English'), findsOneWidget);
      expect(find.text('This model understands English.'), findsOneWidget);
      await p.app.dispose();
    });

    testWidgets(
        'choosing Chinese shows its own size, state and consent; Download '
        'fetches that model', (tester) async {
      final p = await pump(tester, installedIds: {englishStreamingModel.id});
      expect(find.textContaining('Downloaded and checked'), findsOneWidget);
      final zh = nativeNameOf(const Locale('zh'));
      await choose(tester, p.app, zh);
      expect(
        p.app.container.read(voiceModelSpecProvider),
        chineseStreamingModel,
      );
      // The English model is installed, the Chinese one is not.
      expect(find.text('Not downloaded.'), findsOneWidget);
      expect(find.text('This model understands $zh.'), findsOneWidget);
      expect(find.text('Download the model (24.2 MB)'), findsOneWidget);
      final download = find.byKey(const ValueKey('vmodel-download'));
      await tester.ensureVisible(download);
      await tester.pumpAndSettle();
      await tester.tap(download);
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
            'download the $zh speech model, 24.2 MB, from huggingface.co'),
        findsOneWidget,
      );
      await tester.tap(find.text('Download'));
      await tester.pumpAndSettle();
      expect(p.store.downloadedIds, [chineseStreamingModel.id]);
      // While it downloads, the language cannot change.
      final select =
          tester.widget<TfSelect<String>>(find.byType(TfSelect<String>));
      expect(select.onChanged, isNull);
      expect(select.disabledReason, isNotNull);
      await tester.runAsync(p.store.finish);
      await p.app.settle();
      expect(p.app.container.read(voiceSettingsProvider).phase,
          VoiceModelPhase.installed);
      await p.app.dispose();
    });

    testWidgets('Arabic says it is a multilingual model', (tester) async {
      final p = await pump(tester, app: const Locale('ar'));
      expect(
          p.app.container.read(voiceModelSpecProvider), arabicStreamingModel);
      expect(find.byKey(const ValueKey('vmodel-understands')), findsOneWidget);
      await p.app.dispose();
    });

    testWidgets('360 px at 2x text: no overflow', (tester) async {
      final p = await pump(tester,
          size: const Size(360, 2400), textScale: 2, app: const Locale('ur'));
      expect(tester.takeException(), isNull);
      await p.app.dispose();
    });
  });
}
