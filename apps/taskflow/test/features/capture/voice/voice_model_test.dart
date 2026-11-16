/// Voice input with a downloaded model (ST-12, P15-T10, D-13): the model
/// catalogue, the real file store against a local server (checksums, the
/// mirror, cancel, delete), the on switch and model check in front of the
/// engine, the settings controller and screen (off by default, consent with
/// the size, progress, delete), the capture panel's new states, and the
/// ways to reach the screen. No test downloads anything from the internet
/// or touches a microphone.
library;

import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/voice_providers.dart';
import 'package:taskflow/src/features/capture/voice/voice_panel.dart';
import 'package:taskflow/src/features/capture/voice/voice_settings_controller.dart';
import 'package:taskflow/src/features/capture/voice/voice_settings_screen.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/platform/voice/fake_voice_engine.dart';
import 'package:taskflow/src/platform/voice/fake_voice_model_store.dart';
import 'package:taskflow/src/platform/voice/gated_voice_engine.dart';
import 'package:taskflow/src/platform/voice/voice_engine.dart';
import 'package:taskflow/src/platform/voice/voice_model.dart';
import 'package:taskflow/src/platform/voice/voice_model_store.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/settings_hub.dart';
import '../../../support/pump_app.dart';

/// A two-file model served by a local server.
({VoiceModelSpec spec, Map<String, List<int>> bodies}) _tinyModel(
  List<Uri> sources, {
  bool badHash = false,
}) {
  final a = List<int>.generate(3000, (i) => i % 251);
  final b = 'tokens\n'.codeUnits;
  String hash(List<int> bytes) => sha256.convert(bytes).toString();
  final spec = VoiceModelSpec(
    id: 'tiny',
    language: 'en',
    encoder: 'a.onnx',
    decoder: 'a.onnx',
    joiner: 'a.onnx',
    tokens: 'b.txt',
    files: [
      VoiceModelFile('a.onnx', badHash ? '0' * 64 : hash(a), a.length),
      VoiceModelFile('b.txt', hash(b), b.length),
    ],
    sources: sources,
  );
  return (spec: spec, bodies: {'a.onnx': a, 'b.txt': b});
}

Future<HttpServer> _serve(
  Map<String, List<int>> bodies, {
  int status = 200,
  Duration delay = Duration.zero,
}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((req) async {
    final name = req.uri.pathSegments.last;
    final body = bodies[name];
    if (status != 200 || body == null) {
      req.response.statusCode = status == 200 ? 404 : status;
      await req.response.close();
      return;
    }
    // Two halves, so progress has a middle.
    final half = body.length ~/ 2;
    req.response.add(body.sublist(0, half));
    await req.response.flush();
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    req.response.add(body.sublist(half));
    await req.response.close();
  });
  return server;
}

Uri _base(HttpServer s) => Uri.parse('http://127.0.0.1:${s.port}/m');

final class _RealHttp extends HttpOverrides {}

