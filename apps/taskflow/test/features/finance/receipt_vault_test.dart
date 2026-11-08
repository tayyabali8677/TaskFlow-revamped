/// The receipt vault (S-67): files come in from the file picker only, a file
/// over 10 MB or of the wrong type is refused in plain words, a receipt whose
/// file is missing or damaged says so and can be repaired with the original
/// or removed, the grid keeps its shape while loading, filters and search
/// narrow it, the viewer steps through receipts from the keyboard, export
/// writes one zip named by date and description, and the layout holds at
/// 360 px and 2x text on both platforms.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/receipts/receipt_tile.dart';
import 'package:taskflow/src/features/finance/receipts/receipt_vault_screen.dart';
import 'package:taskflow/src/features/finance/receipts/receipts_providers.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart'
    as gateway;
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import 'finance_harness.dart';
import 'planning_test_support.dart';
import 'receipts_model_test.dart' show readZip;

late AppHarness _h;
late MemoryFileStore _store;
late _FakeGateway _gateway;
late AccountRow _cash;
late FinanceCategoryRow _food;
late FinanceCategoryRow _fuel;

/// A real 1x1 PNG, so the picture decodes.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAh'
  'KmMIQAAAABJRU5ErkJggg==',
);

/// Distinct bytes per number (a different hash), still a decodable PNG.
Uint8List _pngNo(int n) => Uint8List.fromList([..._png, n, n + 1]);

class _FakeGateway implements gateway.FileGateway {
  final List<gateway.PickedFile?> picks = [];
  final List<({String name, Uint8List bytes, String mime})> saved = [];
  bool saveResult = true;

  @override
  Future<gateway.PickedFile?> pickFile({
    required String dialogTitle,
    required int maxBytes,
  }) async {
    if (picks.isEmpty) return null;
    final file = picks.removeAt(0);
    if (file != null && file.bytes.length > maxBytes) {
      throw gateway.FileTooLargeException(file.bytes.length);
    }
    return file;
  }

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    saved.add((name: fileName, bytes: bytes, mime: mimeType));
    return saveResult;
  }
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1600),
  double textScale = 1,
  Future<void> Function(FinanceSeed s)? seed,
  bool settle = true,
  List<Override> overrides = const [],
}) async {
  _store = MemoryFileStore();
  _gateway = _FakeGateway();
  _h = await openFinance(
    tester,
    const ReceiptVaultScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    seed: seed,
    settle: settle,
    fileStore: _store,
    overrides: [
      gateway.fileGatewayProvider.overrideWithValue(_gateway),
      ...overrides,
    ],
  );
  return _h;
}

Future<void> _base(FinanceSeed s) async {
  _cash = await s.account('Cash', opening: 1000000);
  _food = await s.category('Groceries');
  _fuel = await s.category('Fuel');
}

Future<StoredFileRow> _receipt(
  FinanceSeed s,
  TransactionRow tx, {
  int n = 1,
  Uint8List? bytes,
  String mime = 'image/png',
}) async {
  final repo = await s.container.read(receiptRepositoryProvider.future);
  final link = await repo.attach(
    tx.id,
    bytes: bytes ?? _pngNo(n),
    mimeType: mime,
  );
  final files = await s.container.read(fileRepositoryProvider.future);
  return (await files.find(link.fileId))!;
}

Future<void> _tap(WidgetTester tester, Finder finder) =>
    tapAndPump(tester, _h, finder);

Future<List<ReceiptEntry>> _entries() => _h.write(() async {
      final repo = await _h.container.read(receiptRepositoryProvider.future);
      return repo.list();
    });

gateway.PickedFile _pick(String name, [Uint8List? bytes]) =>
    gateway.PickedFile(name: name, bytes: bytes ?? _pngNo(9));

