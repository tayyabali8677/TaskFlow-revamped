/// Settings > Appearance (S-85): the colour theme (P10-T03), light or dark,
/// density, text size and accent, each applied the moment it is chosen, with
/// a preview and a reset. The reset leaves the colour theme and the language
/// alone: they are their own choices.
///
/// Stored per device (see `appearance_providers.dart`). The page never waits
/// on storage to draw: the controls show the defaults while the saved value
/// loads, and a value that could not be read says so and offers a retry.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/feedback/write_failed.dart';
import '../../../core/theme/appearance.dart';
import '../../../di/appearance_providers.dart';
import '../../../di/data_providers.dart' show preferenceStoreProvider;
import '../../../di/locale_providers.dart';
import '../../../di/theme_providers.dart';
import '../../../l10n/l10n.dart';
import '../../../l10n/locale_support.dart';
import '../../dashboard/today_layout_block.dart';
import '../settings_page.dart';
import 'theme_picker.dart';

/// Appearance's column: wide enough for a two-column theme grid
/// ([themeGridTwoColumnWidth] of content plus the page padding).
const double appearancePageMaxWidth = themeGridTwoColumnWidth + 2 * 24;

class AppearanceScreen extends ConsumerStatefulWidget {
  const AppearanceScreen({super.key});

  @override
  ConsumerState<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends ConsumerState<AppearanceScreen> {
  final TextEditingController _hex = TextEditingController();
  String? _hexError;
  bool _hexSeeded = false;

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() write) =>
      runWrite(context, ref, write: write, where: 'appearance');

  Future<void> _reset() async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final ok = await runWrite(
      context,
      ref,
      write: () => ref.read(appearanceProvider.notifier).reset(),
      where: 'appearance.reset',
    );
    _hex.clear();
    setState(() => _hexError = null);
    if (ok) {
      scope?.showToast(
        TfToastData(
          message: l10n.appearResetDone,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.success,
        ),
      );
    }
  }

  void _onHex(String text) {
    if (text.trim().isEmpty) {
      setState(() => _hexError = null);
      return;
    }
    final parsed = parseHexColor(text);
    if (parsed == null) {
      setState(() => _hexError = context.l10n.appearAccentInvalid);
      return;
    }
    setState(() => _hexError = null);
    _run(() => ref.read(appearanceProvider.notifier).setAccent(hexOf(parsed)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(appearanceProvider);
    final load = ref.watch(appearanceLoadProvider);
    final themeLoad = ref.watch(themeLoadProvider);
    final paletteId = ref.watch(themeProvider);
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);

    // A stored custom colour shows in the field once, when it first arrives.
    if (!_hexSeeded && load.hasValue) {
      _hexSeeded = true;
      if (settings.accent != defaultAccentId &&
          !curatedAccents.any((a) => a.id == settings.accent)) {
        _hex.text = settings.accent;
      }
    }

    return SettingsPage(
      listKey: const ValueKey('appearance-screen'),
      // Room for two theme cards a row on a wide window (P12-T06).
      maxWidth: appearancePageMaxWidth,
      title: l10n.appearTitle,
      backLabel: l10n.appearBack,
      children: [
        Text(
          l10n.appearIntro,
          style: theme.textTheme.bodyLarge?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s5),
        if (load.isLoading || themeLoad.isLoading)
          TfSkeleton(
            semanticLabel: l10n.appearLoading,
            child: const Padding(
              padding: EdgeInsets.only(bottom: TfSpacing.s5),
              child: TfSkeletonBlock(height: 24),
            ),
          ),
        if (load.hasError || themeLoad.hasError)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s5),
            child: TfErrorState.component(
              title: l10n.appearLoadFailedTitle,
              message: l10n.appearLoadFailedBody,
              retryLabel: l10n.appearRetry,
              onRetry: () {
                // The store itself may be what failed to open.
                ref
                  ..invalidate(preferenceStoreProvider)
                  ..invalidate(appearanceLoadProvider)
                  ..invalidate(themeLoadProvider);
              },
            ),
          ),
        SettingsBlock(
          title: l10n.appearPaletteTitle,
          body: l10n.appearPaletteBody,
          child: ThemePicker(
            selectedId: paletteId,
            onSelected: (p) => _run(
              () => ref.read(themeProvider.notifier).setPalette(p.id),
            ),
          ),
        ),
        SettingsBlock(
          title: l10n.appearThemeTitle,
          body: l10n.appearThemeBody,
          child: TfSegmentedControl<ThemeMode>(
            semanticLabel: l10n.appearThemeLabel,
            value: settings.themeMode,
            segments: [
              TfSegment(value: ThemeMode.light, label: l10n.appearThemeLight),
              TfSegment(value: ThemeMode.dark, label: l10n.appearThemeDark),
              TfSegment(value: ThemeMode.system, label: l10n.appearThemeSystem),
            ],
            onChanged: (mode) => _run(
              () => ref.read(appearanceProvider.notifier).setThemeMode(mode),
            ),
          ),
        ),
        // P12-T06: how much Today shows. Device-only, like the theme.
        const TodayLayoutBlock(),
        SettingsBlock(
          title: l10n.appearDensityTitle,
          body: l10n.appearDensityBody,
          child: TfSegmentedControl<TfDensity>(
            semanticLabel: l10n.appearDensityLabel,
            value: settings.density,
            segments: [
              TfSegment(
                value: TfDensity.comfortable,
                label: l10n.appearDensityComfortable,
              ),
              TfSegment(
                value: TfDensity.compact,
                label: l10n.appearDensityCompact,
              ),
            ],
            onChanged: (d) => _run(
              () => ref.read(appearanceProvider.notifier).setDensity(d),
            ),
          ),
        ),
        SettingsBlock(
          title: l10n.appearTextTitle,
          body: l10n.appearTextBody,
          child: TfSegmentedControl<double>(
            semanticLabel: l10n.appearTextLabel,
            value: settings.textScale,
            segments: [
              for (final s in appearanceTextScales)
                TfSegment(
                  value: s,
                  label: l10n.appearTextPercent((s * 100).round()),
                ),
            ],
            onChanged: (s) => _run(
              () => ref.read(appearanceProvider.notifier).setTextScale(s),
            ),
          ),
        ),
        SettingsBlock(
          title: l10n.appearAccentTitle,
          body: l10n.appearAccentBody,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                children: [
                  _Swatch(
                    id: defaultAccentId,
                    color: c.brightness == Brightness.dark
                        ? TfPaletteTheme.of(context).dark.accentFill
                        : TfPaletteTheme.of(context).light.accentFill,
                    name: l10n.appearAccentThemeDefault,
                    selected: settings.accent == defaultAccentId,
                    onTap: () {
                      _hex.clear();
                      setState(() => _hexError = null);
                      _run(
                        () => ref
                            .read(appearanceProvider.notifier)
                            .setAccent(defaultAccentId),
                      );
                    },
                  ),
                  for (final a in curatedAccents)
                    _Swatch(
                      id: a.id,
                      color: a.color,
                      name: _accentName(l10n, a.id),
                      selected: settings.accent == a.id,
                      onTap: () {
                        _hex.clear();
                        setState(() => _hexError = null);
                        _run(
                          () => ref
                              .read(appearanceProvider.notifier)
                              .setAccent(a.id),
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: TfSpacing.s4),
              TfFormField(
                label: l10n.appearAccentCustomLabel,
                errorText: _hexError,
                child: TfTextField(
                  controller: _hex,
                  hintText: l10n.appearAccentCustomHint,
                  semanticLabel: l10n.appearAccentCustomLabel,
                  hasError: _hexError != null,
                  reserveErrorSpace: false,
                  onChanged: _onHex,
                  onSubmitted: _onHex,
                ),
              ),
              _AdjustedNote(accent: settings.accent),
            ],
          ),
        ),
        const _LanguageBlocks(),
        SettingsBlock(
          title: l10n.appearPreviewTitle,
          child: const _Preview(),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TfButton.secondary(
            label: l10n.appearReset,
            onPressed: _reset,
          ),
        ),
      ],
    );
  }
}

