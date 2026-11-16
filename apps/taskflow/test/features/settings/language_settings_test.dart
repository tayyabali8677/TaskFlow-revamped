/// S-84 language and number format (P9-T03): the selector lists the languages
/// that have an ARB, a choice applies live in the real app (text, direction,
/// typography), it is stored, the system default resolves on a cold start, and
/// figures and sorting follow the language and the Number format choice.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/locale_providers.dart';
import 'package:taskflow/src/features/finance/currency_context.dart';
import 'package:taskflow/src/features/student/student_model.dart';
import 'package:taskflow/src/l10n/format_scope.dart';
import 'package:taskflow/src/l10n/locale_support.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/appearance_providers_test.dart' show FlakyStore;
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Future<AppHarness> _app(
  WidgetTester tester,
  FlakyStore store, {
  List<Locale> system = const [Locale('en', 'US')],
  Future<void> Function(Seeder seed)? seed,
}) async {
  tester.platformDispatcher.localesTestValue = system;
  final h = await pumpApp(
    tester,
    useApp: true,
    seed: seed,
    size: const Size(1280, 1600),
    overrides: [
      preferenceStoreProvider.overrideWith((ref) async => store),
      systemLocalesProvider.overrideWithValue(system),
    ],
  );
  h.container.read(appRouterProvider).go('/settings/$appearancePath');
  await _settle(tester, h);
  // The page is a lazy list and the theme cards come first: scroll down.
  await _reveal(tester, find.byKey(const ValueKey('language-select')));
  return h;
}

/// Scrolls the page until [target] is built, then onto the screen.
Future<void> _reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('appearance-screen')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(target);
}

