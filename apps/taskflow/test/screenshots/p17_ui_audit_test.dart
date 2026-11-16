@Tags(['screenshot'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:taskflow/src/features/capture/quick_capture.dart';
import 'package:taskflow/src/features/dashboard/dashboard_model.dart';
import 'package:taskflow/src/features/dashboard/today_board_providers.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/search/command_palette.dart';
import 'package:taskflow/src/features/focus/blocker/app_picker.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:taskflow/src/features/tasks/views/saved_views_sheet.dart';
import 'package:taskflow/src/features/tour/tour_controller.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../hardening/hardening_support.dart' show hardeningToday;
import '../hardening/overflow_sweep_support.dart';
import '../support/pump_app.dart';
import '../theme/new_screens_theme_matrix_test.dart' show newScreenOverrides;

/// P17-O: the full-app screenshot audit. Not a check: it renders every route
/// of [sweepRoutes], the Today layouts, the command palette, the task form and
/// quick capture as one PNG each, for the chosen palettes, brightnesses, form
/// factors, data (seeded or empty) and languages. Run from apps/taskflow:
///
///   P17_SHOT_DIR=/some/scratch/dir \
///     flutter test --tags screenshot --update-goldens \
///     test/screenshots/p17_ui_audit_test.dart
///
/// Filters (comma lists): `P17_PALETTES` (default grove), `P17_MODES`
/// (light,dark), `P17_FORMS` (phone,desktop), `P17_DATA` (seeded,empty),
/// `P17_LOCALES` (en; also ur, ar), `P17_ROUTES` (comma list of substrings of a step name),
/// `P17_INSET` (a bottom system inset in logical pixels, for example 48 for
/// three-button navigation; the run is named `...-inset` and
/// `tool/make_audit_sheets.py --inset 48` paints the bar).
/// Without `--update-goldens` and `P17_SHOT_DIR` every test skips itself.
/// `tool/make_audit_sheets.py` lays the output out as contact sheets.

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

List<String> _env(String k, String d) => (Platform.environment[k] ?? d)
    .split(',')
    .where((e) => e.isNotEmpty)
    .toList();

Future<void> _shoot(WidgetTester tester, String path) async {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & view.size);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

String _slug(String name) => name
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'-$'), '');

