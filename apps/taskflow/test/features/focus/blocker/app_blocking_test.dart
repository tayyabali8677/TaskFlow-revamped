/// App blocking on Android (S-50, P15-T11, D-14): the platform channel's
/// answers and arguments, the notice's words in the person's language, the
/// honest limits panel and the app picker, hidden where nothing can be
/// blocked, at 360 px and 2x text, dark and right to left. The native side
/// is mocked: nothing here blocks anything.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/blocker_providers.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/locale_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/focus/blocker/blocker_controller.dart';
import 'package:taskflow/src/features/focus/blocker/blocker_screen.dart';
import 'package:taskflow/src/platform/blocker/android_blocker_platform.dart';
import 'package:taskflow/src/platform/blocker/blocker_platform.dart';
import 'package:taskflow/src/platform/blocker/fake_blocker_platform.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../support/pump_app.dart';

const _channel = MethodChannel('taskflow/blocker');

const _ready = BlockerCapabilities(
  appBlocking: true,
  strictMode: true,
  reason: BlockerReason.ready,
);

const _apps = [
  LaunchableApp('com.instagram.android', 'Instagram'),
  LaunchableApp('com.google.android.youtube', 'YouTube'),
  LaunchableApp('org.wikipedia', 'Wikipedia'),
];

class _Session extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final _sessionProvider = NotifierProvider<_Session, bool>(_Session.new);

class _Lang extends LanguageController {
  _Lang(this.locale);
  final Locale locale;

  @override
  LanguageSettings build() => LanguageSettings(locale: locale);
}

