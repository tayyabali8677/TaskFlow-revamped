import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

/// Sets the test window to [size] at 1x and restores it afterwards.
void setView(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// The two window sizes every overlay is checked at.
const Map<String, Size> tfViews = {
  'phone 360x640': Size(360, 640),
  'desktop 1280x800': Size(1280, 800),
};

/// A page with one trigger button. [onOpen] runs on activation with a context
/// below the navigator, so it can call any `showTf...` function.
final class TriggerHost extends StatelessWidget {
  const TriggerHost({
    required this.onOpen,
    this.label = 'Open',
    this.extra,
    super.key,
  });

  final Future<void> Function(BuildContext context) onOpen;
  final String label;
  final Widget? extra;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Builder(
            builder: (context) => TfButton.secondary(
              label: label,
              onPressed: () => onOpen(context),
            ),
          ),
          if (extra != null) extra!,
        ],
      );
}

/// The focus node of the nth [TfButton] on screen.
FocusNode buttonFocus(WidgetTester tester, {int index = 0}) =>
    tester.state<TfButtonState>(find.byType(TfButton).at(index)).focusNode;

/// Focuses the first button, then activates it from the keyboard, as a
/// keyboard user opening an overlay would.
Future<void> openFromKeyboard(WidgetTester tester) async {
  buttonFocus(tester).requestFocus();
  await tester.pump();
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pumpAndSettle();
}

/// The label of the [TfButton] that holds primary focus. Null when focus is
/// elsewhere.
String? focusedButtonLabel() {
  final ctx = FocusManager.instance.primaryFocus?.context;
  if (ctx == null) return null;
  String? label;
  ctx.visitAncestorElements((e) {
    final w = e.widget;
    if (w is TfButton) {
      label = w.label;
      return false;
    }
    return true;
  });
  return label;
}

/// Pops the topmost route the way Android's back button does.
Future<void> androidBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}
