/// P9-T07 (6, 7): errors reach assistive technology, and nothing a person must
/// act on disappears on a timer. Form errors, inline notices, banners and the
/// export failure are live regions; error toasts announce assertively
/// (tested in tf_ui) and stay until dismissed.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/features/settings/data_backup/shared_widgets.dart';
import 'package:taskflow/src/features/settings/export/export_screen.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/pump_app.dart';

/// True when [finder]'s text is spoken by a live region (the node or one of
/// its ancestors is one).
bool _live(WidgetTester tester, Finder finder) {
  SemanticsNode? node = tester.getSemantics(finder.first);
  while (node != null) {
    if (node.getSemanticsData().flagsCollection.isLiveRegion) return true;
    node = node.parent;
  }
  return false;
}

final class _FailingGateway implements FileGateway {
  @override
  Future<PickedFile?> pickFile({
    required String dialogTitle,
    required int maxBytes,
  }) async =>
      null;

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async =>
      throw StateError('disk full');
}

void main() {
  testWidgets('the error components are live regions', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(
      tester,
      home: ListView(
        children: const [
          TfValidationMessage(
            kind: TfValidationKind.error,
            message: 'Field error text',
          ),
          InlineNotice(isError: true, text: 'Import failed notice'),
          TfBanner(
            kind: TfBannerKind.error,
            message: 'Urgent banner text',
          ),
          TfErrorState.component(
            title: 'Component error title',
            message: 'Component error body',
          ),
        ],
      ),
    );
    await tester.pump();
    for (final text in [
      'Field error text',
      'Import failed notice',
      'Urgent banner text',
      'Component error title',
    ]) {
      expect(_live(tester, find.textContaining(text)), isTrue,
          reason: '"$text" is not announced');
    }
    handle.dispose();
  });

  testWidgets('a form field error is announced', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(
      tester,
      home: const Padding(
        padding: EdgeInsets.all(16),
        child: TfTextField(
          semanticLabel: 'Title',
          errorText: 'Give this task a title.',
        ),
      ),
    );
    await tester.pump();
    expect(_live(tester, find.text('Give this task a title.')), isTrue);
    handle.dispose();
  });

  testWidgets('a failed export is announced, not only shown', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await pumpApp(
      tester,
      home: const ExportScreen(),
      platform: TfPlatformKind.desktop,
      size: const Size(1280, 800),
      seed: (s) async {
        await s.task('Plain task', dueInDays: 1);
      },
      overrides: [
        fileGatewayProvider.overrideWithValue(_FailingGateway()),
      ],
    );
    for (var i = 0; i < 6; i++) {
      await h.settle();
    }
    Future<void> reveal(Finder finder) async {
      final scroll = find.byType(Scrollable).first;
      for (var i = 0; i < 120 && finder.evaluate().isEmpty; i++) {
        await tester.drag(scroll, Offset(0, i < 40 ? -300 : 300));
        await tester.pump();
      }
      expect(finder, findsWidgets, reason: 'never built');
      await tester.ensureVisible(finder.first);
      await tester.pump();
    }

    final button = find.text('Export Tasks');
    await reveal(button);
    await tester.tap(button.first);
    for (var i = 0; i < 8; i++) {
      await h.settle();
    }
    final failed = find.textContaining('did not finish');
    await reveal(failed);
    expect(_live(tester, failed), isTrue,
        reason: 'the export failure is not a live region');
    handle.dispose();
    await h.dispose();
    await tester.pump(const Duration(seconds: 12));
  });
}
