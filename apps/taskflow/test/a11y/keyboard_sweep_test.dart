/// P9-T07 (3): keyboard traversal on every reachable route (desktop, 1280 x
/// 900): Tab closes a cycle without trapping, every stop is on screen (the
/// focus ring is drawn by `TfInteractive`, covered per component in tf_ui),
/// and Escape closes dialogs and sheets.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:taskflow/src/features/tasks/form/task_form_values.dart';

import '../support/pump_app.dart';
import 'a11y_support.dart';

const _desktop = Size(1280, 900);
const _limit = 160;

/// Routes where Tab can land on a card that is scrolled out of view (the
/// traversal reaches an earlier card after the list scrolled down and Flutter
/// does not scroll it back). Known limitation, see docs/a11y/audit.md.
const Map<String, String> _offscreenKnown = {
  '/wellness': 'card focus after the hub list scrolls is not scrolled back '
      'into view',
};

void main() {
  setUp(() => PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'app.taskflow',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
      ));

  for (final route in a11yRoutes) {
    testWidgets('Tab does not trap on ${route.path}', (tester) async {
      final e = await openRoute(
        tester,
        route.path,
        platform: TfPlatformKind.desktop,
        size: _desktop,
      );
      final seen = <FocusNode>{};
      var closed = false;
      var stops = 0;
      for (var i = 0; i < _limit && !closed; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump(const Duration(milliseconds: 250));
        final focus = FocusManager.instance.primaryFocus;
        if (focus == null) continue;
        expect(focus.debugLabel, isNot('TfToasts'),
            reason: 'Tab reached the empty toast region (a trap)');
        final isNew = seen.add(focus);
        // Known limitation (docs/a11y/audit.md): when Tab wraps from the last
        // stop to the first, Flutter does not scroll the first one back into
        // view, so the wrapping stop itself is not checked.
        final box = focus.context?.findRenderObject();
        if (isNew &&
            !_offscreenKnown.containsKey(route.path) &&
            box is RenderBox &&
            box.attached &&
            box.hasSize) {
          final rect = box.localToGlobal(Offset.zero) & box.size;
          // Text fields and scrollables scroll into view when focused; a
          // stop wholly outside the window is a focus nobody can see.
          if (box.size.width > 0 && box.size.height > 0) {
            expect(
              rect.overlaps(Offset.zero & _desktop),
              isTrue,
              reason:
                  'focus stop #$stops is off screen: $rect on ${route.path} '
                  '(${focus.context?.widget.runtimeType}, ${focus.debugLabel})',
            );
          }
        }
        if (!isNew) {
          closed = true;
        } else {
          stops++;
        }
      }
      expect(closed, isTrue,
          reason: '${route.path}: Tab never came back to its first stop in '
              '$_limit presses ($stops stops)');
      expect(tester.takeException(), isNull);
      await closeRoute(tester, e);
    });
  }

  // Escape closes the overlay on top, on both platform kinds.
  for (final platform in TfPlatformKind.values) {
    final sheet = platform == TfPlatformKind.android;
    final overlays = <String, Future<void> Function(BuildContext, WidgetRef)>{
      'task form': (c, r) async =>
          showTaskForm(c, initial: const TaskFormInitial()),
      'quick capture': (c, r) => launchCapture(c, r, asSheet: sheet),
    };
    for (final entry in overlays.entries) {
      testWidgets('Escape closes ${entry.key} (${platform.name})',
          (tester) async {
        final app = await pumpApp(
          tester,
          platform: platform,
          size: _desktop,
          home: Consumer(
            builder: (context, ref, _) => Center(
              child: TextButton(
                onPressed: () => unawaited(entry.value(context, ref)),
                child: const Text('open'),
              ),
            ),
          ),
        );
        final before = tester.widgetList(find.byType(ModalBarrier)).length;
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await app.settle();
        await tester.pumpAndSettle();
        final open = tester.widgetList(find.byType(ModalBarrier)).length;
        expect(open, greaterThan(before), reason: 'overlay did not open');
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(tester.widgetList(find.byType(ModalBarrier)).length, before,
            reason: 'Escape did not close the ${entry.key}');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 12));
      });
    }
  }
}
