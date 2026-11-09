import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  testWidgets('every destination has a distinct, non-empty label', (
    tester,
  ) async {
    final labels = <TfDestination, String>{};
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            for (final d in TfDestination.values) {
              labels[d] = destinationLabel(context, d);
            }
            return const SizedBox();
          },
        ),
      ),
    );

    expect(labels.keys, TfDestination.values);
    for (final label in labels.values) {
      expect(label.trim(), isNotEmpty);
    }
    expect(labels.values.toSet(), hasLength(TfDestination.values.length));
    expect(labels[TfDestination.today], 'Today');
  });

  testWidgets('context.l10n resolves English strings', (tester) async {
    late String name;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            name = context.l10n.appName;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(name, 'TaskFlow');
    // English first, then the languages whose ARB exists.
    expect(
      AppLocalizations.supportedLocales,
      containsAll(const [
        Locale('en'),
        Locale('ur'),
        Locale('zh'),
        Locale('ar'),
        Locale('es'),
      ]),
    );
  });

  testWidgets('Urdu resolves, reads right to left and keeps product names',
      (tester) async {
    late String today;
    late String app;
    late TextDirection direction;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ur'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            today = context.l10n.destToday;
            app = context.l10n.appName;
            direction = Directionality.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(today, 'آج');
    expect(app, 'TaskFlow');
    expect(direction, TextDirection.rtl);
  });
}
