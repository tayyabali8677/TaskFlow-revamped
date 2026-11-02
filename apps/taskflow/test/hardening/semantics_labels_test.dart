/// P1-T25: nothing a screen reader can activate or type into is nameless.
///
/// Mounts each P1 screen in the real route tree with semantics on, walks the
/// semantics tree, and fails on any node that can be tapped, toggled or typed
/// into but has no label, value or hint. Icon-only buttons are the usual
/// culprit (`TfIconButton` makes the label a required argument; this catches
/// raw `InkWell`/`GestureDetector` controls and unlabeled fields).
library;

import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../support/pump_app.dart';

bool _hasName(SemanticsData d) =>
    d.label.trim().isNotEmpty ||
    d.value.trim().isNotEmpty ||
    d.hint.trim().isNotEmpty ||
    d.tooltip.trim().isNotEmpty;

/// True when [node] or anything below it is named.
bool _namedBelow(SemanticsNode node) {
  var found = _hasName(node.getSemanticsData());
  node.visitChildren((child) {
    if (_namedBelow(child)) found = true;
    return !found;
  });
  return found;
}

/// Interactive nodes under [node] that no screen reader could name: no label,
/// value or hint on the node, on an ancestor, or on a descendant. Flutter
/// splits one control into a labelled node and a bare tap target, which is
/// fine; a bare tap target on its own is not.
List<String> _nameless(SemanticsNode node, String path,
    {bool ancestorNamed = false}) {
  final out = <String>[];
  final data = node.getSemanticsData();
  final interactive = data.hasAction(SemanticsAction.tap) ||
      data.hasAction(SemanticsAction.setText) ||
      data.flagsCollection.isButton ||
      data.flagsCollection.isTextField ||
      data.flagsCollection.isChecked != CheckedState.none ||
      data.flagsCollection.isToggled != Tristate.none;
  final hidden = data.flagsCollection.isHidden;
  final named = _hasName(data);
  if (interactive &&
      !hidden &&
      !named &&
      !ancestorNamed &&
      !_namedBelow(node) &&
      !node.isMergedIntoParent) {
    out.add('$path > #${node.id} ${node.rect} actions=${data.actions}');
  }
  node.visitChildren((child) {
    out.addAll(_nameless(
      child,
      '$path/${data.label.split('\n').first}',
      ancestorNamed: ancestorNamed || named,
    ));
    return true;
  });
  return out;
}

Future<void> _scan(
  WidgetTester tester,
  String location, {
  required TfPlatformKind platform,
  bool empty = false,
}) async {
  final handle = tester.ensureSemantics();
  final router = buildAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  final app = await pumpApp(
    tester,
    router: router,
    platform: platform,
    size: platform == TfPlatformKind.android
        ? const Size(412, 915)
        : const Size(1280, 800),
    seed: empty
        ? null
        : (s) async {
            final w = await s.world();
            await s.subtask(w.tasks['today']!, 'Draft the announcement');
            await s.series('Water the plants');
          },
  );
  await tester.pump();
  await app.settle();
  await tester.pumpAndSettle();
  final root = tester
      .binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!;
  expect(_namedBelow(root), isTrue, reason: 'semantics tree is empty');
  final bad = _nameless(root, '');
  expect(bad, isEmpty,
      reason: '$location (${platform.name}) has nameless '
          'controls:\n${bad.join('\n')}');
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
  handle.dispose();
}

void main() {
  setUp(() => PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'app.taskflow',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
      ));

  const locations = [
    '/today',
    '/tasks',
    '/inbox',
    '/projects',
    '/areas',
    '/tags',
    '/recurrence',
    '/settings',
    '/settings/data-backup',
  ];
  for (final platform in TfPlatformKind.values) {
    for (final loc in locations) {
      testWidgets('$loc has no nameless controls (${platform.name})',
          (tester) async {
        await _scan(tester, loc, platform: platform);
      });
    }
  }

  testWidgets('empty states have no nameless controls', (tester) async {
    for (final loc in ['/tasks', '/inbox', '/projects', '/areas', '/tags']) {
      await _scan(tester, loc, platform: TfPlatformKind.desktop, empty: true);
    }
  });
}