void main() {
  final out = Platform.environment['P17_SHOT_DIR'];
  final skip = !autoUpdateGoldenFiles || out == null
      ? 'screenshot tool: pass --update-goldens and P17_SHOT_DIR'
      : null;
  final filters = (Platform.environment['P17_ROUTES'] ?? '')
      .split(',')
      .where((e) => e.isNotEmpty)
      .toList();
  bool wanted(String step) =>
      filters.isEmpty || filters.any((f) => step.contains(f));

  setUpAll(() async {
    if (skip == null) await _loadFonts();
  });

  const forms = {
    'phone': (size: Size(360, 800), platform: TfPlatformKind.android),
    'desktop': (size: Size(1280, 800), platform: TfPlatformKind.desktop),
  };
  const locales = {
    'en': Locale('en'),
    'ur': Locale('ur'),
    'ar': Locale('ar'),
  };

  for (final pid in _env('P17_PALETTES', 'grove')) {
    final palette = TfPalettes.byId(pid)!;
    for (final mode in _env('P17_MODES', 'light,dark')) {
      for (final form in _env('P17_FORMS', 'phone,desktop')) {
        for (final data in _env('P17_DATA', 'seeded')) {
          for (final loc in _env('P17_LOCALES', 'en')) {
            final inset =
                double.tryParse(Platform.environment['P17_INSET'] ?? '');
            final name = '$pid-$mode-$form-$data-$loc'
                '${inset == null ? '' : '-inset'}';
            testWidgets(
              name,
              (tester) async {
                PackageInfo.setMockInitialValues(
                  appName: 'TaskFlow',
                  packageName: 'app.taskflow',
                  version: '0.1.0',
                  buildNumber: '1',
                  buildSignature: '',
                );
                final dir = '$out/$name';
                if (inset != null) {
                  tester.view.padding = FakeViewPadding(bottom: inset);
                  tester.view.viewPadding = FakeViewPadding(bottom: inset);
                  addTearDown(tester.view.resetPadding);
                  addTearDown(tester.view.resetViewPadding);
                }
                final f = forms[form]!;
                final ids = SweepIds();
                final router = buildAppRouter(initialLocation: '/today');
                addTearDown(router.dispose);
                final app = await pumpApp(
                  tester,
                  router: router,
                  platform: f.platform,
                  size: f.size,
                  brightness:
                      mode == 'dark' ? Brightness.dark : Brightness.light,
                  palette: palette,
                  locale: locales[loc],
                  now: DateTime(2026, 11, 2, 9),
                  today: hardeningToday,
                  overrides: newScreenOverrides,
                  seed: (s) async {
                    if (data == 'seeded') {
                      final seeded = await seedSweep(s);
                      ids
                        ..task = seeded.task
                        ..project = seeded.project
                        ..area = seeded.area
                        ..habit = seeded.habit
                        ..note = seeded.note
                        ..debt = seeded.debt;
                    }
                    final prefs =
                        await s.container.read(preferenceStoreProvider.future);
                    await prefs.set(
                      onboardingCompletedKey,
                      '2026-10-01T09:00:00.000Z',
                    );
                  },
                );
                Future<void> settle() async {
                  for (var i = 0; i < 3; i++) {
                    await tester.pump();
                    await app.settle();
                  }
                  await tester.pump(const Duration(milliseconds: 400));
                  await tester.pump(const Duration(milliseconds: 400));
                }

                await settle();
                var n = 0;
                Future<void> shot(String step) async {
                  n++;
                  if (!wanted(step)) return;
                  final file = '${n.toString().padLeft(3, '0')}-${_slug(step)}';
                  await _shoot(tester, '$dir/$file.png');
                }

                BuildContext root() =>
                    router.routerDelegate.navigatorKey.currentContext!;

                for (final layout in TodayLayout.values) {
                  if (!wanted('today ${layout.name}')) {
                    n++;
                    continue;
                  }
                  await tester.runAsync(() => app.container
                      .read(todayLayoutProvider.notifier)
                      .set(layout));
                  router.go('/today');
                  await settle();
                  await shot('today ${layout.name}');
                }
                for (final route in sweepRoutes) {
                  if (!wanted(route.name)) {
                    n++;
                    continue;
                  }
                  route.before?.call(app.container);
                  router.go(route.path(ids));
                  await settle();
                  await shot(route.name);
                }
                // Sheets, dialogs and panels over the Tasks list.
                router.go('/tasks');
                await settle();
                final extras = <String, Future<dynamic> Function()>{
                  'command palette': () => showCommandPalette(root()),
                  'new task form': () => showTaskForm(root()),
                  'quick capture': () => showQuickCapture(
                        root(),
                        CaptureRequest(asSheet: form == 'phone'),
                      ),
                  'saved views': () => showSavedViewsSheet(root()),
                  'blocker app picker': () => showBlockerAppPicker(root()),
                  'guided tour': () async {
                    app.container.read(tourControllerProvider.notifier).start();
                  },
                  if (form == 'phone') 'more sheet': () async {},
                  if (form == 'phone') 'select sheet': () async {},
                };
                for (final e in extras.entries) {
                  if (!wanted(e.key)) {
                    n++;
                    continue;
                  }
                  if (e.key == 'more sheet') {
                    await tester.tap(find.text('More').last);
                  } else if (e.key == 'select sheet') {
                    showTaskForm(root()).ignore();
                    await settle();
                    await tester.tap(find.text('Medium').first);
                  } else {
                    e.value().ignore();
                  }
                  await settle();
                  await shot(e.key);
                  if (e.key == 'guided tour') {
                    app.container
                        .read(tourControllerProvider.notifier)
                        .finish();
                  } else {
                    router.routerDelegate.navigatorKey.currentState!.pop();
                    if (e.key == 'select sheet') {
                      await settle();
                      router.routerDelegate.navigatorKey.currentState!.pop();
                    }
                  }
                  await settle();
                }
                await tester.pumpWidget(const SizedBox());
                await tester.pump(const Duration(seconds: 12));
              },
              skip: skip != null,
              timeout: const Timeout(Duration(minutes: 30)),
            );
          }
        }
      }
    }
  }
}
