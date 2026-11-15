/// P11 smoke: every palette, light and dark, builds a ThemeData and draws two
/// representative screens with no exception: the Appearance picker (all eight
/// themes) and the real app on Today (a list screen, with the desktop
/// sidebar). Also P11-T06: the sidebar shows the palette's own rail and the
/// wordmark is set in the palette's heading font.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/theme/appearance.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/theme_providers.dart';
import 'package:taskflow/src/features/settings/appearance/appearance_screen.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/appearance_providers_test.dart' show FlakyStore;
import '../../../support/pump_app.dart';

void main() {
  test('a ThemeData builds for every palette, light and dark', () {
    for (final p in TfPalettes.all) {
      for (final b in [Brightness.light, Brightness.dark]) {
        final theme = appearanceTheme(b, defaultAccentId, palette: p);
        final colors = theme.extension<TfColors>()!.set;
        expect(colors, same(p.colorsFor(b)), reason: '${p.id} ${b.name}');
        expect(theme.brightness, b);
        expect(theme.textTheme.bodyLarge!.fontFamily, p.fonts.body);
        expect(theme.textTheme.displayLarge!.fontFamily, p.fonts.heading);
      }
    }
  });

  for (final p in TfPalettes.all) {
    for (final b in [Brightness.light, Brightness.dark]) {
      final name = '${p.id} ${b.name}';

      testWidgets('$name: the Appearance picker draws all eight themes',
          (tester) async {
        final theme = appearanceTheme(b, defaultAccentId, palette: p)
            .copyWith(platform: TargetPlatform.windows);
        await pumpApp(
          tester,
          size: const Size(1280, 3200),
          brightness: b,
          overrides: [
            preferenceStoreProvider
                .overrideWith((ref) => Future.value(FlakyStore())),
            activePaletteProvider.overrideWithValue(p),
          ],
          home: Theme(data: theme, child: const AppearanceScreen()),
        );
        expect(tester.takeException(), isNull, reason: name);
        for (final each in TfPalettes.all) {
          expect(find.text(each.name), findsOneWidget, reason: each.id);
        }
        expect(
            Theme.of(tester.element(find.byType(AppearanceScreen))).brightness,
            b);
      });

      testWidgets('$name: Today and the sidebar draw in the palette',
          (tester) async {
        final app = await pumpApp(
          tester,
          useApp: true,
          brightness: b,
          seed: (s) async => s.world(),
          overrides: [activePaletteProvider.overrideWithValue(p)],
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: name);
        expect(app.container.read(activePaletteProvider), p);

        final context = tester.element(find.byType(Scaffold).first);
        final theme = Theme.of(context);
        expect(theme.brightness, b);
        expect(theme.scaffoldBackgroundColor, p.colorsFor(b).background);

        // P11-T06: the rail is the palette's own, and the wordmark ("TaskFlow")
        // uses the heading font and the palette's wordmark colour.
        final rail = p.colorsFor(b).sidebar;
        final railFill = tester
            .widgetList<DecoratedBox>(
              find.byType(DecoratedBox),
            )
            .any((d) =>
                d.decoration is BoxDecoration &&
                (d.decoration as BoxDecoration).color == rail.background);
        expect(railFill, isTrue, reason: '$name rail background');
        final wordmark = tester.widget<Text>(find.text('TaskFlow').first);
        expect(wordmark.style!.fontFamily, p.fonts.heading, reason: name);
        expect(wordmark.style!.color, rail.wordmark, reason: name);
      });
    }
  }
}
