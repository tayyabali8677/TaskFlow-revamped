import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  testWidgets('TfTheme.light wires the light TfColorSet', (tester) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: TfTheme.light(),
        home: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(TfColorSet.of(capturedContext), TfColorSet.light);
    expect(
      Theme.of(capturedContext).scaffoldBackgroundColor,
      TfColorSet.light.background,
    );
  });

  testWidgets('TfTheme.dark wires the dark TfColorSet', (tester) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: TfTheme.dark(),
        home: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(TfColorSet.of(capturedContext), TfColorSet.dark);
  });

  test('display heading uses Tinos at 48/400, per TOKENS.md section 7', () {
    final theme = TfTheme.light();
    final style = theme.textTheme.displayLarge!;
    expect(style.fontFamily, 'Tinos');
    expect(style.fontSize, 48);
    expect(style.fontWeight, FontWeight.w400);
  });

  test('labels use Inter 500 and set the variable wght axis to match', () {
    final style = TfTheme.light().textTheme.labelMedium!;
    expect(style.fontWeight, FontWeight.w500);
    expect(style.fontVariations, [const FontVariation.weight(500)]);
  });

  test('body text uses Inter at 16/400, per TOKENS.md section 7', () {
    final theme = TfTheme.light();
    final style = theme.textTheme.bodyLarge!;
    expect(style.fontFamily, 'Inter');
    expect(style.fontSize, 16);
    expect(style.fontWeight, FontWeight.w400);
  });

  for (final entry in {
    'light': TfTheme.light(),
    'dark': TfTheme.dark(),
  }.entries) {
    test(
      'every one of the 15 Material text slots is defined (${entry.key})',
      () {
        final t = entry.value.textTheme;
        final slots = {
          'displayLarge': t.displayLarge,
          'displayMedium': t.displayMedium,
          'displaySmall': t.displaySmall,
          'headlineLarge': t.headlineLarge,
          'headlineMedium': t.headlineMedium,
          'headlineSmall': t.headlineSmall,
          'titleLarge': t.titleLarge,
          'titleMedium': t.titleMedium,
          'titleSmall': t.titleSmall,
          'bodyLarge': t.bodyLarge,
          'bodyMedium': t.bodyMedium,
          'bodySmall': t.bodySmall,
          'labelLarge': t.labelLarge,
          'labelMedium': t.labelMedium,
          'labelSmall': t.labelSmall,
        };
        for (final MapEntry(:key, :value) in slots.entries) {
          expect(value, isNotNull, reason: key);
          expect(['Inter', 'Tinos'], contains(value!.fontFamily), reason: key);
          expect(value.color, isNotNull, reason: key);
          expect(value.fontSize, isNotNull, reason: key);
          expect(value.height, isNotNull, reason: key);
          expect(
            [FontWeight.w400, FontWeight.w500],
            contains(value.fontWeight),
            reason: key,
          );
        }
      },
    );
  }
}
