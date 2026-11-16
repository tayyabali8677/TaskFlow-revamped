// P16-L3: Android predictive back. The back gesture drives the page
// transition, can be cancelled, and never moves a route that blocks back.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

/// Sends a platform back-gesture message, as the Android embedding does, and
/// returns what the framework answered (true when a route took the gesture).
Future<bool?> _send(
  String method, [
  double progress = 0,
  bool button = false,
]) async {
  const codec = StandardMethodCodec();
  final message = codec.encodeMethodCall(
    MethodCall(method, <String, dynamic>{
      'touchOffset': button ? null : <double>[progress * 100 + 5, 300.0],
      'progress': progress,
      'swipeEdge': 0,
    }),
  );
  bool? result;
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage('flutter/backgesture', message, (data) {
    if (data != null) result = codec.decodeEnvelope(data) as bool?;
  });
  return result;
}

/// A home page that pushes a second page; [blocks] makes the second page
/// refuse to pop (a discard-confirm route).
Future<NavigatorState> _pump(
  WidgetTester tester, {
  bool blocks = false,
  bool reduced = false,
}) async {
  final nav = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: nav,
      theme: TfTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: const Scaffold(body: Text('home')),
    ),
  );
  unawaited(
    nav.currentState!.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PopScope(
          canPop: !blocks,
          child: const Scaffold(body: Text('second')),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('second'), findsOneWidget);
  return nav.currentState!;
}

void unawaited(Future<void> f) {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the Android theme uses the gesture-driven builder, the rest do not',
    () {
      final b = TfTheme.light().pageTransitionsTheme.builders;
      expect(b[TargetPlatform.android], isA<TfAndroidPageTransitionsBuilder>());
      for (final p in TargetPlatform.values.where(
        (p) => p != TargetPlatform.android,
      )) {
        expect(
          b[p],
          isNot(isA<TfAndroidPageTransitionsBuilder>()),
          reason: '$p',
        );
        expect(b[p], isA<TfPageTransitionsBuilder>(), reason: '$p');
      }
    },
  );

  testWidgets('the gesture drives the page, a commit pops it', (tester) async {
    await _pump(tester);
    expect(await _send('startBackGesture'), isTrue);
    await tester.pump();
    final secondRoute = ModalRoute.of(tester.element(find.text('second')))!;
    expect(secondRoute.animation!.value, closeTo(1, 0.01));
    await _send('updateBackGestureProgress', 0.5);
    await tester.pump();
    expect(
      secondRoute.animation!.value,
      closeTo(0.5, 0.01),
      reason: 'the page follows the finger',
    );
    // It shrinks while dragged: the scale is below 1.
    final scale = tester.widget<Transform>(
      find
          .descendant(
            of: find.byType(TfBackGestureBridge).last,
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(scale.transform.storage[0], lessThan(1));
    await _send('commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a cancelled gesture leaves the page where it was', (
    tester,
  ) async {
    await _pump(tester);
    expect(await _send('startBackGesture'), isTrue);
    await _send('updateBackGestureProgress', 0.4);
    await tester.pump();
    await _send('cancelBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
    final route = ModalRoute.of(tester.element(find.text('second')))!;
    expect(route.animation!.value, 1);
    expect(route.navigator!.userGestureInProgress, isFalse);
  });

  testWidgets('a route that blocks back is not dragged', (tester) async {
    await _pump(tester, blocks: true);
    expect(await _send('startBackGesture'), isFalse);
    await _send('updateBackGestureProgress', 0.5);
    await _send('commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget, reason: 'PopScope still wins');
  });

  testWidgets('a back button press is not a gesture', (tester) async {
    await _pump(tester);
    expect(await _send('startBackGesture', 0, true), isFalse);
  });

  testWidgets('reduced motion: no scale, a fade that follows the finger', (
    tester,
  ) async {
    await _pump(tester, reduced: true);
    expect(await _send('startBackGesture'), isTrue);
    await _send('updateBackGestureProgress', 0.6);
    await tester.pump();
    final bridge = find.byType(TfBackGestureBridge).last;
    final fade = tester.widget<Opacity>(
      find.descendant(of: bridge, matching: find.byType(Opacity)).first,
    );
    expect(fade.opacity, closeTo(0.5 + 0.5 * 0.4, 0.02));
    for (final t in tester.widgetList<Transform>(
      find.descendant(of: bridge, matching: find.byType(Transform)),
    )) {
      expect(t.transform.storage[0], isNot(closeTo(0.95, 0.04)),
          reason: 'no drag scale under reduced motion');
    }
    await _send('cancelBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
    await _send('startBackGesture');
    await _send('commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
  });

  group('drawer pages (CustomTransitionPage bodies)', () {
    Future<void> pumpDrawer(WidgetTester tester, {bool blocks = false}) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          theme: TfTheme.light(),
          home: const Scaffold(body: Text('home')),
        ),
      );
      unawaited(
        nav.currentState!.push<void>(
          PageRouteBuilder<void>(
            opaque: false,
            pageBuilder: (_, __, ___) => PopScope(
              canPop: !blocks,
              child: const Scaffold(body: Text('drawer')),
            ),
            transitionsBuilder: (context, animation, _, child) =>
                TfPageTransition.drawerWithBackGesture(
              context,
              animation,
              child,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('follows the finger and a commit closes it', (tester) async {
      await pumpDrawer(tester);
      expect(await _send('startBackGesture'), isTrue);
      await _send('updateBackGestureProgress', 0.5);
      await tester.pump();
      final route = ModalRoute.of(tester.element(find.text('drawer')))!;
      expect(route.animation!.value, closeTo(0.5, 0.01));
      await _send('commitBackGesture');
      await tester.pumpAndSettle();
      expect(find.text('drawer'), findsNothing);
    });

    testWidgets('a drawer that blocks back is not dragged', (tester) async {
      await pumpDrawer(tester, blocks: true);
      expect(await _send('startBackGesture'), isFalse);
      expect(find.text('drawer'), findsOneWidget);
    });
  });
}
