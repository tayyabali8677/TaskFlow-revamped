/// The seams the shell calls for "New" and Search: replaceable by one provider
/// override, with placeholders until the real flows land.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:taskflow/src/features/search/command_palette_launcher.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/overlay_helpers.dart';
import '../support/pump_app.dart';
import '../support/shell_support.dart';

class _FakeCapture implements CaptureLauncher {
  final List<CaptureRequest> requests = [];

  @override
  Future<void> open(BuildContext context, CaptureRequest request) async {
    requests.add(request);
  }
}

class _FakePalette implements CommandPaletteLauncher {
  final List<PaletteRequest> requests = [];

  @override
  Future<void> open(BuildContext context, PaletteRequest request) async {
    requests.add(request);
  }
}

void main() {
  group('capture', () {
    testWidgets('the desktop New button asks for a dialog, not a sheet',
        (tester) async {
      final fake = _FakeCapture();
      await pumpShell(
        tester,
        platform: TfPlatformKind.desktop,
        overrides: [captureLauncherProvider.overrideWithValue(fake)],
      );
      await tester.tap(find.text('New'));
      await tester.pump();
      expect(fake.requests.single.asSheet, isFalse);
    });

    testWidgets('the Android add button asks for a sheet', (tester) async {
      final fake = _FakeCapture();
      await pumpShell(
        tester,
        platform: TfPlatformKind.android,
        overrides: [captureLauncherProvider.overrideWithValue(fake)],
      );
      await tester.tap(find.byKey(const ValueKey('shell-fab')));
      await tester.pump();
      expect(fake.requests.single.asSheet, isTrue);
    });

    testWidgets('quick capture opens and Android back closes it',
        (tester) async {
      await pumpShell(tester, platform: TfPlatformKind.android);
      await tester.tap(find.byKey(const ValueKey('shell-fab')));
      await tester.pumpAndSettle();
      expect(find.text('Quick capture'), findsOneWidget);

      await pressBack(tester);
      expect(find.text('Quick capture'), findsNothing);
    });

    testWidgets('context defaults travel with the request', (tester) async {
      final fake = _FakeCapture();
      await pumpApp(
        tester,
        overrides: [captureLauncherProvider.overrideWithValue(fake)],
        home: Consumer(
          builder: (context, ref, _) => TfButton.primary(
            label: 'Add to project',
            onPressed: () =>
                launchCapture(context, ref, asSheet: false, projectId: 'p1'),
          ),
        ),
      );
      await tester.tap(find.text('Add to project'));
      await tester.pump();
      expect(fake.requests.single.projectId, 'p1');
    });
  });

  group('command palette', () {
    testWidgets('the desktop search field asks for a dialog', (tester) async {
      final fake = _FakePalette();
      await pumpShell(
        tester,
        platform: TfPlatformKind.desktop,
        overrides: [commandPaletteLauncherProvider.overrideWithValue(fake)],
      );
      await tester.tap(find.byKey(const ValueKey('shell-search')));
      await tester.pump();
      expect(fake.requests.single.asSheet, isFalse);
    });

    testWidgets('the Android search button asks for a full-height sheet',
        (tester) async {
      final fake = _FakePalette();
      await pumpShell(
        tester,
        platform: TfPlatformKind.android,
        overrides: [commandPaletteLauncherProvider.overrideWithValue(fake)],
      );
      await tester.tap(find.byType(TfIconButton));
      await tester.pump();
      expect(fake.requests.single.asSheet, isTrue);
    });

    testWidgets('an initial query is passed through', (tester) async {
      final fake = _FakePalette();
      await pumpApp(
        tester,
        overrides: [commandPaletteLauncherProvider.overrideWithValue(fake)],
        home: Consumer(
          builder: (context, ref, _) => TfButton.primary(
            label: 'Find tag',
            onPressed: () => launchCommandPalette(
              context,
              ref,
              asSheet: false,
              initialQuery: '#errand',
            ),
          ),
        ),
      );
      await tester.tap(find.text('Find tag'));
      await tester.pump();
      expect(fake.requests.single.initialQuery, '#errand');
    });
  });
}