String _accentName(AppLocalizations l10n, String id) => switch (id) {
      'teal-accent' => l10n.appearAccentTeal,
      'copper' => l10n.appearAccentCopper,
      'navy' => l10n.appearAccentNavy,
      'blue' => l10n.appearAccentBlue,
      'green' => l10n.appearAccentGreen,
      'purple' => l10n.appearAccentPurple,
      _ => l10n.appearAccentSlate,
    };

/// One colour of the curated set: a round swatch inside a 48px target.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.id,
    required this.color,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final Color color;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? context.l10n.appearAccentSelected(name) : name,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('accent-$id'),
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: TfSize.xl,
          child: Center(
            child: Container(
              width: TfSize.s,
              height: TfSize.s,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? c.textPrimary : c.borderStrong,
                  width: selected ? 3 : 1,
                ),
              ),
              child: selected
                  ? Icon(
                      TfIcons.check,
                      size: 16,
                      color: onColourFor(color),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Says so when the chosen colour was moved to stay readable.
class _AdjustedNote extends StatelessWidget {
  const _AdjustedNote({required this.accent});

  final String accent;

  @override
  Widget build(BuildContext context) {
    final requested = accentColorOf(accent);
    if (requested == null || accent == defaultAccentId) {
      return const SizedBox.shrink();
    }
    if (curatedAccents.any((a) => a.id == accent)) {
      return const SizedBox.shrink();
    }
    final brightness = Theme.of(context).brightness;
    final r = resolveAccent(
      TfPaletteTheme.of(context).colorsFor(brightness),
      requested,
    );
    if (!r.adjusted) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: TfSpacing.s2),
      child: Text(
        context.l10n.appearAccentAdjusted(hexOf(r.fill)),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: TfColorSet.of(context).textSecondary,
            ),
      ),
    );
  }
}

