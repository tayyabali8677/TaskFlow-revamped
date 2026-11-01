import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  testWidgets('normal motion uses the documented durations', (tester) async {
    late TfMotion motion;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          motion = TfMotion.of(context);
          return const SizedBox();
        },
      ),
    );

    expect(motion.reduced, isFalse);
    expect(motion.fast, const Duration(milliseconds: 120));
    expect(motion.base, const Duration(milliseconds: 200));
    expect(motion.slow, const Duration(milliseconds: 280));
    expect(motion.deliberate, const Duration(milliseconds: 400));
    expect(motion.allowsMovement, isTrue);
    expect(motion.celebrate, Curves.easeOutBack);
  });

  testWidgets(
    'reduced motion per section 17.5: fast/base become 0, slow becomes 100ms',
    (tester) async {
      late TfMotion motion;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              motion = TfMotion.of(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(motion.reduced, isTrue);
      expect(motion.fast, Duration.zero);
      expect(motion.base, Duration.zero);
      expect(motion.slow, const Duration(milliseconds: 100));
      expect(motion.deliberate, Duration.zero);
      expect(motion.allowsMovement, isFalse);
      expect(motion.celebrate, Curves.linear);
    },
  );
}
