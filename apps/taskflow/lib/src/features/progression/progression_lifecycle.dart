/// What the game does on its own once a day and while the app is open.
///
/// * the daily login reward and the hard-mode sweep (a day without activity
///   costs a life) run at start, on resume and when the local date changes;
/// * a season that has ended since the last start raises one "season ended"
///   celebration with its rank;
/// * the automation time ticker (primary device only, see
///   `AutomationTicker`) steps once a minute.
///
/// The rules live in [ProgressionDaily] (plain Dart, tested without a widget);
/// [ProgressionLifecycle] is only the timer and the app-lifecycle hook. It is
/// mounted once above the router and is off in tests (like the other
/// lifecycle widgets) unless a test turns it on.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/automation_providers.dart';
import '../../di/providers.dart';
import '../../di/rpg_providers.dart';
import '../../l10n/l10n.dart';
import '../automations/automation_ticker.dart';
import 'celebration_controller.dart';
import 'seasons_screen.dart' show rankName;

/// Device preference: the number of closed seasons already celebrated.
const String seasonSeenKey = 'celebrations.season_seen';

/// Whether this build runs the lifecycle. `main` turns it on.
final progressionLifecycleEnabledProvider = Provider<bool>((ref) => false);

/// The once-a-day rules.
final class ProgressionDaily {
  ProgressionDaily({
    required this.awarder,
    required this.awards,
    required this.preferences,
    required this.celebrate,
    required this.rankLabel,
  });

  final RpgAwarder awarder;
  final RpgAwardRepository awards;
  final PreferenceStore preferences;
  final void Function(Iterable<CelebrationEvent> events) celebrate;
  final String Function(SeasonRank rank) rankLabel;

  /// Runs everything due on [today]. Each step is independent: one failing
  /// does not stop the next.
  Future<void> run(LocalDate today) async {
    await _step(awarder.dailyLogin);
    await _step(awarder.sweepHardMode);
    await _step(() => checkSeasonEnd(today));
  }

  Future<void> _step(Future<Object?> Function() step) async {
    try {
      await step();
    } on Object {
      // The awarder records its own failures; nothing here may stop the app.
    }
  }

  /// Raises one celebration for the newest season that closed since the last
  /// check. The first check on a device only records the count, so history
  /// that arrived by import or sync is not celebrated.
  Future<void> checkSeasonEnd(LocalDate today) async {
    final ledger = await awards.ledger();
    final anchor = SeasonCalendar.anchorFor(ledger);
    if (anchor == null) return;
    final calendar = SeasonCalendar(anchor);
    final closed = SeasonEngine.completedCount(calendar, today: today);
    final seen = int.tryParse(await preferences.get(seasonSeenKey) ?? '');
    if (seen == null || closed <= seen) {
      if (seen == null) await preferences.set(seasonSeenKey, '$closed');
      return;
    }
    final summary =
        SeasonEngine.summarise(ledger, calendar, closed, today: today);
    final rank = summary.rank;
    if (rank != null) {
      celebrate([
        CelebrationFactory.seasonEnded(closed, rankLabel(rank)),
      ]);
    }
    await preferences.set(seasonSeenKey, '$closed');
  }
}

class ProgressionLifecycle extends ConsumerStatefulWidget {
  const ProgressionLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ProgressionLifecycle> createState() =>
      _ProgressionLifecycleState();
}

class _ProgressionLifecycleState extends ConsumerState<ProgressionLifecycle>
    with WidgetsBindingObserver {
  Timer? _timer;
  LocalDate? _day;
  AutomationTicker? _ticker;
  bool _busy = false;

  bool get _enabled => ref.read(progressionLifecycleEnabledProvider);

  @override
  void initState() {
    super.initState();
    if (!_enabled) return;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _tick());
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  Future<void> _tick() async {
    if (_busy || !mounted || !ref.read(syncContextProvider).hasValue) return;
    _busy = true;
    try {
      final now = ref.read(clockProvider)();
      final today = LocalDate(now.year, now.month, now.day);
      if (_day != today) {
        _day = today;
        final l10n = context.l10n;
        await ProgressionDaily(
          awarder: ref.read(rpgAwarderProvider),
          awards: ref.read(rpgAwardRepositoryProvider),
          preferences: ref.read(localPreferencesProvider),
          celebrate: ref.read(celebrationControllerProvider.notifier).enqueue,
          rankLabel: (r) => rankName(l10n, r),
        ).run(today);
      }
      _ticker ??= AutomationTicker(
        runner: ref.read(automationRunnerProvider),
        scheduled: ref.read(scheduledTriggerRepositoryProvider),
        onScheduledTrigger: (t) => ref.read(automationNotifierProvider).notify(
              title: t.name,
              body: t.message.trim().isEmpty
                  ? deviceL10n().autoNotifyDefaultBody
                  : t.message,
            ),
        now: ref.read(clockProvider),
      );
      await _ticker!.step();
    } on Object {
      // A tick that fails is tried again at the next one.
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
