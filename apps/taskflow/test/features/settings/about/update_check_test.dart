/// The update check (S-96, P15-T09): the release file and version
/// comparison, the controller (no call unless asked; offline, server error,
/// bad data, same and newer version; the weekly check off by default and at
/// most once in seven days) and the About block on both platforms, at
/// 360 px and 2x text, dark and right to left. Every test uses a fake
/// client: nothing here touches the network.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/health_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/update_providers.dart';
import 'package:taskflow/src/di/url_opener.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/settings/about/about_screen.dart';
import 'package:taskflow/src/features/settings/about/updates/update_controller.dart';
import 'package:taskflow/src/features/settings/about/updates/update_manifest.dart';
import 'package:taskflow/src/features/settings/about/updates/update_section.dart';
import 'package:taskflow/src/platform/updates/fake_update_feed_client.dart';
import 'package:taskflow/src/platform/updates/update_feed_client.dart';
import 'package:tf_data/tf_data.dart';

import '../../../support/pump_app.dart';

const _sha = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

String _release({
  String version = '0.2.0',
  int build = 120,
  Object? notes = const {'en': 'Faster lists.', 'es': 'Listas más rápidas.'},
  bool android = true,
  bool windows = true,
}) =>
    jsonEncode({
      'version': version,
      'build': build,
      'published': '2026-11-20',
      'notes': notes,
      'page': 'https://github.com/o/r/releases/tag/v$version',
      if (android)
        'android': {
          'url': 'https://github.com/o/r/releases/download/v$version/a.apk',
          'sha256': _sha,
          'size': 31457280,
        },
      if (windows)
        'windows': {
          'url': 'https://github.com/o/r/releases/download/v$version/w.msix',
          'sha256': _sha.toUpperCase(),
        },
    });

final _installed = AppVersion.tryParse('0.1.0', 100)!;

class _Opener implements UrlOpener {
  final List<Uri> opened = [];
  bool ok = true;

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return ok;
  }
}

/// About is a lazy list: scroll until [target] is built, then into view.
Future<void> _reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('about-screen')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pump();
}