void main() {
  group('the Android channel', () {
    final calls = <MethodCall>[];
    Object? Function(MethodCall call) answer = (_) => null;

    setUp(() {
      calls.clear();
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        return answer(call);
      });
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, null);
    });

    test('both permissions granted: ready to block apps, never websites',
        () async {
      answer = (_) => {'usageAccess': true, 'overlay': true};
      final caps = await const AndroidBlockerPlatform().capabilities();
      expect(caps.appBlocking, isTrue);
      expect(caps.websiteBlocking, isFalse);
      expect(caps.reason, BlockerReason.ready);
      expect(caps.needsPermission, isEmpty);
    });

    test('a missing permission is named', () async {
      answer = (_) => {'usageAccess': false, 'overlay': true};
      final caps = await const AndroidBlockerPlatform().capabilities();
      expect(caps.reason, BlockerReason.needsPermission);
      expect(caps.needsPermission, [BlockerPermission.usageAccess]);
      answer = (_) => {'usageAccess': true, 'overlay': false};
      expect(
          (await const AndroidBlockerPlatform().capabilities()).needsPermission,
          [BlockerPermission.drawOverApps]);
    });

    test('a channel that cannot answer means nothing can be blocked', () async {
      answer = (_) => throw PlatformException(code: 'x');
      expect(await const AndroidBlockerPlatform().capabilities(),
          BlockerCapabilities.unavailable);
      expect(await const AndroidBlockerPlatform().launchableApps(), isEmpty);
      expect(
        await const AndroidBlockerPlatform()
            .openPermissionSettings(BlockerPermission.usageAccess),
        isFalse,
      );
    });

    test('start sends block and allow apps (never sites) and the words',
        () async {
      answer = (_) => true;
      var list = const Blocklist();
      list = list
          .add('com.instagram.android', kind: BlockTarget.app, id: 'a')
          .list!;
      list = list
          .add('org.wikipedia',
              kind: BlockTarget.app, id: 'b', mode: BlockMode.allow)
          .list!;
      list = list.add('youtube.com', kind: BlockTarget.site, id: 'c').list!;
      list = list
          .add('com.off.app', kind: BlockTarget.app, id: 'd')
          .list!
          .toggle('d', false);
      final ok = await const AndroidBlockerPlatform().startEnforcing(
        list,
        words: const BlockScreenWords(title: 'T', body: 'B', back: 'K'),
      );
      expect(ok, isTrue);
      final args = calls.single.arguments as Map;
      expect(calls.single.method, 'start');
      expect(args['block'], ['com.instagram.android']);
      expect(args['allow'], ['org.wikipedia']);
      expect(args['title'], 'T');
      expect(args['body'], 'B');
      expect(args['back'], 'K');
    });

    test('overrides: a time, once, and none', () async {
      final at = DateTime.utc(2026, 11, 16, 9);
      await const AndroidBlockerPlatform().setOverride(
          BlockerOverride(choice: OverrideChoice.fiveMinutes, grantedAt: at));
      await const AndroidBlockerPlatform().setOverride(
          BlockerOverride(choice: OverrideChoice.unlockOnce, grantedAt: at));
      await const AndroidBlockerPlatform().setOverride(null);
      expect((calls[0].arguments as Map)['until'],
          at.add(const Duration(minutes: 5)).millisecondsSinceEpoch);
      expect((calls[1].arguments as Map)['once'], isTrue);
      expect(calls[2].arguments, isEmpty);
    });

    test('apps are read and sorted by name; settings pages by permission',
        () async {
      answer = (call) => call.method == 'apps'
          ? [
              {'package': 'b.pkg', 'label': 'beta'},
              {'package': 'a.pkg', 'label': 'Alpha'},
              {'nope': 1},
            ]
          : true;
      final apps = await const AndroidBlockerPlatform().launchableApps();
      expect([for (final a in apps) a.label], ['Alpha', 'beta']);
      expect(
        await const AndroidBlockerPlatform()
            .openPermissionSettings(BlockerPermission.drawOverApps),
        isTrue,
      );
      expect((calls.last.arguments as Map)['permission'], 'drawOverApps');
    });
  });

  group('the notice speaks the person\'s language', () {
    Future<BlockScreenWords?> wordsFor(Locale locale) async {
      final fake = FakeBlockerPlatform(caps: _ready);
      final prefs = MemoryPreferenceStore()
        ..values['blocker.enabled'] = 'true'
        ..values['blocker.list'] = const Blocklist()
            .add('com.x', kind: BlockTarget.app, id: 'a')
            .list!
            .encode();
      final c = ProviderContainer(overrides: [
        preferenceStoreProvider.overrideWith((ref) async => prefs),
        blockerPlatformProvider.overrideWithValue(fake),
        blockerSessionActiveProvider
            .overrideWith((ref) => ref.watch(_sessionProvider)),
        languageProvider.overrideWith(() => _Lang(locale)),
      ]);
      addTearDown(c.dispose);
      // Listened, like the screen does, so the controller is not paused.
      c.listen(blockerControllerProvider, (_, __) {});
      for (var i = 0; i < 10; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      c.read(_sessionProvider.notifier).set(true);
      for (var i = 0; i < 10; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(c.read(blockerControllerProvider).enforcing, isTrue);
      return fake.words;
    }

    test('English and Arabic', () async {
      expect((await wordsFor(const Locale('en')))!.back, 'Back to TaskFlow');
      expect(
          (await wordsFor(const Locale('ar')))!.title, 'محظور أثناء التركيز');
    });
  });

  group('the screen', () {
    Future<(AppHarness, FakeBlockerPlatform)> open(
      WidgetTester tester, {
      BlockerCapabilities caps = _ready,
      TfPlatformKind kind = TfPlatformKind.android,
      Size size = const Size(420, 1800),
      double textScale = 1,
      Brightness brightness = Brightness.light,
      Locale? locale,
    }) async {
      final fake = FakeBlockerPlatform(caps: caps)..apps = _apps;
      final app = await pumpApp(
        tester,
        home: const BlockerScreen(),
        platform: kind,
        size: size,
        textScale: textScale,
        brightness: brightness,
        locale: locale,
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
          blockerPlatformProvider.overrideWithValue(fake),
          blockerSessionActiveProvider
              .overrideWith((ref) => ref.watch(_sessionProvider)),
        ],
      );
      await app.settle();
      return (app, fake);
    }

    Future<void> tap(WidgetTester tester, Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    testWidgets(
        'where nothing can be blocked: no limits panel and no app picker',
        (tester) async {
      final (app, _) = await open(
        tester,
        caps: BlockerCapabilities.unavailable,
        kind: TfPlatformKind.desktop,
        size: const Size(1000, 1600),
      );
      expect(find.byKey(const ValueKey('appblock-limits')), findsNothing);
      expect(find.byKey(const ValueKey('appblock-choose')), findsNothing);
      expect(find.text('Nothing. This build cannot block apps or websites.'),
          findsOneWidget);
      await app.dispose();
    });

    testWidgets(
        'on Android: honest limits, off by default, choose apps from the '
        'launcher list', (tester) async {
      final (app, fake) = await open(tester);
      expect(find.byKey(const ValueKey('appblock-limits')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('appblock-limit-sites')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('appblock-limit-process')), findsOneWidget);
      expect(app.container.read(blockerControllerProvider).enabled, isFalse);

      await tap(tester, find.byKey(const ValueKey('appblock-choose')));
      expect(find.text('Choose apps to block'), findsOneWidget);
      expect(fake.calls, contains('apps'));
      expect(find.text('Instagram (com.instagram.android)'), findsOneWidget);

      await tester.enterText(find.byType(EditableText).last, 'tube');
      await tester.pumpAndSettle();
      expect(find.text('Instagram (com.instagram.android)'), findsNothing);
      await tap(
          tester,
          find.byKey(
              const ValueKey('appblock-app-com.google.android.youtube')));
      await app.settle();
      final list = app.container.read(blockerControllerProvider).list;
      expect(list.items.single.pattern, 'com.google.android.youtube');
      expect(list.items.single.kind, BlockTarget.app);

      // Off again removes it.
      await tap(
          tester,
          find.byKey(
              const ValueKey('appblock-app-com.google.android.youtube')));
      await app.settle();
      expect(
          app.container.read(blockerControllerProvider).list.isEmpty, isTrue);

      await tester.enterText(find.byType(EditableText).last, 'zzz');
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('appblock-picker-none')), findsOneWidget);
      await tap(tester, find.byKey(const ValueKey('appblock-picker-done')));
      expect(find.text('Choose apps to block'), findsNothing);
      await app.dispose();
    });

    testWidgets('a device whose apps cannot be listed says so', (tester) async {
      final (app, fake) = await open(tester);
      fake.apps = const [];
      await tap(tester, find.byKey(const ValueKey('appblock-choose')));
      expect(
          find.byKey(const ValueKey('appblock-picker-failed')), findsOneWidget);
      await app.dispose();
    });

    for (final dark in [false, true]) {
      testWidgets('360 px at 2x text, ${dark ? 'dark' : 'light'}',
          (tester) async {
        final (app, _) = await open(
          tester,
          size: const Size(360, 740),
          textScale: 2,
          brightness: dark ? Brightness.dark : Brightness.light,
        );
        final scroll = find.byKey(const ValueKey('blocker-scroll'));
        for (var i = 0; i < 16; i++) {
          await tester.drag(scroll, const Offset(0, -300));
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
        await tap(tester, find.byKey(const ValueKey('appblock-choose')));
        expect(tester.takeException(), isNull);
        await app.dispose();
      });
    }

    testWidgets('right to left in Urdu', (tester) async {
      final (app, _) = await open(tester, locale: const Locale('ur'));
      final limits = find.byKey(const ValueKey('appblock-limits'));
      expect(limits, findsOneWidget);
      expect(Directionality.of(tester.element(limits)), TextDirection.rtl);
      await tap(tester, find.byKey(const ValueKey('appblock-choose')));
      expect(tester.takeException(), isNull);
      await app.dispose();
    });
  });
}
