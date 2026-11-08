/// ST-07 (P7-T43): when a write fails because the device is out of space the
/// whole app says so, at the top of every screen, until a real write works
/// again. Other failures raise nothing.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/errors/error_reporter.dart';
import 'package:taskflow/src/core/errors/storage_full_notice.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../../di/appearance_providers_test.dart' show FlakyStore;
import '../../support/pump_app.dart';

final class _Failure implements Exception {
  _Failure(this.text);
  final String text;
  @override
  String toString() => text;
}

ErrorReporter _reporter() => ErrorReporter(sink: (_) {}, debugMode: false);

void main() {
  group('the reporter', () {
    test('a storage-full failure raises the flag; others do not', () {
      final r = _reporter();
      expect(r.storageFull.value, isFalse);
      r.report(_Failure('locked'), null, where: 'x');
      expect(r.storageFull.value, isFalse);
      r.report(_Failure('database or disk is full'), null, where: 'x');
      expect(r.storageFull.value, isTrue);
    });

    test('clearing lowers it, and the same failure raises it again', () {
      final r = _reporter();
      final error = _Failure('No space left on device, errno = 28');
      r.report(error, null);
      expect(r.storageFull.value, isTrue);
      r.clearStorageFull();
      expect(r.storageFull.value, isFalse);
      r.report(error, null);
      expect(r.storageFull.value, isTrue,
          reason: 'the same object reported again still counts');
    });

    test('the message is read, never kept: a release build logs the type only',
        () {
      final logged = <String>[];
      final r = ErrorReporter(sink: logged.add, debugMode: false);
      r.report(_Failure('database or disk is full'), null);
      expect(logged.single, isNot(contains('database or disk is full')));
    });
  });

  group('the notice', () {
    Future<(AppHarness, ErrorReporter, FlakyStore)> pump(
      WidgetTester tester, {
      TfPlatformKind platform = TfPlatformKind.desktop,
      Size size = const Size(1280, 800),
      double textScale = 1,
      Brightness brightness = Brightness.light,
    }) async {
      final reporter = _reporter();
      final store = FlakyStore();
      final app = await pumpApp(
        tester,
        useApp: true,
        platform: platform,
        size: size,
        textScale: textScale,
        brightness: brightness,
        overrides: [
          errorReporterProvider.overrideWithValue(reporter),
          preferenceStoreProvider.overrideWith((ref) async => store),
        ],
      );
      return (app, reporter, store);
    }

    testWidgets('nothing shows until a write fails for lack of space',
        (tester) async {
      final (app, reporter, _) = await pump(tester);
      expect(find.text('Changes cannot be saved'), findsNothing);
      reporter.report(_Failure('locked'), null);
      await app.settle();
      expect(find.text('Changes cannot be saved'), findsNothing);
      await app.dispose();
    });

    testWidgets('a full device raises a notice above whatever screen is open',
        (tester) async {
      final (app, reporter, _) = await pump(tester);
      reporter.report(_Failure('database or disk is full'), null);
      await app.settle();
      expect(find.text('Changes cannot be saved'), findsOneWidget);
      expect(find.textContaining('out of storage space'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);
      expect(find.textContaining('SQLITE'), findsNothing);
      // The app underneath is still there.
      expect(find.text('Today'), findsWidgets);
      await app.dispose();
    });

    testWidgets('Check again with room: a real write works, the notice goes',
        (tester) async {
      final (app, reporter, store) = await pump(tester);
      reporter.report(_Failure('database or disk is full'), null);
      await app.settle();
      await tester.tap(find.text('Check again'));
      await app.settle();
      expect(store.values.keys, contains(storageProbeKey));
      expect(find.text('Changes cannot be saved'), findsNothing);
      expect(reporter.storageFull.value, isFalse);
      expect(find.text('Saving works again.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await app.dispose();
    });

    testWidgets('Check again with no room: the notice stays and says so',
        (tester) async {
      final (app, reporter, store) = await pump(tester);
      store.failWrites = true;
      reporter.report(_Failure('database or disk is full'), null);
      await app.settle();
      await tester.tap(find.text('Check again'));
      await app.settle();
      expect(find.text('Changes cannot be saved'), findsOneWidget);
      expect(reporter.storageFull.value, isTrue);
      expect(
        find.text('There is still no space to save. Free some space and '
            'check again.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 10));
      await app.dispose();
    });

    testWidgets('it cannot be dismissed, only resolved', (tester) async {
      final (app, reporter, _) = await pump(tester);
      reporter.report(_Failure('database or disk is full'), null);
      await app.settle();
      expect(find.byTooltip('Dismiss'), findsNothing);
      await app.dispose();
    });

    testWidgets('Database health opens from the notice', (tester) async {
      final (app, reporter, _) = await pump(tester);
      reporter.report(_Failure('database or disk is full'), null);
      await app.settle();
      await tester.tap(find.text('Database health'));
      await app.settle();
      expect(
        app.container.read(appRouterProvider).state.uri.path,
        '/settings/$databaseHealthPath',
      );
      await app.dispose();
    });

    for (final platform in TfPlatformKind.values) {
      for (final dark in [false, true]) {
        testWidgets(
            '360 wide, 2x text, ${platform.name}, ${dark ? 'dark' : 'light'}: '
            'no overflow', (tester) async {
          final (app, reporter, _) = await pump(
            tester,
            platform: platform,
            size: const Size(360, 700),
            textScale: 2,
            brightness: dark ? Brightness.dark : Brightness.light,
          );
          reporter.report(_Failure('database or disk is full'), null);
          await app.settle();
          expect(find.text('Changes cannot be saved'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await app.dispose();
        });
      }
    }
  });
}
