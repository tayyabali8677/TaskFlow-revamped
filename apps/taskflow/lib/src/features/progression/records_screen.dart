/// Personal records and the yearly wrapped (S-76).
///
/// Records and the wrapped are folds of the stored rows and the award ledger
/// (`personalRecords`, `yearlyWrapped` in tf_domain): nothing is stored. With
/// too little history the screen says what is needed instead of showing
/// zeros. The wrapped is a scrollable set of story cards on a desktop and a
/// paged story on a phone, and can be saved as a PNG through the app's file
/// gateway (no share sheet dependency: the platform save dialog is used on
/// both).
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../di/platform.dart';
import '../../di/providers.dart' show todayProvider;
import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import '../settings/data_backup/file_gateway.dart';
import 'character_screen.dart'
    show SectionHeading, sectionError, sectionLoading;
import 'history_providers.dart';

class RecordsSection extends ConsumerWidget {
  const RecordsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(historyBoardProvider);
    return board.when(
      skipLoadingOnReload: true,
      loading: () => sectionLoading(context, rows: 5),
      error: (_, __) => sectionError(
        context,
        onRetry: () => ref.invalidate(historyBoardProvider),
      ),
      data: (b) => Column(
        key: const ValueKey('rrec-section'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Records(board: b),
          const SizedBox(height: TfSpacing.s7),
          _Wrapped(board: b),
        ],
      ),
    );
  }
}

String _date(BuildContext context, LocalDate d) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .format(dateTimeOf(d));

String _weekday(BuildContext context, int isoWeekday) =>
    DateFormat.EEEE(Localizations.localeOf(context).toString())
        // 2026-11-02 is a Monday.
        .format(DateTime(2026, 11, 1 + isoWeekday));

String _month(BuildContext context, LocalMonth m) =>
    DateFormat.yMMMM(Localizations.localeOf(context).toString())
        .format(DateTime(m.year, m.month));

String _hour(BuildContext context, int hour) =>
    DateFormat.j(Localizations.localeOf(context).toString())
        .format(DateTime(2026, 1, 1, hour));

// ── records ───────────────────────────────────────────────────────────────

class _Records extends StatelessWidget {
  const _Records({required this.board});

