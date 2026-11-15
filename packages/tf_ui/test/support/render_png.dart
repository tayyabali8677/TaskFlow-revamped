/// Renders a widget to a PNG so it can be looked at (plan convention 10,
/// "self-review against the image").
///
/// Nothing is written unless the environment variable `TF_RENDER_DIR` names a
/// directory (a scratch directory, never the repo): without it [renderPng]
/// pumps the widget and returns null, so the render tests double as smoke
/// tests and CI never produces files.
///
/// Fonts: widget tests draw every glyph as a block unless fonts are loaded, so
/// [loadTfFonts] registers the bundled theme fonts (Inter, Tinos, Newsreader, Figtree, Fraunces,
/// Instrument Sans, Sora, Big Shoulders Display, the symbol subset) and the Material
/// Symbols icon font with `FontLoader`.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import 'harness.dart';

bool _fontsLoaded = false;

/// Registers the fonts the design system uses. Safe to call repeatedly.
///
/// Call it from `setUpAll`, not from inside a test body: loading reads real
/// files and talks to the engine, which never completes under the fake clock
/// `testWidgets` runs in.
Future<void> loadTfFonts() async {
  if (_fontsLoaded) return;
  Future<ByteData> bytes(String path) async {
    final data = await File(path).readAsBytes();
    return ByteData.view(Uint8List.fromList(data).buffer);
  }

  final inter = FontLoader('Inter')..addFont(bytes('fonts/Inter.ttf'));
  await inter.load();
  final tinos = FontLoader('Tinos')
    ..addFont(bytes('fonts/Tinos-Regular.ttf'))
    ..addFont(bytes('fonts/Tinos-Bold.ttf'));
  await tinos.load();
  // P11: the theme fonts and the symbol fallback.
  for (final family in [
    'Newsreader',
    'Figtree',
    'Fraunces',
    'InstrumentSans',
    'Sora',
    'BigShouldersDisplay',
    'TfSymbols',
  ]) {
    final loader = FontLoader(family)..addFont(bytes('fonts/$family.ttf'));
    await loader.load();
  }

  final symbols = await _symbolsFontPath();
  if (symbols != null) {
    // `Symbols.*` icons are the Outlined family (the pubspec of the icon
    // package registers it under both names).
    for (final family in [
      'MaterialSymbolsOutlined',
      'packages/material_symbols_icons/MaterialSymbolsOutlined',
    ]) {
      final loader = FontLoader(family)..addFont(bytes(symbols));
      await loader.load();
    }
  }
  _fontsLoaded = true;
}

/// The icon font inside the pub cache, found through `package_config.json`.
Future<String?> _symbolsFontPath() async {
  final config = File('.dart_tool/package_config.json');
  if (!config.existsSync()) return null;
  final json = jsonDecode(await config.readAsString()) as Map<String, dynamic>;
  for (final p in json['packages'] as List<dynamic>) {
    final pkg = p as Map<String, dynamic>;
    if (pkg['name'] == 'material_symbols_icons') {
      var rootText = pkg['rootUri'] as String;
      // A directory URI needs its trailing slash or resolve() drops the last
      // path segment.
      if (!rootText.endsWith('/')) rootText = '$rootText/';
      final root = Uri.parse(rootText);
      final base =
          root.isAbsolute ? root : Directory('.dart_tool').uri.resolveUri(root);
      final file = File.fromUri(
        base.resolve('lib/fonts/MaterialSymbolsOutlined.ttf'),
      );
      return file.existsSync() ? file.path : null;
    }
  }
  return null;
}

/// The scratch directory renders go to, or null when rendering is off.
Directory? renderDir() {
  final path = Platform.environment['TF_RENDER_DIR'];
  if (path == null || path.isEmpty) return null;
  final dir = Directory(path);
  dir.createSync(recursive: true);
  return dir;
}

/// Pumps [page] in a themed app at [size] and, when `TF_RENDER_DIR` is set,
/// writes `<dir>/<name>-<light|dark>.png`. [interact] runs after the first
/// frame (open a dialog, hover a row) and must leave the tree ready to
/// capture; it must not `pumpAndSettle` anything that loops.
Future<File?> renderPng(
  WidgetTester tester,
  Widget page, {
  required String name,
  Size size = const Size(480, 360),
  Brightness brightness = Brightness.light,
  TargetPlatform platform = TargetPlatform.windows,
  TfDensity density = TfDensity.comfortable,
  double textScale = 1,
  double pixelRatio = 2,
  Future<void> Function(WidgetTester tester)? interact,
}) async {
  assert(_fontsLoaded, 'call loadTfFonts() from setUpAll before rendering');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: tfHarness(
        page,
        brightness: brightness,
        platform: platform,
        density: density,
        textScale: textScale,
        center: false,
        overlayScope: true,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  await interact?.call(tester);

  final dir = renderDir();
  if (dir == null) return null;
  final file = File(
    '${dir.path}/$name-${brightness == Brightness.dark ? 'dark' : 'light'}.png',
  );
  await tester.runAsync(() async {
    final boundary =
        tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
  return file;
}
