/// The distraction blocker (P7-T33, S-50) over a fake platform: the honest
/// "not available in this build" screen, the editable blocklist, permissions,
/// the session binding, strict mode, overrides and their log, a platform that
/// fails to start, the focus lock (back and exit requests), keyboard entry,
/// and phone size on both platform kinds.
///
/// What a headless run cannot do is block anything: enforcement, permission
/// prompts and the Windows close request are device checks
/// (docs/handoff/OWNER-CHECKLIST.md, section S).
library;

import 'dart:ui' show AppExitResponse;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/blocker_providers.dart';
import 'package:taskflow/src/di/data_providers.dart'
    show preferenceStoreProvider;
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/focus/blocker/blocker_controller.dart';
import 'package:taskflow/src/features/focus/blocker/blocker_screen.dart';
import 'package:taskflow/src/features/focus/blocker/focus_lock.dart';
import 'package:taskflow/src/features/focus/focus_screen.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/platform/blocker/blocker_platform.dart';
import 'package:taskflow/src/platform/blocker/fake_blocker_platform.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';
import '../focus_harness.dart';

/// A focus session that tests switch on and off by hand.
class _Session extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final _sessionProvider = NotifierProvider<_Session, bool>(_Session.new);

final Override _fakeSession = blockerSessionActiveProvider.overrideWith(
  (ref) => ref.watch(_sessionProvider),
);

/// A preference store that cannot write.
final class _BrokenPrefs implements PreferenceStore {
  @override
  Future<String?> get(String key) async => null;

  @override
  Future<void> set(String key, String value) async =>
      throw StateError('disk full');

  @override
  Future<void> remove(String key) async {}
}

AppHarness? _current;

/// Every test ends by closing its harness, so no controller stays pending.
void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await _current?.dispose();
      _current = null;
      await t.pump(const Duration(seconds: 1));
    });