Future<void> _settle(WidgetTester tester, AppHarness h) async {
  for (var i = 0; i < 3; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
}

Future<void> _choose(WidgetTester tester, AppHarness h, String label) async {
  final select = find.byKey(const ValueKey('language-select'));
  await _reveal(tester, select);
  await tester.pump();
  await tester.tap(select);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await _settle(tester, h);
}

TextDirection _direction(WidgetTester tester) => Directionality.of(
      tester.element(find.byKey(const ValueKey('appearance-screen'))),
    );

Locale _locale(WidgetTester tester) => Localizations.localeOf(
      tester.element(find.byKey(const ValueKey('appearance-screen'))),
    );

void main() {
  setUp(() => testLocale = null);

  testWidgets('the selector lists the system default and every ARB language',
      (tester) async {
    final h = await _app(tester, FlakyStore());
    final select = find.byKey(const ValueKey('language-select'));
    await _reveal(tester, select);
    await tester.pump();
    await tester.tap(select);
    await tester.pumpAndSettle();

    final expected = [
      'Follow the system (English)',
      for (final l in selectableLocales()) l.nativeName,
    ];
    expect(
      selectableLocales().map((l) => l.locale.languageCode).toSet(),
      AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet(),
    );
    for (final label in expected) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    // Native names are shown as written, whatever the current language.
    for (final native in ['English', 'اردو', '简体中文', 'العربية', 'Español']) {
      expect(find.text(native), findsWidgets, reason: native);
    }
    expect(h.container.read(languageProvider).followsSystem, isTrue);
  });

  testWidgets('a choice changes the language and direction live and is stored',
      (tester) async {
    final store = FlakyStore();
    final h = await _app(tester, store);
    expect(_locale(tester), const Locale('en'));
    expect(_direction(tester), TextDirection.ltr);
    expect(find.text('App language'), findsOneWidget);

    // Urdu: right to left, its own words, no restart.
    await _choose(tester, h, 'اردو');
    expect(_locale(tester), const Locale('ur'));
    expect(_direction(tester), TextDirection.rtl);
    expect(find.text('ایپ کی زبان'), findsOneWidget);
    expect(store.values[LanguageKeys.language], 'ur');

    // Chinese: Simplified, left to right.
    await _choose(tester, h, '简体中文');
    expect(_locale(tester), chineseSimplified);
    expect(_direction(tester), TextDirection.ltr);
    expect(find.text('应用语言'), findsOneWidget);
    expect(store.values[LanguageKeys.language], 'zh-Hans');

    // Arabic flips again.
    await _choose(tester, h, 'العربية');
    expect(_locale(tester), const Locale('ar'));
    expect(_direction(tester), TextDirection.rtl);
    expect(find.text('لغة التطبيق'), findsOneWidget);

    // Spanish and back to English.
    await _choose(tester, h, 'Español');
    expect(_direction(tester), TextDirection.ltr);
    expect(find.text('Idioma de la aplicación'), findsOneWidget);
    await _choose(tester, h, 'English');
    expect(find.text('App language'), findsOneWidget);
    expect(store.values[LanguageKeys.language], 'en');
  });

  testWidgets('following the system again forgets the stored choice',
      (tester) async {
    final store = FlakyStore()..values[LanguageKeys.language] = 'es';
    final h = await _app(tester, store, system: const [Locale('ar', 'EG')]);
    // The stored Spanish wins over the Arabic device.
    expect(_locale(tester), const Locale('es'));

    await _choose(tester, h, 'Seguir el sistema (العربية)');
    expect(_locale(tester), const Locale('ar'));
    expect(_direction(tester), TextDirection.rtl);
    expect(store.values.containsKey(LanguageKeys.language), isFalse);
  });

  testWidgets('a cold start follows the system: zh_CN is Chinese',
      (tester) async {
    await _app(tester, FlakyStore(), system: const [Locale('zh', 'CN')]);
    expect(_locale(tester), chineseSimplified);
    expect(find.text('应用语言'), findsOneWidget);
  });

  testWidgets('a cold start with an unknown device language is English',
      (tester) async {
    await _app(tester, FlakyStore(), system: const [Locale('fr', 'FR')]);
    expect(_locale(tester), const Locale('en'));
    expect(find.text('App language'), findsOneWidget);
  });

  testWidgets('the stored language is applied on start', (tester) async {
    final store = FlakyStore()..values[LanguageKeys.language] = 'ur';
    await _app(tester, store);
    expect(_locale(tester), const Locale('ur'));
    expect(_direction(tester), TextDirection.rtl);
  });

  testWidgets('the number-format choice applies to money, figures and grades',
      (tester) async {
    final store = FlakyStore()
      ..values[LanguageKeys.language] = 'ar'
      ..values[LanguageKeys.digits] = 'native';
    final h = await _app(tester, store);

    final context =
        tester.element(find.byKey(const ValueKey('appearance-screen')));
    final format = TfFormatScope.of(context);
    expect(format.nativeDigits, isTrue);
    expect(format.formatInt(1234), '١٬٢٣٤');
    expect(
      moneyLabel(const Money(125000, Currency.usd), format: format),
      contains('١٬٢٥٠٫٠٠'),
    );
    expect(formatGradePoints(36400, format: format), '٣٫٦٤');
    expect(formatPercentBp(8750, format: format), '٨٧٫٥%');

    // Back to Western digits.
    final select = find.byKey(const ValueKey('number-format-select'));
    await _reveal(tester, select);
    await tester.pump();
    await tester.tap(select);
    await tester.pumpAndSettle();
    await tester.tap(find.text('الأرقام الغربية (1,234.56)').last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await _settle(tester, h);
    expect(store.values[LanguageKeys.digits], 'western');
    final after = TfFormatScope.of(
      tester.element(find.byKey(const ValueKey('appearance-screen'))),
    );
    expect(after.formatInt(1234), '1,234');
  });

  testWidgets('MoneyText follows the scope; plain English is unchanged',
      (tester) async {
    const money = Money(125000, Currency.usd);
    Future<String> shown(TfLocaleFormat? format) async {
      await tester.pumpWidget(
        MaterialApp(
          home: format == null
              ? const MoneyText(money)
              : TfFormatScope(format: format, child: const MoneyText(money)),
        ),
      );
      return tester.widget<Text>(find.byType(Text)).data!;
    }

    expect(await shown(null), money.format());
    expect(await shown(TfLocaleFormat('en')), money.format());
    expect(await shown(TfLocaleFormat('es')),
        TfLocaleFormat('es').formatMoney(money));
    expect(
      await shown(TfLocaleFormat('ur', nativeDigits: true)),
      TfLocaleFormat('ur', nativeDigits: true).formatMoney(money),
    );
  });

  testWidgets('by-title sorts follow the language', (tester) async {
    final h = await _app(
      tester,
      FlakyStore(),
      seed: (seed) async {
        for (final t in ['oso', 'ñu', 'nube', 'zorro']) {
          await seed.task(t);
        }
      },
    );
    Future<List<String>> titles() async {
      final sub = h.tasks
          .watchSmartView(
            SmartView.all,
            today: testToday,
            sort: const TaskSort(TaskSortField.title),
          )
          .listen((_) {});
      final rows = await h.tasks
          .watchSmartView(
            SmartView.all,
            today: testToday,
            sort: const TaskSort(TaskSortField.title),
          )
          .first;
      await sub.cancel();
      // Let drift's stream bookkeeping finish before the database closes.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      return [for (final r in rows) r.title];
    }

    // Spanish: n-tilde is a letter of its own between n and o.
    await h.container
        .read(languageProvider.notifier)
        .setLocale(const Locale('es'));
    await _settle(tester, h);
    expect(await tester.runAsync(titles), ['nube', 'ñu', 'oso', 'zorro']);
  });
}