  final HistoryBoard board;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final r = personalRecords(
      tasks: board.history.tasks,
      focus: board.history.focus,
      habits: board.history.habits,
    );
    final tiles = <(String, String)>[
      if (r.mostTasksInDay case final day?)
        (
          l10n.rrecMostTasks,
          l10n.rrecOnDate(
            l10n.rrecTasksCount(day.value),
            _date(context, day.date),
          ),
        ),
      (l10n.rrecLongestRun, l10n.rrecDays(r.longestActivityStreak)),
      if (r.mostFocusMinutesInDay case final day?)
        (
          l10n.rrecFocusDay,
          l10n.rrecMinutesOn(day.value, _date(context, day.date)),
        ),
      if (r.mostFocusMinutesInWeek case final week?)
        (
          l10n.rrecFocusWeek,
          l10n.rrecMinutesWeek(week.value, _date(context, week.date)),
        ),
      if (r.mostProductiveWeekday case final d?)
        (
          l10n.rrecWeekday,
          l10n.rrecWithCount(
            _weekday(context, d.weekday),
            l10n.rrecTasksCount(d.count),
          ),
        ),
      if (r.mostProductiveHour case final h?)
        (
          l10n.rrecHour,
          l10n.rrecWithCount(
            _hour(context, h.hour),
            l10n.rrecTasksCount(h.count),
          ),
        ),
      if (r.bestMonth case final m?)
        (
          l10n.rrecBestMonth,
          l10n.rrecWithCount(
            _month(context, m.month),
            l10n.rrecTasksCount(m.count),
          ),
        ),
    ];
    return Column(
      key: const ValueKey('rrec-records'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.rrecHeading),
        if (r.isInsufficient)
          Container(
            key: const ValueKey('rrec-needs'),
            padding: const EdgeInsets.all(TfSpacing.s5),
            decoration: BoxDecoration(
              color: c.surfaceSubtle,
              borderRadius: BorderRadius.circular(TfRadius.md),
            ),
            child: Text(
              l10n.rrecNeeds(minRecordDays, r.activeDays),
              style: theme.textTheme.bodyMedium,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              const gap = TfSpacing.s4;
              final cols = box.maxWidth >= 640 ? 2 : 1;
              final width = (box.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final (label, value) in tiles)
                    SizedBox(
                      width: width,
                      child: Container(
                        padding: const EdgeInsets.all(TfSpacing.s4),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(TfRadius.md),
                          border: Border.all(color: c.borderDivider),
                        ),
                        child: Semantics(
                          container: true,
                          label: '$label: $value',
                          excludeSemantics: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: c.textSecondary),
                              ),
                              const SizedBox(height: TfSpacing.s2),
                              Text(value, style: theme.textTheme.titleMedium),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

// ── the wrapped ───────────────────────────────────────────────────────────

class _Wrapped extends ConsumerStatefulWidget {
  const _Wrapped({required this.board});

  final HistoryBoard board;

  @override
  ConsumerState<_Wrapped> createState() => _WrappedState();
}

class _StoryPage {
  const _StoryPage(this.lead, this.lines);

  final String lead;
  final List<String> lines;
}

class _WrappedState extends ConsumerState<_Wrapped> {
  int? _year;
  int _page = 0;
  final _boundaries = <int, GlobalKey>{};
  final _allKey = GlobalKey();

  GlobalKey _boundary(int i) => _boundaries.putIfAbsent(i, GlobalKey.new);

  List<_StoryPage> _pages(BuildContext context, YearlyWrapped w) {
    final l10n = context.l10n;
    return [
      _StoryPage(l10n.rrecStoryActiveLead, [
        l10n.rrecStoryActive(l10n.rrecDays(w.activeDays), w.year),
      ]),
      _StoryPage('${w.year}', [
        l10n.rrecStoryTasks(w.tasksCompleted),
        if (w.bestDay case final d?)
          l10n.rrecStoryBestDay(
            _date(context, d.date),
            l10n.rrecTasksCount(d.value),
          ),
      ]),
      _StoryPage('${w.year}', [
        l10n.rrecStoryFocus(w.focusMinutes),
        l10n.rrecStoryHabits(w.habitCompletions),
      ]),
      _StoryPage('${w.year}', [
        l10n.rrecStoryXp(w.xpEarned),
        l10n.rrecStoryLevels(w.startLevel, w.endLevel),
      ]),
      _StoryPage('${w.year}', [
        l10n.rrecStoryBadges(w.badgesEarned),
        l10n.rrecStoryCards(w.cardsEarned),
      ]),
      _StoryPage('${w.year}', [
        l10n.rrecStoryRun(l10n.rrecDays(w.longestActiveRun)),
        if (w.busiestMonth case final m?)
          l10n.rrecStoryMonth(_month(context, m.month)),
        if (w.busiestWeekday case final d?)
          l10n.rrecStoryWeekday(_weekday(context, d.weekday)),
      ]),
    ];
  }

  Future<void> _save(GlobalKey key, int year) async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final gateway = ref.read(fileGatewayProvider);
    final reporter = ref.read(errorReporterProvider);
    void toast(String message, TfToastKind kind) => scope?.showToast(
          TfToastData(
            message: message,
            dismissLabel: l10n.commonDismiss,
            kind: kind,
          ),
        );
    try {
      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('nothing to capture');
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('no image data');
      final saved = await gateway.saveFile(
        dialogTitle: l10n.rrecShareTitle,
        fileName: l10n.rrecShareName(year),
        bytes: data.buffer.asUint8List(),
        mimeType: 'image/png',
      );
      if (saved) toast(l10n.rrecShareDone, TfToastKind.success);
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'rpg.wrapped.save');
      toast(l10n.rrecShareFailed, TfToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final history = widget.board.history;
    final years = {...history.years, ref.watch(todayProvider).year}.toList()
      ..sort((a, b) => b.compareTo(a));
    final year =
        _year ?? (history.years.isEmpty ? years.first : history.years.first);
    final touch = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final w = yearlyWrapped(
      year: year,
      ledger: widget.board.ledger,
      tasks: history.tasks,
      focus: history.focus,
      habits: history.habits,
    );
    Widget body;
    if (history.isEmpty) {
      body = _Note(
        key: const ValueKey('rrec-wrapped-empty'),
        text: l10n.rrecWrappedNoHistory,
      );
    } else if (w.isInsufficient) {
      body = _Note(
        key: const ValueKey('rrec-wrapped-needs'),
        text: l10n.rrecWrappedNeeds(minRecordDays, year, w.activeDays),
      );
    } else {
      final pages = _pages(context, w);
      body = touch
          ? _Paged(
              pages: pages,
              page: _page.clamp(0, pages.length - 1),
              boundary: _boundary,
              onPage: (p) => setState(() => _page = p),
              onSave: () => _save(_boundary(_page), year),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RepaintBoundary(
                  key: _allKey,
                  child: ColoredBox(
                    color: c.background,
                    child: Padding(
                      padding: const EdgeInsets.all(TfSpacing.s4),
                      child: Column(
                        key: const ValueKey('rrec-story'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final p in pages) ...[
                            _StoryCard(page: p),
                            const SizedBox(height: TfSpacing.s4),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TfButton.secondary(
                    key: const ValueKey('rrec-save'),
                    label: l10n.rrecShare,
                    onPressed: () => _save(_allKey, year),
                  ),
                ),
              ],
            );
    }
    return Column(
      key: const ValueKey('rrec-wrapped'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.rrecWrappedHeading),
        Semantics(
          container: true,
          label: l10n.rrecYearPicker,
          child: Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              for (final y in years)
                TfChip.selectable(
                  key: ValueKey('rrec-year-$y'),
                  label: '$y',
                  selected: y == year,
                  onSelectedChanged: (_) => setState(() {
                    _year = y;
                    _page = 0;
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        body,
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s5),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.page});

  final _StoryPage page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(TfRadius.lg),
        border: Border.all(color: c.borderDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            page.lead,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s3),
          for (final line in page.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s2),
              child: Text(line, style: theme.textTheme.titleLarge),
            ),
        ],
      ),
    );
  }
}

class _Paged extends StatelessWidget {
  const _Paged({
    required this.pages,
    required this.page,
    required this.boundary,
    required this.onPage,
    required this.onSave,
  });

  final List<_StoryPage> pages;
  final int page;
  final GlobalKey Function(int) boundary;
  final ValueChanged<int> onPage;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Column(
      key: const ValueKey('rrec-paged'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: boundary(page),
          child: ColoredBox(
            color: c.background,
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s2),
              child: Semantics(
                container: true,
                liveRegion: true,
                child: _StoryCard(page: pages[page]),
              ),
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(
          l10n.rrecPageLabel(page + 1, pages.length),
          key: const ValueKey('rrec-page'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.secondary(
              key: const ValueKey('rrec-prev'),
              label: l10n.rrecPrevious,
              onPressed: page > 0 ? () => onPage(page - 1) : null,
            ),
            TfButton.secondary(
              key: const ValueKey('rrec-next'),
              label: l10n.rrecNext,
              onPressed:
                  page < pages.length - 1 ? () => onPage(page + 1) : null,
            ),
            TfButton.secondary(
              key: const ValueKey('rrec-save'),
              label: l10n.rrecShare,
              onPressed: onSave,
            ),
          ],
        ),
      ],
    );
  }
}