void main() {
  group('the catalogue', () {
    test('one English model, int8 files pinned to a commit, about 44 MB', () {
      final m = englishStreamingModel;
      expect(m.language, 'en');
      expect(m.files, hasLength(4));
      expect(m.totalBytes, 43649301);
      for (final f in m.files) {
        expect(f.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      }
      for (final s in m.sources) {
        expect(s.scheme, 'https');
        expect(s.path, contains('d42f2d9f7ca24806fb667456a18a9f1b60f70d16'));
      }
      expect(m.sources.last.host, 'hf-mirror.com');
      expect(
        m.urlOf(m.sources.first, m.files.first).toString(),
        endsWith('/resolve/d42f2d9f7ca24806fb667456a18a9f1b60f70d16/'
            'encoder-epoch-99-avg-1.int8.onnx'),
      );
    });
  });

  group('the file store', () {
    late Directory root;
    HttpOverrides? before;
    setUp(() {
      root = Directory.systemTemp.createTempSync('tf-voice-');
      // The widget-test binding answers every request with 400; these tests
      // talk to a local server, so they use real clients.
      before = HttpOverrides.current;
      HttpOverrides.global = _RealHttp();
    });
    tearDown(() {
      HttpOverrides.global = before;
      if (root.existsSync()) root.deleteSync(recursive: true);
    });

    IoVoiceModelStore store() => IoVoiceModelStore(
          () async => root,
          timeout: const Duration(seconds: 5),
        );

    test('downloads, checks and installs; progress ends at the total',
        () async {
      final model = _tinyModel([]);
      final server = await _serve(model.bodies);
      addTearDown(() => server.close(force: true));
      final m = _tinyModel([_base(server)]);
      final s = store();
      expect(await s.installedPath(m.spec), isNull);
      final progress = await s.download(m.spec).toList();
      expect(progress.last.received, m.spec.totalBytes);
      expect(progress.last.total, m.spec.totalBytes);
      final path = await s.installedPath(m.spec);
      expect(path, isNotNull);
      expect(File('$path/a.onnx').lengthSync(), 3000);
      expect(File('$path/a.onnx.part').existsSync(), isFalse);
      await s.delete(m.spec);
      expect(await s.installedPath(m.spec), isNull);
      expect(Directory('${root.path}/tiny').existsSync(), isFalse);
    });

    test('a file that does not match its checksum is thrown away', () async {
      final model = _tinyModel([]);
      final server = await _serve(model.bodies);
      addTearDown(() => server.close(force: true));
      final m = _tinyModel([_base(server)], badHash: true);
      final s = store();
      await expectLater(
        s.download(m.spec).drain<void>(),
        throwsA(isA<VoiceDownloadFailed>().having(
            (e) => e.problem, 'problem', VoiceDownloadProblem.checksum)),
      );
      expect(await s.installedPath(m.spec), isNull);
      expect(Directory('${root.path}/tiny').existsSync(), isFalse);
    });

    test('the mirror is tried when the first host fails', () async {
      final model = _tinyModel([]);
      final broken = await _serve(model.bodies, status: 503);
      final good = await _serve(model.bodies);
      addTearDown(() => broken.close(force: true));
      addTearDown(() => good.close(force: true));
      final m = _tinyModel([_base(broken), _base(good)]);
      final s = store();
      await s.download(m.spec).drain<void>();
      expect(await s.installedPath(m.spec), isNotNull);
    });

    test('no host answers: offline, nothing kept', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final port = server.port;
      await server.close(force: true);
      final m = _tinyModel([Uri.parse('http://127.0.0.1:$port/m')]);
      final s = store();
      await expectLater(
        s.download(m.spec).drain<void>(),
        throwsA(isA<VoiceDownloadFailed>()
            .having((e) => e.problem, 'problem', VoiceDownloadProblem.offline)),
      );
      expect(await s.installedPath(m.spec), isNull);
    });

    test('cancel stops the download and keeps nothing', () async {
      final model = _tinyModel([]);
      final server = await _serve(
        model.bodies,
        delay: const Duration(seconds: 2),
      );
      addTearDown(() => server.close(force: true));
      final m = _tinyModel([_base(server)]);
      final s = store();
      final done = Completer<Object?>();
      s.download(m.spec).listen(
            (p) {
              if (p.received > 0) unawaited(s.cancel());
            },
            onError: (Object e) => done.complete(e),
            onDone: () {
              if (!done.isCompleted) done.complete(null);
            },
          );
      final error = await done.future;
      expect(
        error,
        isA<VoiceDownloadFailed>().having(
            (e) => e.problem, 'problem', VoiceDownloadProblem.cancelled),
      );
      expect(await s.installedPath(m.spec), isNull);
      expect(Directory('${root.path}/tiny').existsSync(), isFalse);
    });

    test('the default store keeps nothing and fetches nothing', () async {
      const s = NoVoiceModelStore();
      expect(await s.installedPath(englishStreamingModel), isNull);
      await expectLater(
          s.download(englishStreamingModel).drain<void>(), throwsA(anything));
    });
  });

  group('the on switch and the model check', () {
    test('off: switchedOff, the microphone is never asked', () async {
      final inner = FakeVoiceEngine();
      final g = GatedVoiceEngine(
        enabled: () async => false,
        modelPath: () async => '/m',
        open: (_) => inner,
      );
      final caps = await g.capabilities();
      expect(caps.available, isFalse);
      expect(caps.reason, VoiceUnavailableReason.switchedOff);
      expect(await g.permission(), VoicePermission.notAsked);
      expect(await g.requestPermission(), VoicePermission.denied);
      expect(inner.calls, isEmpty);
    });

    test('on without a model: noModel', () async {
      final inner = FakeVoiceEngine();
      final g = GatedVoiceEngine(
        enabled: () async => true,
        modelPath: () async => null,
        open: (_) => inner,
      );
      expect((await g.capabilities()).reason, VoiceUnavailableReason.noModel);
      expect(inner.calls, isEmpty);
    });

    test('on with a model: the real engine answers and listens', () async {
      final opened = <String>[];
      final inner = FakeVoiceEngine();
      final g = GatedVoiceEngine(
        enabled: () async => true,
        modelPath: () async => '/models/x',
        open: (p) {
          opened.add(p);
          return inner;
        },
      );
      expect((await g.capabilities()).available, isTrue);
      expect(await g.requestPermission(), VoicePermission.granted);
      final events = <VoiceEvent>[];
      final sub = g.listen(language: 'en').listen(events.add);
      inner.emit(const VoiceFinalEvent('buy milk'));
      await Future<void>.delayed(Duration.zero);
      expect(events.single, isA<VoiceFinalEvent>());
      await sub.cancel();
      expect(opened, ['/models/x']);
    });
  });

  group('settings controller', () {
    ({
      ProviderContainer c,
      FakeVoiceModelStore store,
      MemoryPreferenceStore prefs
    }) make({bool installed = false}) {
      final store = FakeVoiceModelStore(installed: installed);
      final prefs = MemoryPreferenceStore();
      final c = ProviderContainer(overrides: [
        preferenceStoreProvider.overrideWith((ref) async => prefs),
        voiceModelStoreProvider.overrideWithValue(store),
      ]);
      addTearDown(c.dispose);
      return (c: c, store: store, prefs: prefs);
    }

    Future<void> loaded(ProviderContainer c) async {
      c.read(voiceSettingsProvider);
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    test('off by default; turning on downloads nothing', () async {
      final m = make();
      await loaded(m.c);
      final s = m.c.read(voiceSettingsProvider);
      expect(s.enabled, isFalse);
      expect(s.phase, VoiceModelPhase.missing);
      await m.c.read(voiceSettingsProvider.notifier).setEnabled(true);
      expect(m.prefs.values[voiceEnabledKey], 'true');
      expect(m.store.calls, isEmpty);
    });

    test('download: progress, installed, consent stored; then delete',
        () async {
      final m = make();
      await loaded(m.c);
      final ctl = m.c.read(voiceSettingsProvider.notifier);
      final running = ctl.download();
      await Future<void>.delayed(Duration.zero);
      expect(
          m.c.read(voiceSettingsProvider).phase, VoiceModelPhase.downloading);
      m.store.progress(1000, 4000);
      await Future<void>.delayed(Duration.zero);
      expect(m.c.read(voiceSettingsProvider).fraction, 0.25);
      await m.store.finish();
      await running;
      for (var i = 0; i < 3; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(m.c.read(voiceSettingsProvider).phase, VoiceModelPhase.installed);
      expect(m.prefs.values[voiceConsentKey], isNotNull);
      await ctl.deleteModel();
      expect(m.c.read(voiceSettingsProvider).phase, VoiceModelPhase.missing);
      expect(m.store.calls, ['download', 'delete']);
    });

    test('cancel and a checksum failure are said, nothing is installed',
        () async {
      final m = make();
      await loaded(m.c);
      final ctl = m.c.read(voiceSettingsProvider.notifier);
      final first = ctl.download();
      await Future<void>.delayed(Duration.zero);
      await ctl.cancel();
      await first;
      expect(m.c.read(voiceSettingsProvider).problem,
          VoiceDownloadProblem.cancelled);
      expect(m.c.read(voiceSettingsProvider).phase, VoiceModelPhase.failed);
      final second = ctl.download();
      await Future<void>.delayed(Duration.zero);
      await m.store.fail(VoiceDownloadProblem.checksum);
      await second;
      expect(m.c.read(voiceSettingsProvider).problem,
          VoiceDownloadProblem.checksum);
      expect(m.store.installed, isFalse);
    });
  });

  group('settings screen', () {
    Future<({AppHarness app, FakeVoiceModelStore store})> pump(
      WidgetTester tester, {
      bool supported = true,
      bool installed = false,
      TfPlatformKind platform = TfPlatformKind.android,
      Size size = const Size(400, 1400),
      double textScale = 1,
      Brightness brightness = Brightness.light,
      Locale? locale,
    }) async {
      final store = FakeVoiceModelStore(installed: installed);
      final app = await pumpApp(
        tester,
        home: const VoiceSettingsScreen(),
        platform: platform,
        size: size,
        textScale: textScale,
        brightness: brightness,
        locale: locale,
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
          voiceSupportedProvider.overrideWithValue(supported),
          voiceModelStoreProvider.overrideWithValue(store),
        ],
      );
      await app.settle();
      return (app: app, store: store);
    }

    testWidgets('where there is no engine: says Android only, no switch',
        (tester) async {
      final p = await pump(tester,
          supported: false, platform: TfPlatformKind.desktop);
      expect(find.text('Not available on this device'), findsOneWidget);
      expect(find.byKey(const ValueKey('vmodel-enabled')), findsNothing);
      expect(find.byKey(const ValueKey('vmodel-download')), findsNothing);
      await p.app.dispose();
    });

    testWidgets(
        'off by default; Download asks first with the size, then shows '
        'progress, Cancel, and Delete once installed', (tester) async {
      final p = await pump(tester);
      final toggle = tester.widget<TfToggle>(
        find.byKey(const ValueKey('vmodel-enabled')),
      );
      expect(toggle.value, isFalse);
      expect(find.text('Not downloaded.'), findsOneWidget);
      expect(find.text('Download the model (41.6 MB)'), findsOneWidget);
      // The model's language is said (P16-K7: one model per language).
      expect(find.text('This model understands English.'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('vmodel-download')));
      await tester.pumpAndSettle();
      expect(find.text('Download the speech model?'), findsOneWidget);
      // The consent names the language, the size and the host (P16-K7).
      expect(
        find.textContaining(
            'download the English speech model, 41.6 MB, from huggingface.co '
            '(or from hf-mirror.com'),
        findsOneWidget,
      );
      expect(find.textContaining('never saved'), findsWidgets);
      // Not now: nothing is fetched.
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(p.store.calls, isEmpty);

      await tester.tap(find.byKey(const ValueKey('vmodel-download')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Download'));
      await tester.pumpAndSettle();
      expect(p.store.calls, ['download']);
      p.store.progress(21824650, 43649301);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('vmodel-progress')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('vmodel-status'))).data,
        'Downloading: 20.8 MB of 41.6 MB',
      );
      expect(find.byKey(const ValueKey('vmodel-cancel')), findsOneWidget);
      await tester.runAsync(p.store.finish);
      await p.app.settle();
      expect(find.textContaining('Downloaded and checked'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('vmodel-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Delete the speech model?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await p.app.settle();
      expect(find.text('Not downloaded.'), findsOneWidget);
      expect(p.store.calls, ['download', 'delete']);
      await p.app.dispose();
    });

    testWidgets('turning on without the model says what is missing',
        (tester) async {
      final p = await pump(tester);
      await tester.tap(find.byKey(const ValueKey('vmodel-enabled')));
      await p.app.settle();
      expect(find.byKey(const ValueKey('vmodel-needs-model')), findsOneWidget);
      expect(p.store.calls, isEmpty);
      await p.app.dispose();
    });

    for (final dark in [false, true]) {
      testWidgets('360 px at 2x text, ${dark ? 'dark' : 'light'}',
          (tester) async {
        final p = await pump(
          tester,
          size: const Size(360, 740),
          textScale: 2,
          brightness: dark ? Brightness.dark : Brightness.light,
        );
        final list = find.byKey(const ValueKey('voice-settings'));
        for (var i = 0; i < 12; i++) {
          await tester.drag(list, const Offset(0, -300));
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
        await p.app.dispose();
      });
    }

    testWidgets('right to left in Arabic, on a computer too', (tester) async {
      final p = await pump(
        tester,
        locale: const Locale('ar'),
        platform: TfPlatformKind.desktop,
        size: const Size(1000, 1400),
      );
      expect(find.text('الإدخال الصوتي'), findsWidgets);
      expect(
        Directionality.of(
            tester.element(find.byKey(const ValueKey('vmodel-status')))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      await p.app.dispose();
    });
  });

  group('the capture panel', () {
    Future<AppHarness> panel(
      WidgetTester tester, {
      required bool enabled,
      required bool model,
      VoidCallback? onOpen,
    }) =>
        pumpApp(
          tester,
          home: Scaffold(
            body: VoiceCapturePanel(
              onUse: (_) {},
              onClose: () {},
              onOpenVoiceSettings: onOpen,
            ),
          ),
          platform: TfPlatformKind.android,
          overrides: [
            voiceEngineProvider.overrideWithValue(GatedVoiceEngine(
              enabled: () async => enabled,
              modelPath: () async => model ? '/m' : null,
              open: (_) => FakeVoiceEngine(),
            )),
          ],
        );

    testWidgets('off: says so and opens voice settings', (tester) async {
      var opened = 0;
      final app = await panel(tester,
          enabled: false, model: true, onOpen: () => opened++);
      await app.settle();
      expect(find.textContaining('Voice input is off'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('voice-open-voice-settings')));
      expect(opened, 1);
      await app.dispose();
    });

    testWidgets('no model: says so', (tester) async {
      final app =
          await panel(tester, enabled: true, model: false, onOpen: () {});
      await app.settle();
      expect(find.textContaining('not downloaded yet'), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-open-voice-settings')),
          findsOneWidget);
      await app.dispose();
    });

    testWidgets('ready: listens', (tester) async {
      final app = await panel(tester, enabled: true, model: true);
      await app.settle();
      expect(find.text('Listening'), findsOneWidget);
      await app.dispose();
    });
  });

  group('reachable', () {
    test('the palette command and the route', () {
      final ids = [
        for (final b in defaultPaletteCommandBuilders)
          for (final cmd in b(AppLocalizationsEn())) cmd.id,
      ];
      expect(ids, contains(PaletteCommandIds.goVoiceSettings));
      final router = buildAppRouter();
      addTearDown(router.dispose);
      expect(
        router.configuration
            .findMatch(Uri.parse('/settings/$voiceSettingsPath'))
            .isError,
        isFalse,
      );
    });

    testWidgets('from the Settings hub where voice is supported',
        (tester) async {
      final router = buildAppRouter(initialLocation: '/settings');
      addTearDown(router.dispose);
      final app = await pumpApp(
        tester,
        router: router,
        platform: TfPlatformKind.android,
        size: const Size(400, 900),
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
          voiceSupportedProvider.overrideWithValue(true),
          voiceModelStoreProvider.overrideWithValue(FakeVoiceModelStore()),
        ],
      );
      await app.settle();
      // Voice input is one of the rows under More settings (P16-K5).
      await openMoreSettings(tester);
      final row = find.text('Speak tasks into quick capture, recognised on '
          'this device');
      await revealInSettingsHub(tester, row);
      await tester.tap(row);
      await app.settle();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/settings/voice');
      expect(find.byType(VoiceSettingsScreen), findsOneWidget);
      await app.dispose();
    });
  });
}
