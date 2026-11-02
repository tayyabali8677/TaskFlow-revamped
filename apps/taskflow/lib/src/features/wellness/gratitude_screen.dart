/// The gratitude journal (S-43): up to three lines a day, a date navigator,
/// past days that can be edited, a search, and a random past entry.
///
/// On a wide window the date navigator, the figures, the search and the random
/// entry sit in a rail beside the day's lines; on a phone they stack above
/// them, with the date navigation first.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'day_navigator.dart';
import 'gratitude_lines.dart';
import 'wellbeing_providers.dart';
import 'wellness_actions.dart';
import 'wellness_model.dart';
import 'wellness_providers.dart';
import 'wellness_trends.dart';
import 'wellness_widgets.dart';

const double _maxWidth = 1200;
const double _railBreakpoint = 900;
const double _railWidth = 320;

class GratitudeScreen extends ConsumerStatefulWidget {
  const GratitudeScreen({super.key});

  @override
  ConsumerState<GratitudeScreen> createState() => _GratitudeScreenState();
}

class _GratitudeScreenState extends ConsumerState<GratitudeScreen> {
  late final WellnessActions _actions = WellnessActions(context, ref);
  final TextEditingController _query = TextEditingController();
  GratitudeEntryRow? _random;
  bool _noPast = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _open(LocalDate date, LocalDate today) => ref
      .read(gratitudeDateProvider.notifier)
      .goTo(date == today ? null : date);

  Future<void> _pickRandom(LocalDate today) async {
    final row = await _actions.randomPastEntry(today);
    if (!mounted) return;
    setState(() {
      _random = row;
      _noPast = row == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final date = ref.watch(gratitudeDateProvider) ?? today;
    final day = ref.watch(gratitudeOnDayProvider(date));
    final window = ref.watch(gratitudeWindowProvider);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    final navigator = DayNavigator(
      date: date,
      today: today,
      fieldLabel: l10n.gratDateField,
      onChanged: (d) => _open(d, today),
    );

    final lines = WellnessCard(
      title: date == today
          ? l10n.gratTodayTitle
          : l10n.gratDayTitle(dateTimeOf(date)),
      child: CardBody<List<GratitudeEntryRow>>(
        value: day,
        name: l10n.gratTitle,
        onRetry: () => ref.invalidate(gratitudeOnDayProvider(date)),
        data: (rows) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              key: const ValueKey('gratitude-day-status'),
              rows.isEmpty
                  ? (date == today ? l10n.gratEmptyToday : l10n.gratEmptyDay)
                  : l10n.gratDayCount(rows.length, gratitudeSlots),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
            GratitudeLines(
                key: ValueKey('gratitude-$date'), date: date, rows: rows),
          ],
        ),
      ),
    );

    final figures = WellnessCard(
      title: l10n.gratFiguresTitle(chartDays),
      child: CardBody<List<GratitudeEntryRow>>(
        value: window,
        name: l10n.gratTitle,
        onRetry: () => ref.invalidate(gratitudeWindowProvider),
        data: (rows) =>
            GratitudeTrend(rows: rows, today: today, days: chartDays),
      ),
    );

    final finder = WellnessCard(
      title: l10n.gratFindTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfSearchField(
            controller: _query,
            semanticLabel: l10n.gratSearchLabel,
            hintText: l10n.gratSearchHint,
            clearLabel: l10n.gratSearchClear,
            onChanged: (_) => setState(() {}),
          ),
          if (_query.text.trim().isNotEmpty) ...[
            const SizedBox(height: TfSpacing.s3),
            _SearchResults(
              query: _query.text.trim(),
              onOpen: (d) => _open(d, today),
            ),
          ],
          const SizedBox(height: TfSpacing.s4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfButton.secondary(
              label: l10n.gratRandom,
              onPressed: () => _pickRandom(today),
            ),
          ),
          if (_noPast)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s3),
              child: Text(
                key: const ValueKey('gratitude-random-none'),
                l10n.gratRandomNone,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: TfColorSet.of(context).textSecondary,
                ),
              ),
            ),
          if (_random != null)
            _EntryTile(
              key: const ValueKey('gratitude-random'),
              row: _random!,
              onOpen: () => _open(_random!.date, today),
            ),
        ],
      ),
    );

    final header = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s3,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.gratTitle, style: theme.textTheme.headlineLarge),
        ),
        TfButton.tertiary(
          label: l10n.wellTitle,
          onPressed: () => goBackOr(context, const WellnessRoute()),
        ),
      ],
    );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('gratitude'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            header,
            const SizedBox(height: TfSpacing.s4),
            LayoutBuilder(
              builder: (context, box) {
                if (box.maxWidth >= _railBreakpoint) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: _railWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            navigator,
                            const SizedBox(height: TfSpacing.s5),
                            figures,
                            const SizedBox(height: TfSpacing.s5),
                            finder,
                          ],
                        ),
                      ),
                      const SizedBox(width: TfSpacing.s6),
                      Expanded(child: lines),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    navigator,
                    const SizedBox(height: TfSpacing.s5),
                    lines,
                    const SizedBox(height: TfSpacing.s5),
                    figures,
                    const SizedBox(height: TfSpacing.s5),
                    finder,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.query, required this.onOpen});

  final String query;
  final ValueChanged<LocalDate> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final results = ref.watch(gratitudeSearchProvider(query));
    return results.when(
      skipLoadingOnReload: true,
      loading: () => TfSkeleton(
        semanticLabel: l10n.commonLoading,
        child: const TfSkeletonLines(lines: 2),
      ),
      error: (_, __) => TfErrorState.component(
        title: l10n.gratSearchErrorTitle,
        message: l10n.wellCardError,
        retryLabel: l10n.wellRetry,
        onRetry: () => ref.invalidate(gratitudeSearchProvider(query)),
      ),
      data: (rows) => rows.isEmpty
          ? Text(
              key: const ValueKey('gratitude-search-none'),
              l10n.gratSearchNone(query),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: TfColorSet.of(context).textSecondary,
                  ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.gratSearchCount(rows.length),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                for (final r in rows.take(20))
                  _EntryTile(
                    key: ValueKey('gratitude-hit-${r.id}'),
                    row: r,
                    onOpen: () => onOpen(r.date),
                  ),
              ],
            ),
    );
  }
}

/// One line with its date; activating it opens that day.
class _EntryTile extends StatelessWidget {
  const _EntryTile({super.key, required this.row, required this.onOpen});

  final GratitudeEntryRow row;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final date = l10n.gratEntryDate(dateTimeOf(row.date));
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      label: l10n.gratEntryLabel(date, row.body),
      onTap: onOpen,
      child: TfInteractive(
        onActivate: onOpen,
        builder: (context, state) => Padding(
          padding: const EdgeInsets.only(top: TfSpacing.s2),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(TfRadius.md),
              border: Border.all(color: c.borderDivider),
              boxShadow: tfFocusRing(c, focused: state.focused),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(date, style: theme.textTheme.labelMedium),
                  Text(
                    row.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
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