void main() {
  group('versions and the release file', () {
    test('versions compare as numbers, then by build', () {
      AppVersion v(String s, [int b = 0]) => AppVersion.tryParse(s, b)!;
      expect(v('0.10.0').isNewerThan(v('0.9.9')), isTrue);
      expect(v('1.0').compareTo(v('1.0.0')), 0);
      expect(v('0.1.0', 101).isNewerThan(v('0.1.0', 100)), isTrue);
      expect(v('0.1.0', 100).isNewerThan(v('0.1.0', 100)), isFalse);
      expect(v('1.2.3-beta+7').version, '1.2.3');
      expect(AppVersion.tryParse('one', 1), isNull);
      expect(AppVersion.tryParse('', 1), isNull);
    });

    test('a valid file is read; checksums are lower-cased', () {
      final m = UpdateManifest.parse(_release());
      expect(m.version.version, '0.2.0');
      expect(m.version.build, 120);
      expect(m.assets['android']!.size, 31457280);
      expect(m.assets['windows']!.sha256, _sha);
      expect(m.notesFor('es'), 'Listas más rápidas.');
      expect(m.notesFor('ur'), 'Faster lists.');
      expect(m.page.toString(), contains('releases/tag'));
    });

    test('anything that is not a release file is refused', () {
      for (final bad in [
        'not json',
        '[]',
        '{}',
        jsonEncode({'version': 2}),
        jsonEncode({'version': 'x.y'}),
        jsonEncode({
          'version': '1.0.0',
          'android': {'url': 'http://insecure/a.apk', 'sha256': _sha},
        }),
        jsonEncode({
          'version': '1.0.0',
          'android': {'url': 'https://h/a.apk', 'sha256': 'abc'},
        }),
        jsonEncode({
          'version': '1.0.0',
          'android': {'url': 'https://h/a.apk', 'sha256': _sha, 'size': -1},
        }),
        jsonEncode({'version': '1.0.0', 'notes': 5}),
      ]) {
        expect(() => UpdateManifest.parse(bad), throwsFormatException,
            reason: bad);
        expect(
          decideUpdate(body: bad, installed: _installed, platform: 'android'),
          isA<UpdateBadData>(),
          reason: bad,
        );
      }
    });

    test('same, older and newer releases', () {
      expect(
        decideUpdate(
          body: _release(version: '0.1.0', build: 100),
          installed: _installed,
          platform: 'android',
        ),
        isA<UpdateUpToDate>(),
      );
      expect(
        decideUpdate(
          body: _release(version: '0.0.9', build: 200),
          installed: _installed,
          platform: 'android',
        ),
        isA<UpdateUpToDate>(),
      );
      final newer = decideUpdate(
        body: _release(windows: false),
        installed: _installed,
        platform: 'windows',
      );
      expect(newer, isA<UpdateAvailable>());
      expect((newer as UpdateAvailable).asset, isNull);
    });
  });

  group('controller', () {
    ({
      ProviderContainer c,
      FakeUpdateFeedClient client,
      MemoryPreferenceStore prefs
    }) make({
      FakeUpdateFeedClient? client,
      DateTime? now,
      AppVersion? installed,
      bool noVersion = false,
      TfPlatformKind platform = TfPlatformKind.android,
    }) {
      final fake = client ?? FakeUpdateFeedClient(body: _release());
      final prefs = MemoryPreferenceStore();
      final c = ProviderContainer(overrides: [
        preferenceStoreProvider.overrideWith((ref) async => prefs),
        updateFeedClientProvider.overrideWithValue(fake),
        installedVersionProvider.overrideWith(
            (ref) async => noVersion ? null : installed ?? _installed),
        clockProvider
            .overrideWithValue(() => now ?? DateTime.utc(2026, 11, 16, 9)),
        platformKindProvider.overrideWithValue(platform),
      ]);
      addTearDown(c.dispose);
      return (c: c, client: fake, prefs: prefs);
    }

    test('no call is made until the person asks', () async {
      final m = make();
      m.c.read(updateCheckProvider);
      await Future<void>.delayed(Duration.zero);
      expect(await m.c.read(updateCheckProvider.notifier).autoCheckIfDue(),
          isNull);
      expect(m.client.requests, isEmpty);
      expect(m.c.read(updateCheckProvider).autoCheck, isFalse);
    });

    test('a newer release: found, the time is stored, one request', () async {
      final m = make();
      final r = await m.c.read(updateCheckProvider.notifier).check();
      expect(r, isA<UpdateAvailable>());
      expect((r as UpdateAvailable).asset!.url.path, endsWith('a.apk'));
      expect(m.client.requests.single.toString(),
          endsWith('/releases/latest/download/version.json'));
      expect(m.prefs.values[updatesLastCheckedKey], isNotNull);
      expect(m.c.read(updateCheckProvider).lastChecked, isNotNull);
    });

    test('the Windows file is chosen on a computer', () async {
      final m = make(platform: TfPlatformKind.desktop);
      final r = await m.c.read(updateCheckProvider.notifier).check();
      expect((r as UpdateAvailable).asset!.url.path, endsWith('w.msix'));
    });

    test('offline, a server error and bad data are different results',
        () async {
      final off = make(client: FakeUpdateFeedClient(offline: true));
      expect(await off.c.read(updateCheckProvider.notifier).check(),
          isA<UpdateOffline>());
      expect(off.prefs.values[updatesLastCheckedKey], isNull);

      final err = make(client: FakeUpdateFeedClient(status: 404));
      final e = await err.c.read(updateCheckProvider.notifier).check();
      expect((e as UpdateServerError).status, 404);

      final bad = make(client: FakeUpdateFeedClient(body: '<html>'));
      expect(await bad.c.read(updateCheckProvider.notifier).check(),
          isA<UpdateBadData>());

      final none = make(noVersion: true);
      expect(await none.c.read(updateCheckProvider.notifier).check(),
          isA<UpdateNoInstalledVersion>());
      expect(none.client.requests, isEmpty);
    });

    test('the same version is up to date', () async {
      final m = make(
        client:
            FakeUpdateFeedClient(body: _release(version: '0.1.0', build: 100)),
      );
      expect(await m.c.read(updateCheckProvider.notifier).check(),
          isA<UpdateUpToDate>());
    });

    test('the weekly check: only when on, at most once in seven days',
        () async {
      final m = make();
      final ctl = m.c.read(updateCheckProvider.notifier);
      await ctl.setAutoCheck(true);
      expect(m.prefs.values[updatesAutoKey], 'true');
      expect(await ctl.autoCheckIfDue(), isA<UpdateAvailable>());
      expect(await ctl.autoCheckIfDue(), isNull);
      expect(m.client.requests, hasLength(1));

      // Eight days later it is due again.
      final later = make(now: DateTime.utc(2026, 11, 24, 9));
      later.prefs.values[updatesAutoKey] = 'true';
      later.prefs.values[updatesLastCheckedKey] =
          DateTime.utc(2026, 11, 16, 9).toIso8601String();
      later.c.invalidate(updateCheckProvider);
      expect(await later.c.read(updateCheckProvider.notifier).autoCheckIfDue(),
          isA<UpdateAvailable>());

      final soon = make(now: DateTime.utc(2026, 11, 20, 9));
      soon.prefs.values[updatesAutoKey] = 'true';
      soon.prefs.values[updatesLastCheckedKey] =
          DateTime.utc(2026, 11, 16, 9).toIso8601String();
      soon.c.invalidate(updateCheckProvider);
      expect(await soon.c.read(updateCheckProvider.notifier).autoCheckIfDue(),
          isNull);
      expect(soon.client.requests, isEmpty);
    });

    test('the default client never reaches the network', () async {
      expect(
        () => const NoNetworkUpdateFeedClient().fetch(Uri.parse('https://x')),
        throwsA(isA<UpdateUnreachable>()),
      );
    });

    test('the palette command exists', () {
      final ids = [
        for (final b in defaultPaletteCommandBuilders)
          for (final cmd in b(AppLocalizationsEn())) cmd.id,
      ];
      expect(ids, contains(PaletteCommandIds.checkUpdates));
    });
  });

  group('About', () {
    Future<({AppHarness app, FakeUpdateFeedClient client, _Opener opener})>
        pump(
      WidgetTester tester, {
      FakeUpdateFeedClient? client,
      TfPlatformKind platform = TfPlatformKind.desktop,
      Size size = const Size(1000, 1600),
      double textScale = 1,
      Brightness brightness = Brightness.light,
      Locale? locale,
    }) async {
      final fake = client ?? FakeUpdateFeedClient(body: _release());
      final opener = _Opener();
      final app = await pumpApp(
        tester,
        home: AboutScreen(
          packageInfo: Future.value(PackageInfo(
            appName: 'TaskFlow',
            packageName: 'taskflow',
            version: '0.1.0',
            buildNumber: '100',
          )),
        ),
        platform: platform,
        size: size,
        textScale: textScale,
        brightness: brightness,
        locale: locale,
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
          schemaVersionProvider.overrideWith((ref) async => 9),
          databaseFileSizeProvider.overrideWith((ref) async => 1024),
          updateFeedClientProvider.overrideWithValue(fake),
          installedVersionProvider.overrideWith((ref) async => _installed),
          urlOpenerProvider.overrideWithValue(opener),
        ],
      );
      return (app: app, client: fake, opener: opener);
    }

    Future<void> press(WidgetTester tester, AppHarness app) async {
      final button = find.byKey(const ValueKey('upd-check'));
      await _reveal(tester, button);
      await tester.tap(button);
      await app.settle();
    }

    testWidgets('opening About makes no request', (tester) async {
      final p = await pump(tester);
      await p.app.settle();
      expect(p.client.requests, isEmpty);
      expect(find.byKey(const ValueKey('upd-available')), findsNothing);
      await p.app.dispose();
    });

    testWidgets(
        'a newer release: notes, size, checksum; Get opens the file in the '
        'browser and nothing is downloaded by the app', (tester) async {
      final p = await pump(tester, platform: TfPlatformKind.android);
      await press(tester, p.app);
      expect(find.text('TaskFlow 0.2.0 is available'), findsOneWidget);
      expect(find.text('Faster lists.'), findsOneWidget);
      expect(find.text('Download size: 30.0 MB'), findsOneWidget);
      expect(find.text('SHA-256: $_sha'), findsOneWidget);
      expect(find.textContaining('Android asks before installing'),
          findsOneWidget);
      await _reveal(tester, find.byKey(const ValueKey('upd-get')));
      await tester.tap(find.byKey(const ValueKey('upd-get')));
      await p.app.settle();
      expect(p.opener.opened.single.path, endsWith('a.apk'));
      expect(p.client.requests, hasLength(1));
      expect(find.byKey(const ValueKey('upd-last')), findsOneWidget);
      await p.app.dispose();
    });

    testWidgets('a browser that cannot open says so', (tester) async {
      final p = await pump(tester);
      p.opener.ok = false;
      await press(tester, p.app);
      await _reveal(tester, find.byKey(const ValueKey('upd-get')));
      await tester.tap(find.byKey(const ValueKey('upd-get')));
      await p.app.settle();
      expect(find.byKey(const ValueKey('upd-open-failed')), findsOneWidget);
      await p.app.dispose();
    });

    testWidgets('up to date, offline, server error, bad data', (tester) async {
      final client = FakeUpdateFeedClient(
        body: _release(version: '0.1.0', build: 100),
      );
      final p = await pump(tester, client: client);
      await press(tester, p.app);
      expect(find.text('You have the newest version, 0.1.0 (build 100).'),
          findsOneWidget);
      client.offline = true;
      await press(tester, p.app);
      expect(find.byKey(const ValueKey('upd-offline')), findsOneWidget);
      client
        ..offline = false
        ..status = 503;
      await press(tester, p.app);
      expect(find.textContaining('(503)'), findsOneWidget);
      client
        ..status = 200
        ..body = '{"nope": true}';
      await press(tester, p.app);
      expect(find.byKey(const ValueKey('upd-bad-data')), findsOneWidget);
      await p.app.dispose();
    });

    testWidgets('a release with no file for this device points at its page',
        (tester) async {
      final p = await pump(
        tester,
        client: FakeUpdateFeedClient(body: _release(windows: false)),
      );
      await press(tester, p.app);
      expect(find.byKey(const ValueKey('upd-no-asset')), findsOneWidget);
      expect(find.byKey(const ValueKey('upd-get')), findsNothing);
      await _reveal(tester, find.byKey(const ValueKey('upd-page')));
      await tester.tap(find.byKey(const ValueKey('upd-page')));
      await p.app.settle();
      expect(p.opener.opened.single.path, contains('releases/tag'));
      await p.app.dispose();
    });

    testWidgets('the weekly switch is off by default and is stored',
        (tester) async {
      final p = await pump(tester);
      await p.app.settle();
      final toggle = find.byKey(const ValueKey('upd-auto'));
      await _reveal(tester, toggle);
      expect(p.app.container.read(updateCheckProvider).autoCheck, isFalse);
      await tester.tap(toggle);
      await p.app.settle();
      expect(p.app.container.read(updateCheckProvider).autoCheck, isTrue);
      expect(p.client.requests, isEmpty);
      await p.app.dispose();
    });

    for (final platform in TfPlatformKind.values) {
      for (final dark in [false, true]) {
        testWidgets(
            '360 px, 2x text, ${platform.name}, ${dark ? 'dark' : 'light'}: '
            'a newer release fits', (tester) async {
          final p = await pump(
            tester,
            platform: platform,
            size: const Size(360, 700),
            textScale: 2,
            brightness: dark ? Brightness.dark : Brightness.light,
          );
          await press(tester, p.app);
          final list = find.byKey(const ValueKey('about-screen'));
          for (var i = 0; i < 12; i++) {
            await tester.drag(list, const Offset(0, -300));
            await tester.pump();
          }
          expect(tester.takeException(), isNull);
          await p.app.dispose();
        });
      }
    }

    testWidgets('right to left: Arabic words and the version stay readable',
        (tester) async {
      final p = await pump(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 800),
        locale: const Locale('ar'),
      );
      await press(tester, p.app);
      expect(find.textContaining('يتوفّر TaskFlow'), findsOneWidget);
      expect(
        Directionality.of(
            tester.element(find.byKey(const ValueKey('upd-notes')))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      await p.app.dispose();
    });
  });

  testWidgets('the weekly check on start: a toast only for a newer release',
      (tester) async {
    final prefs = MemoryPreferenceStore()..values[updatesAutoKey] = 'true';
    final fake = FakeUpdateFeedClient(body: _release());
    final app = await pumpApp(
      tester,
      home: const UpdateAutoCheck(child: Scaffold(body: SizedBox.expand())),
      overrides: [
        preferenceStoreProvider.overrideWith((ref) async => prefs),
        updateFeedClientProvider.overrideWithValue(fake),
        installedVersionProvider.overrideWith((ref) async => _installed),
      ],
    );
    await app.settle();
    expect(fake.requests, hasLength(1));
    expect(find.text('TaskFlow 0.2.0 is available.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await app.dispose();
  });
}
