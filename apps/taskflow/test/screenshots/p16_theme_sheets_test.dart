@Tags(['screenshot'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:tf_ui/tf_ui.dart';

import '../theme/new_screens_theme_matrix_test.dart'
    show newScreenOverrides, newScreenSteps, seedNewScreens;
import '../theme/theme_matrix_support.dart';

/// P16-L5: the theme screenshot sets. Not a check: it renders the screens of
/// the P12, P13 and P15 theme matrix (seeded data, real fonts, 2 November
/// 2026) in every palette, light and dark, on a phone and on a desktop
/// window, as one PNG per screen. `tool/make_theme_sheets.py` then lays them
/// out as contact sheets in `docs/screenshots/p16/`. Run from apps/taskflow:
///
///   P16_SHOT_DIR=/some/scratch/dir \
///     flutter test --tags screenshot --update-goldens \
///     test/screenshots/p16_theme_sheets_test.dart
///
/// `P16_ONLY=hero` limits the run to one palette id. Without
/// `--update-goldens` and `P16_SHOT_DIR` every test skips itself, so the
/// default run never writes anything.

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
    );
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  const fonts = '../../packages/tf_ui/fonts';
  const single = {
    'Inter': 'Inter.ttf',
    'Newsreader': 'Newsreader.ttf',
    'Figtree': 'Figtree.ttf',
    'Fraunces': 'Fraunces.ttf',
    'InstrumentSans': 'InstrumentSans.ttf',
    'Sora': 'Sora.ttf',
    'BigShouldersDisplay': 'BigShouldersDisplay.ttf',
    'TfSymbols': 'TfSymbols.ttf',
  };
  for (final prefix in ['', 'packages/tf_ui/']) {
    for (final e in single.entries) {
      await _loadFont('$prefix${e.key}', ['$fonts/${e.value}']);
    }
    await _loadFont(
      '${prefix}Tinos',
      ['$fonts/Tinos-Regular.ttf', '$fonts/Tinos-Bold.ttf'],
    );
    await _loadFont(
      '${prefix}NotoNaskhArabic',
      [
        '$fonts/NotoNaskhArabic-Regular.ttf',
        '$fonts/NotoNaskhArabic-Bold.ttf',
      ],
    );
  }
  final config = File('.dart_tool/package_config.json').readAsStringSync();
  final match = RegExp(
    r'"name": "material_symbols_icons",\s*"rootUri": "([^"]+)"',
  ).firstMatch(config)!;
  final root = Uri.parse(match.group(1)!).toFilePath();
  final symbols = '$root/lib/fonts/MaterialSymbolsOutlined.ttf';
  await _loadFont('MaterialSymbolsOutlined', [symbols]);
  await _loadFont('packages/material_symbols_icons/MaterialSymbolsOutlined', [
    symbols,
  ]);
}

/// The sheet order (the same as docs/screenshots/p14).
const _order = [
  'blocker settings',
  'daily note',
  'finance trends',
  'guided tour',
  'logbook',
  'onboarding look step',
  'saved views sheet',
  'schedule',
  'statements',
  'today balanced, backup notice',
  'today full',
  'update check on About',
  'voice settings',
  'year heatmap',
];

String _slug(String name) => name
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'-$'), '');

Future<void> _shoot(
  WidgetTester tester,
  String path,
  double ratio,
) async {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(
      Offset.zero & view.size,
      pixelRatio: ratio,
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  final out = Platform.environment['P16_SHOT_DIR'];
  final only = Platform.environment['P16_ONLY'];
  final skip = !autoUpdateGoldenFiles || out == null
      ? 'screenshot tool: pass --update-goldens and P16_SHOT_DIR'
      : null;

  setUpAll(() async {
    if (skip == null) await _loadFonts();
  });

  const forms = {
    'phone': (
      size: Size(390, 844),
      ratio: 0.5,
      platform: TfPlatformKind.android,
    ),
    'desktop': (
      size: Size(1280, 800),
      ratio: 0.42,
      platform: TfPlatformKind.desktop,
    ),
  };

  for (final p in TfPalettes.all) {
    if (only != null && only != p.id) continue;
    for (final b in Brightness.values) {
      for (final f in forms.entries) {
        testWidgets(
          '${p.id} ${b.name} ${f.key}',
          (tester) async {
            final dir = '$out/${p.id}-${b.name}-${f.key}';
            final steps = [
              for (final n in _order)
                newScreenSteps.firstWhere((s) => s.name == n),
            ];
            await runThemeMatrix(
              tester,
              palette: p,
              brightness: b,
              size: f.value.size,
              textScale: 1,
              platform: f.value.platform,
              steps: steps,
              seed: seedNewScreens,
              overrides: newScreenOverrides,
              checks: false,
              afterOpen: (step, run) async {
                final i = _order.indexOf(step.name);
                final name =
                    '${i.toString().padLeft(2, '0')}-${_slug(step.name)}';
                await _shoot(tester, '$dir/$name.png', f.value.ratio);
              },
            );
          },
          skip: skip != null,
          timeout: const Timeout(Duration(minutes: 8)),
        );
      }
    }
  }
}