/// A small sample of the current look: heading, a task, both button kinds.
/// Not interactive and invisible to focus and screen readers' tab order; it
/// is announced once as a preview.
class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Semantics(
      container: true,
      label: l10n.appearPreviewSemantic,
      child: ExcludeSemantics(
        child: ExcludeFocus(
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.all(TfSpacing.s5),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(TfRadius.md),
                border: Border.all(color: c.borderDivider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.appearPreviewHeading,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: TfSpacing.s3),
                  Row(
                    children: [
                      Icon(
                        TfIcons.check,
                        size: TfIcons.standard,
                        color: c.accentFill,
                      ),
                      const SizedBox(width: TfSpacing.s3),
                      Expanded(
                        child: Text(
                          l10n.appearPreviewTask,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: TfSpacing.s4),
                  Wrap(
                    spacing: TfSpacing.s3,
                    runSpacing: TfSpacing.s3,
                    children: [
                      TfButton.primary(
                        label: l10n.appearPreviewPrimary,
                        onPressed: () {},
                      ),
                      TfButton.secondary(
                        label: l10n.appearPreviewSecondary,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Which languages the selector lists: the system default first, then every
/// language whose ARB exists, each in its own name.
const String _systemChoice = 'system';

/// Language, Number format (S-84, P9-T03) and the first day of the week
/// (P16). Each applies the moment it is chosen and is stored per device.
class _LanguageBlocks extends ConsumerWidget {
  const _LanguageBlocks();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(languageProvider);
    final active = ref.watch(activeLocaleProvider);
    final languages = selectableLocales();
    final systemName = nativeNameOf(
      resolveSystemLocale(ref.watch(systemLocalesProvider)),
    );

    Future<void> run(Future<void> Function() write) =>
        runWrite(context, ref, write: write, where: 'language');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsBlock(
          title: l10n.langTitle,
          body: l10n.langBody,
          child: TfSelect<String>(
            key: const ValueKey('language-select'),
            semanticLabel: l10n.langLabel,
            sheetTitle: l10n.langSheetTitle,
            emptyMessage: l10n.langEmpty,
            reserveErrorSpace: false,
            value: settings.followsSystem
                ? _systemChoice
                : settings.locale!.toLanguageTag(),
            options: [
              TfSelectOption(
                value: _systemChoice,
                label: l10n.langSystemNamed(systemName),
              ),
              for (final info in languages)
                TfSelectOption(
                  value: info.locale.toLanguageTag(),
                  label: info.nativeName,
                ),
            ],
            onChanged: (tag) => run(
              () => ref.read(languageProvider.notifier).setLocale(
                    tag == _systemChoice ? null : declaredLocaleForTag(tag),
                  ),
            ),
          ),
        ),
        SettingsBlock(
          title: l10n.langNumTitle,
          body: l10n.langNumBody,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TfSelect<NumberFormatChoice>(
                key: const ValueKey('number-format-select'),
                semanticLabel: l10n.langNumLabel,
                sheetTitle: l10n.langNumTitle,
                emptyMessage: l10n.langEmpty,
                reserveErrorSpace: false,
                value: settings.numberFormat,
                options: [
                  TfSelectOption(
                    value: NumberFormatChoice.western,
                    label: l10n.langNumWestern,
                  ),
                  TfSelectOption(
                    value: NumberFormatChoice.native,
                    label: l10n.langNumNative,
                  ),
                ],
                onChanged: (choice) => run(
                  () => ref
                      .read(languageProvider.notifier)
                      .setNumberFormat(choice),
                ),
              ),
              if (settings.numberFormat == NumberFormatChoice.native &&
                  !hasNativeDigits(active))
                Padding(
                  padding: const EdgeInsets.only(top: TfSpacing.s2),
                  child: Text(
                    l10n.langNumNote,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: TfColorSet.of(context).textSecondary,
                        ),
                  ),
                ),
            ],
          ),
        ),
        SettingsBlock(
          title: l10n.wkstTitle,
          body: l10n.wkstBody,
          child: TfSelect<WeekStartChoice>(
            key: const ValueKey('week-start-select'),
            semanticLabel: l10n.wkstTitle,
            sheetTitle: l10n.wkstTitle,
            emptyMessage: l10n.langEmpty,
            reserveErrorSpace: false,
            value: settings.weekStart,
            options: [
              TfSelectOption(
                value: WeekStartChoice.language,
                label: l10n.wkstLanguage(
                  _isoDay(ref.watch(localeFormatProvider).firstWeekday),
                ),
              ),
              for (final (choice, iso) in const [
                (WeekStartChoice.monday, 1),
                (WeekStartChoice.sunday, 7),
                (WeekStartChoice.saturday, 6),
              ])
                TfSelectOption(
                    value: choice, label: l10n.wkstDay(_isoDay(iso))),
            ],
            onChanged: (choice) => run(
              () => ref.read(languageProvider.notifier).setWeekStart(choice),
            ),
          ),
        ),
      ],
    );
  }
}

/// A date on ISO weekday [iso] (2 November 2026 is a Monday), for its name.
DateTime _isoDay(int iso) => DateTime(2026, 11, 1 + iso);