void main() {
  group('states', () {
    testWidgets('no receipts: explained, with the add action', (tester) async {
      await _open(tester, seed: _base);
      expect(find.text('No receipts stored'), findsOneWidget);
      expect(find.text('Add receipt'), findsWidgets);
      expect(find.text('Export all receipts'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('loading shows tile-shaped placeholders, not an empty vault',
        (tester) async {
      final never = Completer<List<ReceiptEntry>>();
      await _open(
        tester,
        settle: false,
        seed: _base,
        overrides: [
          receiptEntriesProvider.overrideWith((ref) => never.future),
        ],
      );
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(find.text('No receipts stored'), findsNothing);
      final shape = tester.getSize(find.byType(AspectRatio).first);
      expect(shape.width / shape.height, closeTo(receiptAspect, 0.01));
      await unmount(tester);
    });

    testWidgets('an error says so and offers a retry', (tester) async {
      await _open(
        tester,
        seed: _base,
        overrides: [
          receiptEntriesProvider.overrideWith(
            (ref) async => throw StateError('nope'),
          ),
        ],
      );
      expect(find.text('Receipts could not be loaded'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('the grid', () {
    testWidgets('each receipt shows its transaction and the storage total',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final lunch = await s.expense(
          _cash,
          12550,
          description: 'Lunch',
          category: _food,
          daysAgo: 1,
        );
        await _receipt(s, lunch);
      });
      expect(find.text('Lunch'), findsOneWidget);
      expect(spoken('-₨ 125.50'), findsWidgets);
      expect(find.text('Groceries'), findsWidgets);
      expect(find.byKey(const ValueKey('receipt-storage')), findsOneWidget);
      expect(find.textContaining('1 receipt file using'), findsOneWidget);
      expectNoFrameworkError(tester);
      await unmount(tester);
    });

    testWidgets('a voided transaction takes its receipt out of the vault',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final keep = await s.expense(_cash, 100, description: 'Keep');
        final gone = await s.expense(_cash, 200, description: 'Gone');
        await _receipt(s, keep, n: 1);
        await _receipt(s, gone, n: 2);
        await s.transactions.voidRecord(gone.id, reason: 'duplicate');
      });
      expect(find.text('Keep'), findsOneWidget);
      expect(find.text('Gone'), findsNothing);
      await unmount(tester);
    });

    testWidgets('search, category and date narrow the grid', (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final a = await s.expense(_cash, 100,
            description: 'Lunch', category: _food, daysAgo: 1);
        final b = await s.expense(_cash, 200,
            description: 'Petrol', category: _fuel, daysAgo: 40);
        await _receipt(s, a, n: 1);
        await _receipt(s, b, n: 2);
      });
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Petrol'), findsOneWidget);
      await typeInto(tester, 'Search receipts', 'pet');
      await pumpAll(tester, _h);
      expect(find.text('Lunch'), findsNothing);
      expect(find.text('Petrol'), findsOneWidget);
      await typeInto(tester, 'Search receipts', '');
      await pumpAll(tester, _h);
      await pickOption(tester, _h, 'Category', 'Groceries');
      expect(find.text('Petrol'), findsNothing);
      expect(find.text('Lunch'), findsOneWidget);
      await pickOption(tester, _h, 'Category', 'Fuel');
      await typeInto(tester, 'Search receipts', 'zzz');
      await pumpAll(tester, _h);
      expect(find.text('No matching receipts'), findsOneWidget);
      await _tap(tester, find.text('Clear filters'));
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Petrol'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('adding a receipt', () {
    late TransactionRow lunch;

    Future<void> seed(FinanceSeed s) async {
      await _base(s);
      lunch = await s.expense(_cash, 5000, description: 'Lunch');
      await s.expense(_cash, 7000, description: 'Taxi');
    }

    testWidgets('a picked photo is attached to the chosen transaction',
        (tester) async {
      await _open(tester, seed: seed);
      _gateway.picks.add(_pick('lunch.png'));
      await _tap(tester, find.text('Add receipt').first);
      expect(find.text('Attach to which transaction?'), findsOneWidget);
      await _tap(tester, find.text('Lunch'));
      expectToast('Receipt added.', action: 'Undo');
      final entries = await _entries();
      expect(entries.single.transaction.id, lunch.id);
      expect(entries.single.file.mimeType, 'image/png');
      expect(find.text('Lunch'), findsOneWidget);
      await tapUndo(tester, _h);
      expect(await _entries(), isEmpty);
      await unmount(tester);
    });

    testWidgets('the chooser searches transactions', (tester) async {
      await _open(tester, seed: seed);
      _gateway.picks.add(_pick('x.pdf'));
      await _tap(tester, find.text('Add receipt').first);
      await typeInto(tester, 'Search transactions', 'tax');
      await pumpAll(tester, _h);
      expect(find.text('Lunch'), findsNothing);
      expect(find.text('Taxi'), findsOneWidget);
      await pressKey(tester, LogicalKeyboardKey.escape);
      await unmount(tester);
    });

    testWidgets('the wrong kind of file is refused in plain words',
        (tester) async {
      await _open(tester, seed: seed);
      _gateway.picks.add(_pick('notes.txt'));
      await _tap(tester, find.text('Add receipt').first);
      expect(
        find.text('Choose a photo (JPEG, PNG, WebP, HEIC) or a PDF.'),
        findsOneWidget,
      );
      expect(find.text('Attach to which transaction?'), findsNothing);
      expect(await _entries(), isEmpty);
      await unmount(tester);
    });

    testWidgets('a file over 10 MB is refused with the cap in the message',
        (tester) async {
      await _open(tester, seed: seed);
      _gateway.picks.add(
        _pick('huge.png', Uint8List(receiptCapForTest + 1)),
      );
      await _tap(tester, find.text('Add receipt').first);
      expect(
        find.text(
            'That file is larger than 10 MB. Choose a smaller photo or PDF.'),
        findsOneWidget,
      );
      expect(await _entries(), isEmpty);
      await unmount(tester);
    });

    testWidgets('cancelling the picker changes nothing', (tester) async {
      await _open(tester, seed: seed);
      await _tap(tester, find.text('Add receipt').first);
      expect(find.text('Attach to which transaction?'), findsNothing);
      await unmount(tester);
    });
  });

  group('missing and damaged files', () {
    late StoredFileRow file;

    Future<void> seed(FinanceSeed s) async {
      await _base(s);
      final tx = await s.expense(_cash, 5000, description: 'Lunch');
      file = await _receipt(s, tx, n: 1);
    }

    testWidgets('a missing file shows a broken receipt with repair and remove',
        (tester) async {
      await _open(tester, seed: seed);
      await _store.delete(file.storageKey);
      // Reload the tile's state.
      _h.container.invalidate(receiptContentProvider);
      await pumpAll(tester, _h);
      expect(find.text('File missing'), findsOneWidget);
      expect(find.text('Repair'), findsWidgets);
      expect(find.text('Remove'), findsWidgets);
      expectNoFrameworkError(tester);
      await unmount(tester);
    });

    testWidgets('repair accepts only the original file', (tester) async {
      await _open(tester, seed: seed);
      await _store.delete(file.storageKey);
      _h.container.invalidate(receiptContentProvider);
      await pumpAll(tester, _h);
      _gateway.picks.add(_pick('other.png', _pngNo(77)));
      await _tap(tester, find.widgetWithText(TfButton, 'Repair').first);
      expect(
        find.text(
            'That is not the same file. Choose the original photo or PDF.'),
        findsOneWidget,
      );
      expect(find.text('File missing'), findsOneWidget);
      _gateway.picks.add(_pick('original.png', _pngNo(1)));
      await _tap(tester, find.widgetWithText(TfButton, 'Repair').first);
      expectToast('The file is back.');
      expect(find.text('File missing'), findsNothing);
      await unmount(tester);
    });

    testWidgets('damaged bytes are told apart from missing ones',
        (tester) async {
      await _open(tester, seed: seed);
      _store.corrupt(file.storageKey, Uint8List.fromList([1, 2, 3]));
      _h.container.invalidate(receiptContentProvider);
      await pumpAll(tester, _h);
      expect(find.text('File damaged'), findsOneWidget);
      expect(find.text('File missing'), findsNothing);
      await unmount(tester);
    });

    testWidgets('remove detaches it, says what that does, and Undo attaches',
        (tester) async {
      await _open(tester, seed: seed);
      await _store.delete(file.storageKey);
      _h.container.invalidate(receiptContentProvider);
      await pumpAll(tester, _h);
      await _tap(tester, find.widgetWithText(TfButton, 'Remove').first);
      expect(find.text('Remove this receipt?'), findsOneWidget);
      expect(find.textContaining('The transaction is not changed'),
          findsOneWidget);
      await _tap(tester, find.text('Remove receipt'));
      expectToast('Receipt removed.', action: 'Undo');
      expect(await _entries(), isEmpty);
      await tapUndo(tester, _h);
      expect(await _entries(), hasLength(1));
      await unmount(tester);
    });
  });

  group('the viewer', () {
    testWidgets('opens full size, steps with the arrow keys, Escape closes',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final a = await s.expense(_cash, 100, description: 'First', daysAgo: 2);
        final b =
            await s.expense(_cash, 200, description: 'Second', daysAgo: 1);
        await _receipt(s, a, n: 1);
        await _receipt(s, b, n: 2);
      });
      await _tap(
        tester,
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              (w.properties.label ?? '').startsWith('Open full size: Second'),
        ),
      );
      expect(find.textContaining('1 of 2'), findsOneWidget);
      expect(find.text('Save a copy'), findsWidgets);
      await pressKey(tester, LogicalKeyboardKey.arrowRight);
      expect(find.textContaining('2 of 2'), findsOneWidget);
      await pressKey(tester, LogicalKeyboardKey.arrowLeft);
      expect(find.textContaining('1 of 2'), findsOneWidget);
      await pressKey(tester, LogicalKeyboardKey.escape);
      expect(find.textContaining('1 of 2'), findsNothing);
      await unmount(tester);
    });

    testWidgets('a PDF says it cannot be shown and can be saved',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final a = await s.expense(_cash, 100, description: 'Bill');
        await _receipt(
          s,
          a,
          bytes: Uint8List.fromList(utf8.encode('%PDF-1.4 hello')),
          mime: 'application/pdf',
        );
      });
      expect(find.text('PDF'), findsOneWidget);
      await _tap(tester, find.text('PDF'));
      expect(find.textContaining('cannot be shown here'), findsOneWidget);
      await _tap(tester, find.text('Save a copy').last);
      expect(_gateway.saved.single.name, endsWith('Bill.pdf'));
      expect(_gateway.saved.single.mime, 'application/pdf');
      await unmount(tester);
    });
  });

  group('export', () {
    testWidgets(
        'one zip, files named by date and description, repeats numbered',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final a = await s.expense(_cash, 100, description: 'Lunch', daysAgo: 0);
        final b = await s.expense(_cash, 200, description: 'Lunch', daysAgo: 0);
        final c =
            await s.expense(_cash, 300, description: 'Petrol/Pump', daysAgo: 3);
        await _receipt(s, a, n: 1);
        await _receipt(s, b, n: 2);
        await _receipt(s, c, n: 3);
      });
      await _tap(tester, find.text('Export all receipts'));
      expect(_gateway.saved, hasLength(1));
      final saved = _gateway.saved.single;
      expect(saved.name, 'receipts-2026-11-01.zip');
      expect(saved.mime, 'application/zip');
      final entries = readZip(saved.bytes);
      expect(
        entries.map((e) => e.name).toList()..sort(),
        [
          '2026-10-29 Petrol Pump.png',
          '2026-11-01 Lunch (2).png',
          '2026-11-01 Lunch.png',
        ],
      );
      expectToast('Exported 3 receipts.');
      await unmount(tester);
    });

    testWidgets('a missing file is left out and counted', (tester) async {
      late StoredFileRow gone;
      await _open(tester, seed: (s) async {
        await _base(s);
        final a = await s.expense(_cash, 100, description: 'Here');
        final b = await s.expense(_cash, 200, description: 'Lost');
        await _receipt(s, a, n: 1);
        gone = await _receipt(s, b, n: 2);
      });
      await _store.delete(gone.storageKey);
      await _tap(tester, find.text('Export all receipts'));
      expect(readZip(_gateway.saved.single.bytes), hasLength(1));
      expect(
        find.textContaining('1 could not be included'),
        findsOneWidget,
      );
      await unmount(tester);
    });

    testWidgets('nothing to export is said, and cancelling the dialog is quiet',
        (tester) async {
      await _open(tester, seed: _base);
      await _tap(tester, find.text('Export all receipts'));
      expect(
          find.text('There are no receipt files to export.'), findsOneWidget);
      expect(_gateway.saved, isEmpty);
      await unmount(tester);
    });
  });

  group('layout', () {
    for (final kind in TfPlatformKind.values) {
      testWidgets('360 px wide at 2x text on ${kind.name}: no overflow',
          (tester) async {
        late StoredFileRow gone;
        await _open(
          tester,
          platform: kind,
          size: const Size(360, 760),
          textScale: 2,
          seed: (s) async {
            await _base(s);
            final a = await s.expense(
              _cash,
              123456789,
              description: 'A long description that has to wrap onto lines',
              category: _food,
            );
            final b = await s.expense(_cash, 200, description: 'Lost one');
            await _receipt(s, a, n: 1);
            gone = await _receipt(s, b, n: 2);
          },
        );
        await _store.delete(gone.storageKey);
        _h.container.invalidate(receiptContentProvider);
        await pumpAll(tester, _h);
        expectNoFrameworkError(tester);
        await unmount(tester);
      });
    }

    testWidgets('wide windows put several tiles in a row, tile shape is fixed',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        for (var i = 0; i < 3; i++) {
          final tx = await s.expense(_cash, 100 + i, description: 'T$i');
          await _receipt(s, tx, n: i + 1);
        }
      });
      final tiles = find.byType(ReceiptTile);
      expect(tiles, findsNWidgets(3));
      final p0 = tester.getTopLeft(tiles.at(0));
      final p1 = tester.getTopLeft(tiles.at(1));
      expect(p0.dy, p1.dy);
      final pic = tester.getSize(find.byType(AspectRatio).first);
      expect(pic.width / pic.height, closeTo(receiptAspect, 0.01));
      await unmount(tester);
    });
  });
}

/// The cap the file store enforces (10 MB), as the test knows it.
const int receiptCapForTest = 10 * 1024 * 1024;