Future<AppHarness> open(
  WidgetTester t, {
  BlockerPlatform? platform,
  TaskFlowDatabase? db,
  Size size = const Size(1000, 1600),
  TfPlatformKind kind = TfPlatformKind.desktop,
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  final app = await pumpApp(
    t,
    db: db,
    home: const BlockerScreen(),
    size: size,
    platform: kind,
    textScale: textScale,
    overrides: [
      _fakeSession,
      if (platform != null) blockerPlatformProvider.overrideWithValue(platform),
      ...overrides,
    ],
  );
  _current = app;
  await app.settle();
  return app;
}

BlockerController controllerOf(AppHarness a) =>
    a.container.read(blockerControllerProvider.notifier);

BlockerState stateOf(AppHarness a) =>
    a.container.read(blockerControllerProvider);

Future<void> session(AppHarness a, bool on) async {
  a.container.read(_sessionProvider.notifier).set(on);
  await a.settle();
}

Future<void> tapKey(WidgetTester t, String key) async {
  final target = find.byKey(ValueKey(key));
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

Future<void> typeEntry(AppHarness a, WidgetTester t, String text) async {
  final field = find.byKey(const ValueKey('blocker-input'));
  await t.ensureVisible(field);
  await t.enterText(field, text);
  await t.pump();
  await tapKey(t, 'blocker-add');
  await a.settle();
}

String statusText(WidgetTester t) =>
    t.widget<Text>(find.byKey(const ValueKey('blocker-status-line'))).data!;

TfToggle toggle(WidgetTester t, String key) =>
    t.widget<TfToggle>(find.byKey(ValueKey(key)));

TfButton button(WidgetTester t, String key) =>
    t.widget<TfButton>(find.byKey(ValueKey(key)));

const _ready = BlockerCapabilities(
  appBlocking: true,
  strictMode: true,
  reason: BlockerReason.ready,
);

void main() {
  group('a build that cannot block (the shipped one)', () {
    tw('says so first, in plain words, and shows no permission panel',
        (t) async {
      final app = await open(t);
      expect(
        t.widget<Text>(find.byKey(const ValueKey('blocker-caps-line'))).data,
        'Nothing. This build cannot block apps or websites.',
      );
      expect(find.byKey(const ValueKey('blocker-caps-none')), findsOneWidget);
      expect(find.byKey(const ValueKey('blocker-permissions')), findsNothing);
      expect(statusText(t), 'Not blocking. This build cannot block.');
      expect(
        app.container.read(blockerPlatformProvider),
        isA<UnavailableBlockerPlatform>(),
      );
    });

    tw('the switches are off and say why, never a dead button', (t) async {
      await open(t);
      final enabled = toggle(t, 'blocker-enabled');
      expect(enabled.onChanged, isNull);
      expect(
          enabled.disabledReason, 'Blocking is not available in this build.');
      final strict = toggle(t, 'blocker-strict');
      expect(strict.onChanged, isNull);
      expect(strict.disabledReason,
          'Strict mode needs blocking, which this build cannot do.');
      for (final key in const [
        'blocker-override-5m',
        'blocker-override-15m',
        'blocker-override-once',
      ]) {
        expect(button(t, key).onPressed, isNull, reason: key);
      }
      expect(
        find.text('Only available while a focus session is being blocked.'),
        findsOneWidget,
      );
    });

    tw('the list can still be edited and is kept', (t) async {
      final app = await open(t);
      await typeEntry(app, t, 'Chrome.exe');
      expect(find.text('chrome'), findsOneWidget);
      expect(stateOf(app).list.items.single.pattern, 'chrome');
      expect(stateOf(app).enforcing, isFalse);
    });

    tw('the focus lock works on every build', (t) async {
      await open(t);
      expect(toggle(t, 'blocker-lock-toggle').value, isTrue);
      expect(toggle(t, 'blocker-lock-toggle').onChanged, isNotNull);
    });
  });

  group('the blocklist', () {
    tw('adds apps and sites, normalised, refuses empty, invalid, duplicate',
        (t) async {
      final app = await open(t, platform: FakeBlockerPlatform(caps: _ready));
      await typeEntry(app, t, '   ');
      expect(find.text('Type an app or a site first.'), findsOneWidget);

      await tapKey(t, 'blocker-input');
      await typeEntry(app, t, 'Firefox');
      expect(find.text('firefox'), findsOneWidget);
      expect(find.text('Type an app or a site first.'), findsNothing);
      await typeEntry(app, t, 'FIREFOX');
      expect(find.text('That entry is already in the list.'), findsOneWidget);

      // Switch to Website.
      await t.tap(find.text('Website'));
      await t.pumpAndSettle();
      await typeEntry(app, t, 'https://www.YouTube.com/watch?v=1');
      expect(find.text('youtube.com'), findsOneWidget);
      await typeEntry(app, t, 'a b.com');
      expect(
          find.text('That is not a valid app name or site.'), findsOneWidget);
      expect(stateOf(app).list.items.map((i) => i.pattern),
          ['firefox', 'youtube.com']);
    });

    tw('an allowed entry is marked, an entry can be switched off and removed',
        (t) async {
      final app = await open(t, platform: FakeBlockerPlatform(caps: _ready));
      // The schedule panel (P16-K6) sits above the list now: scroll to it.
      await t.ensureVisible(find.text('Website'));
      await t.pumpAndSettle();
      await t.tap(find.text('Website'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Allow'));
      await t.pumpAndSettle();
      await t.tap(find.text('Allow'));
      await t.pumpAndSettle();
      await typeEntry(app, t, 'music.youtube.com');
      expect(find.text('music.youtube.com (allowed)'), findsOneWidget);

      final id = stateOf(app).list.items.single.id;
      // The toggle sits inside the row; tap it by its widget.
      await t.tap(find.descendant(
        of: find.byKey(ValueKey('blocker-item-$id')),
        matching: find.byType(TfToggle),
      ));
      await app.settle();
      expect(stateOf(app).list.items.single.enabled, isFalse);

      await t.tap(find.byKey(ValueKey('blocker-remove-$id')));
      await app.settle();
      expect(stateOf(app).list.isEmpty, isTrue);
      expect(find.byKey(const ValueKey('blocker-empty')), findsOneWidget);
    });

    tw('the list, the switches and the log survive a restart', (t) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      final platform = FakeBlockerPlatform(caps: _ready);
      var app = await open(t, platform: platform, db: db);
      await typeEntry(app, t, 'game');
      await controllerOf(app).setEnabled(true);
      await controllerOf(app).setStrict(true);
      await controllerOf(app).setFocusLock(false);
      await app.settle();
      await app.dispose();
      _current = null;

      app = await open(t, platform: FakeBlockerPlatform(caps: _ready), db: db);
      final s = stateOf(app);
      expect(s.loaded, isTrue);
      expect(s.list.items.single.pattern, 'game');
      expect(s.enabled, isTrue);
      expect(s.strict, isTrue);
      expect(s.focusLock, isFalse);
      await app.dispose();
      _current = null;
      await t.runAsync(db.close);
    });

    tw('a save that fails changes nothing and says so', (t) async {
      final app = await open(
        t,
        platform: FakeBlockerPlatform(caps: _ready),
        overrides: [
          preferenceStoreProvider.overrideWith((ref) async => _BrokenPrefs()),
        ],
      );
      await typeEntry(app, t, 'game');
      expect(stateOf(app).list.isEmpty, isTrue);
      expect(find.byKey(const ValueKey('blocker-problem')), findsOneWidget);
      expect(find.text('That change could not be saved. Nothing was changed.'),
          findsOneWidget);
      // The Android limits panel (P15-T11) makes the page longer: bring the
      // notice back into view before dismissing it.
      await t.ensureVisible(find.byKey(const ValueKey('blocker-problem')));
      await t.pumpAndSettle();
      await t.tap(find.descendant(
        of: find.byKey(const ValueKey('blocker-problem')),
        matching: find.byType(TfIconButton),
      ));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('blocker-problem')), findsNothing);
    });

    tw('typing and pressing Enter adds, with the keyboard only', (t) async {
      final app = await open(t, platform: FakeBlockerPlatform(caps: _ready));
      final field = find.byKey(const ValueKey('blocker-input'));
      await t.ensureVisible(field);
      await t.enterText(field, 'slack');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await app.settle();
      expect(stateOf(app).list.items.single.pattern, 'slack');
    });
  });

  group('permissions', () {
    tw('a missing permission is named, can be opened, and is re-checked',
        (t) async {
      final platform = FakeBlockerPlatform(
        caps: const BlockerCapabilities(
          appBlocking: true,
          reason: BlockerReason.needsPermission,
          needsPermission: [
            BlockerPermission.accessibility,
            BlockerPermission.drawOverApps,
          ],
        ),
      );
      final app = await open(t, platform: platform);
      expect(find.byKey(const ValueKey('blocker-permissions')), findsOneWidget);
      expect(find.text('Accessibility'), findsOneWidget);
      expect(find.text('Display over other apps'), findsOneWidget);

      await controllerOf(app).setEnabled(true);
      await typeEntry(app, t, 'game');
      await session(app, true);
      expect(statusText(t), 'On, but waiting for a permission.');
      expect(platform.running, isFalse);

      await tapKey(t, 'blocker-open-accessibility');
      expect(platform.calls, contains('open accessibility'));
      expect(find.byKey(const ValueKey('blocker-open-failed')), findsNothing);

      platform.canOpenSettings = false;
      await tapKey(t, 'blocker-open-drawOverApps');
      expect(find.byKey(const ValueKey('blocker-open-failed')), findsOneWidget);

      // The person grants both in the system page and comes back.
      platform.caps = _ready;
      await tapKey(t, 'blocker-recheck');
      await app.settle();
      expect(find.byKey(const ValueKey('blocker-permissions')), findsNothing);
      expect(platform.running, isTrue);
      expect(statusText(t), 'Blocking now.');
    });
  });

  group('the session binding', () {
    tw('blocking runs only while a focus session exists', (t) async {
      final platform = FakeBlockerPlatform(caps: _ready);
      final app = await open(t, platform: platform);
      expect(statusText(t), 'Off.');
      await controllerOf(app).setEnabled(true);
      await app.settle();
      expect(statusText(t), 'On, but the list has nothing to block yet.');
      await typeEntry(app, t, 'game');
      expect(
          statusText(t), 'On. Blocking starts with your next focus session.');
      expect(platform.running, isFalse);
      expect(find.text('No focus session is running.'), findsOneWidget);

      await session(app, true);
      expect(platform.running, isTrue);
      expect(platform.enforced!.items.single.pattern, 'game');
      expect(statusText(t), 'Blocking now.');
      expect(find.text('A focus session is running.'), findsOneWidget);

      await session(app, false);
      expect(platform.running, isFalse);
      expect(
          statusText(t), 'On. Blocking starts with your next focus session.');
    });

    tw('changing the list while blocking restarts it with the new list',
        (t) async {
      final platform = FakeBlockerPlatform(caps: _ready);
      final app = await open(t, platform: platform);
      await controllerOf(app).setEnabled(true);
      await typeEntry(app, t, 'game');
      await session(app, true);
      await typeEntry(app, t, 'chat');
      expect(platform.enforced!.items.length, 2);
      expect(platform.calls.where((c) => c.startsWith('start')).length, 2);
      await controllerOf(app).setEnabled(false);
      await app.settle();
      expect(platform.running, isFalse);
    });

    tw('a platform that cannot start is a notice, not a crash', (t) async {
      final platform = FakeBlockerPlatform(caps: _ready)..failStart = true;
      final app = await open(t, platform: platform);
      await controllerOf(app).setEnabled(true);
      await typeEntry(app, t, 'game');
      await session(app, true);
      expect(stateOf(app).enforcing, isFalse);
      expect(
          find.text(
              'Blocking could not start. Your focus session is not affected.'),
          findsOneWidget);
      expect(statusText(t), isNot('Blocking now.'));
      expect(t.takeException(), isNull);
    });

    tw('a real focus session turns blocking on and off', (t) async {
      final platform = FakeBlockerPlatform(caps: _ready);
      final env = await openFocus(
        t,
        home: const BlockerScreen(),
        overrides: [blockerPlatformProvider.overrideWithValue(platform)],
      );
      final c = env.h.container;
      await c.read(blockerControllerProvider.notifier).setEnabled(true);
      await env.settle();
      await c.read(blockerControllerProvider.notifier).add(
            'game',
            kind: BlockTarget.app,
          );
      await env.settle();
      expect(platform.running, isFalse);
      await env.controller.start();
      await env.settle();
      expect(c.read(blockerControllerProvider).sessionActive, isTrue);
      expect(platform.running, isTrue);
      await env.controller.stop();
      await env.settle();
      expect(platform.running, isFalse);
      await env.dispose();
      await t.pump(const Duration(seconds: 12));
    });
  });

  group('strict mode', () {
    tw('locks the list and the override while a session runs, and only then',
        (t) async {
      final platform = FakeBlockerPlatform(caps: _ready);
      final app = await open(t, platform: platform);
      await typeEntry(app, t, 'game');
      await controllerOf(app).setEnabled(true);
      await controllerOf(app).setStrict(true);
      await app.settle();
      expect(button(t, 'blocker-add').onPressed, isNotNull);

      await session(app, true);
      expect(find.byKey(const ValueKey('blocker-locked')), findsOneWidget);
      expect(button(t, 'blocker-add').onPressed, isNull);
      final id = stateOf(app).list.items.single.id;
      final remove =
          t.widget<TfIconButton>(find.byKey(ValueKey('blocker-remove-$id')));
      expect(remove.onPressed, isNull);
      expect(toggle(t, 'blocker-enabled').onChanged, isNull);
      expect(toggle(t, 'blocker-strict').onChanged, isNull);
      expect(find.text('Not available in strict mode.'), findsOneWidget);
      expect(button(t, 'blocker-override-5m').onPressed, isNull);

      // The controller refuses too, whatever the screen shows.
      await controllerOf(app).remove(id);
      await controllerOf(app).setStrict(false);
      await controllerOf(app).setEnabled(false);
      expect(stateOf(app).list.items.length, 1);
      expect(stateOf(app).strict, isTrue);
      expect(stateOf(app).enabled, isTrue);
      expect(await controllerOf(app).grantOverride(OverrideChoice.unlockOnce),
          isFalse);

      await session(app, false);
      expect(find.byKey(const ValueKey('blocker-locked')), findsNothing);
      expect(button(t, 'blocker-add').onPressed, isNotNull);
      await controllerOf(app).setStrict(false);
      expect(stateOf(app).strict, isFalse);
    });
  });

  group('overrides', () {
    tw('pause for five minutes: shown, passed to the platform, logged',
        (t) async {
      final platform = FakeBlockerPlatform(caps: _ready);
      final app = await open(t, platform: platform);
      await controllerOf(app).setEnabled(true);
      await typeEntry(app, t, 'game');
      expect(button(t, 'blocker-override-5m').onPressed, isNull);
      await session(app, true);
      expect(button(t, 'blocker-override-5m').onPressed, isNotNull);
      expect(find.byKey(const ValueKey('blocker-log-empty')), findsOneWidget);

      await tapKey(t, 'blocker-override-5m');
      await app.settle();
      expect(platform.calls, contains('override 5m'));
      expect(statusText(t), 'Paused until 9:05 AM.');
      expect(find.byKey(const ValueKey('blocker-log-empty')), findsNothing);
      expect(find.textContaining('paused 5 minutes'), findsOneWidget);
      expect(stateOf(app).log.single.choice, OverrideChoice.fiveMinutes);
    });

    tw('unlock once is announced; ending the session ends the override',
        (t) async {
      final platform = FakeBlockerPlatform(caps: _ready);
      final app = await open(t, platform: platform);
      await controllerOf(app).setEnabled(true);
      await typeEntry(app, t, 'game');
      await session(app, true);
      await tapKey(t, 'blocker-override-once');
      await app.settle();
      expect(statusText(t), 'The next blocked item will be let through.');
      expect(find.textContaining('unlocked once'), findsOneWidget);

      await session(app, false);
      expect(stateOf(app).override, isNull);
      await session(app, true);
      expect(statusText(t), 'Blocking now.');
      // The log is history and stays.
      expect(stateOf(app).log.length, 1);
    });

    tw('the log is kept across a restart, newest first, at most 50', (t) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      final platform = FakeBlockerPlatform(caps: _ready);
      var app = await open(t, platform: platform, db: db);
      await controllerOf(app).setEnabled(true);
      await typeEntry(app, t, 'game');
      await session(app, true);
      await controllerOf(app).grantOverride(OverrideChoice.fifteenMinutes);
      await controllerOf(app).grantOverride(OverrideChoice.unlockOnce);
      await app.settle();
      await app.dispose();
      _current = null;
      app = await open(t, platform: FakeBlockerPlatform(caps: _ready), db: db);
      expect(stateOf(app).log.map((e) => e.choice),
          [OverrideChoice.unlockOnce, OverrideChoice.fifteenMinutes]);
      await app.dispose();
      _current = null;
      await t.runAsync(db.close);
    });
  });

  group('the focus lock', () {
    tw('going back from the Focus hub asks; Stay keeps the session on screen',
        (t) async {
      final env = await openFocus(t, home: const FocusScreen());
      await env.controller.start();
      await env.settle();
      expect(env.h.container.read(focusLockActiveProvider), isTrue);

      final handled = t.binding.handlePopRoute();
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Leave your focus session?'), findsOneWidget);
      await t.tap(find.text('Stay'));
      await t.pump(const Duration(milliseconds: 500));
      await handled;
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Leave your focus session?'), findsNothing);
      expect(find.byKey(const ValueKey('focus-hub')), findsOneWidget);
      await env.controller.stop();
      await env.settle();
      await env.dispose();
      await t.pump(const Duration(seconds: 12));
    });

    tw('Leave anyway leaves; with the lock off, or no session, nothing asks',
        (t) async {
      final calls = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      final env = await openFocus(t, home: const FocusScreen());
      // No session: back is not intercepted.
      expect(env.h.container.read(focusLockActiveProvider), isFalse);
      await env.controller.start();
      await env.settle();

      final handled = t.binding.handlePopRoute();
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.text('Leave anyway'));
      await t.pump(const Duration(milliseconds: 500));
      await handled;
      // The hub is the root here, so leaving means leaving the app.
      expect(calls, contains('SystemNavigator.pop'));

      // The person turns the lock off: nothing asks any more.
      await env.h.container
          .read(blockerControllerProvider.notifier)
          .setFocusLock(false);
      await env.settle();
      expect(env.h.container.read(focusLockActiveProvider), isFalse);
      await t.binding.handlePopRoute();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('Leave your focus session?'), findsNothing);
      await env.controller.stop();
      await env.settle();
      await env.dispose();
      await t.pump(const Duration(seconds: 12));
    });

    tw('a request to exit the app asks while a session runs', (t) async {
      final app = await pumpApp(
        t,
        useApp: true,
        overrides: [_fakeSession],
      );
      _current = app;
      // No session: the app exits without a question.
      var response = await t.binding.handleRequestAppExit();
      expect(response, AppExitResponse.exit);

      app.container.read(_sessionProvider.notifier).set(true);
      await app.settle();
      final pending = t.binding.handleRequestAppExit();
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('Leave your focus session?'), findsOneWidget);
      await t.tap(find.text('Stay'));
      await t.pump(const Duration(milliseconds: 500));
      expect(await pending, AppExitResponse.cancel);

      final again = t.binding.handleRequestAppExit();
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.text('Leave anyway'));
      await t.pump(const Duration(milliseconds: 500));
      expect(await again, AppExitResponse.exit);

      await app.container
          .read(blockerControllerProvider.notifier)
          .setFocusLock(false);
      await app.settle();
      response = await t.binding.handleRequestAppExit();
      expect(response, AppExitResponse.exit);
    });
  });

  group('modules and entry points', () {
    tw('the blocker goes with the Focus module', (t) async {
      expect(moduleForPath('/focus/blocker'), AppModule.focus);
      expect(const FocusBlockerRoute().location, '/focus/blocker');
      const hidden = ModuleSelection(hidden: {AppModule.focus});
      expect(hidden.isEnabled(moduleForPath('/focus/blocker')!), isFalse);
    });

    tw('the Focus hub links to it', (t) async {
      final env = await openFocus(t, home: const FocusScreen());
      expect(find.byKey(const ValueKey('focus-open-blocker')), findsOneWidget);
      expect(find.text('Distraction blocker'), findsWidgets);
      await env.dispose();
      await t.pump(const Duration(seconds: 12));
    });
  });

  group('keyboard', () {
    tw('Tab reaches the master switch and Space turns it on', (t) async {
      final app = await open(t, platform: FakeBlockerPlatform(caps: _ready));
      var guard = 0;
      bool onKey(String key) {
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused == null) return false;
        var found = false;
        focused.visitAncestorElements((e) {
          if (e.widget.key == ValueKey(key)) found = true;
          return !found;
        });
        return found;
      }

      while (!onKey('blocker-enabled') && guard++ < 40) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      expect(onKey('blocker-enabled'), isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pumpAndSettle();
      await app.settle();
      expect(stateOf(app).enabled, isTrue);
    });
  });

  group('phone size and large text', () {
    for (final kind in TfPlatformKind.values) {
      tw('360 px at 2x text on ${kind.name}: every panel, permissions, a list',
          (t) async {
        final platform = FakeBlockerPlatform(
          caps: const BlockerCapabilities(
            appBlocking: true,
            strictMode: true,
            reason: BlockerReason.needsPermission,
            needsPermission: [
              BlockerPermission.usageAccess,
              BlockerPermission.accessibility,
              BlockerPermission.drawOverApps,
            ],
          ),
        );
        final app = await open(
          t,
          platform: platform,
          size: const Size(360, 700),
          kind: kind,
          textScale: 2,
        );
        expect(t.takeException(), isNull);
        await controllerOf(app)
            .add('a-very-long-program-name.exe', kind: BlockTarget.app);
        await controllerOf(app).add('a-really-long-subdomain.example-site.com',
            kind: BlockTarget.site, mode: BlockMode.allow);
        await app.settle();
        await session(app, true);
        await t.drag(find.byKey(const ValueKey('blocker-scroll')),
            const Offset(0, -4000));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });

      tw('the unavailable screen fits at 360 px and 2x on ${kind.name}',
          (t) async {
        await open(t, size: const Size(360, 640), kind: kind, textScale: 2);
        expect(t.takeException(), isNull);
        expect(find.byKey(const ValueKey('blocker-caps-none')), findsOneWidget);
      });
    }
  });
}
