import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

/// Wraps [child] in a themed app for widget tests.
Widget tfHarness(
  Widget child, {
  Brightness brightness = Brightness.light,
  TargetPlatform platform = TargetPlatform.windows,
  TfDensity density = TfDensity.comfortable,
  double textScale = 1.0,
  bool disableAnimations = false,
  bool center = true,
  bool overlayScope = false,

  /// Reading direction above the navigator, so routes and overlays inherit it.
  TextDirection? direction,
}) {
  final base = brightness == Brightness.dark ? TfTheme.dark() : TfTheme.light();
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: base.copyWith(platform: platform),
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: TfDensityScope(
        density: density,
        child: _directed(
          direction,
          overlayScope ? TfOverlayScope(child: app!) : app!,
        ),
      ),
    ),
    home: Scaffold(body: center ? Center(child: child) : child),
  );
}

Widget _directed(TextDirection? direction, Widget child) => direction == null
    ? child
    : Directionality(textDirection: direction, child: child);

/// The light and dark colour sets, for tests that run in both.
const Map<String, Brightness> tfBrightnesses = {
  'light': Brightness.light,
  'dark': Brightness.dark,
};

/// Hovers [finder] with a real mouse pointer and returns the gesture so the
/// caller can move it away.
Future<TestGesture> hover(WidgetTester tester, Finder finder) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  await tester.pump();
  await gesture.moveTo(tester.getCenter(finder));
  await tester.pump();
  return gesture;
}
