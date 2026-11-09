/// The celebration overlay (S-75), mounted once above the app.
///
/// * **Queued.** It shows what `CelebrationController` hands it: one event at a
///   time, in priority order; the next takes its place when the first is
///   dismissed or its time is up (4 seconds).
/// * **Never blocks input.** Only the card itself takes pointer events; every
///   other pixel of the layer passes taps and scrolls through to the app.
/// * **Never traps.** Leaving is the queue's timer, not the card: a card that
///   fails to build, or a label this build does not know, still goes away.
/// * **Reduced motion** replaces the slide and the card turn with a fade.
/// * **Placement.** A card at the top of the window, centred and at most 440
///   wide on a desktop, full width on a phone. The top is clear of the
///   bottom bar and of the floating focus widget, which live at the bottom.
/// * **Announced.** The card is a live region and also sent to the platform's
///   announcement channel.
/// * **Module.** When the Habits module (which owns the progression screens)
///   is hidden, nothing is shown; XP still accrues.
library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../di/providers.dart' show syncContextProvider;
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../onboarding/modules.dart';
import '../onboarding/onboarding_providers.dart';
import 'celebration_controller.dart';
import 'collection_screen.dart' show CardArt;
import 'program_screen.dart' show programCompleteLabel;

/// What a celebration says and where "View" goes.
final class CelebrationText {
  const CelebrationText({
    required this.title,
    this.body,
    this.target,
    this.card,
  });

  final String title;
  final String? body;
  final ProgressionTab? target;

  /// The card to turn over, for a card unlock.
  final CardDef? card;
}

/// The words for [event]. Total: an unknown badge or card key still reads.
CelebrationText celebrationText(AppLocalizations l10n, CelebrationEvent event) {
  switch (event.kind) {
    case CelebrationKind.levelUp:
      return CelebrationText(
        title: l10n.rcelLevelUp(event.amount),
        body: l10n.rcelLevelUpBody(event.amount),
        target: ProgressionTab.character,
      );
    case CelebrationKind.badge:
      final def = BadgeEvaluator.byKey(event.label);
      return CelebrationText(
        title: def == null ? l10n.rcelBadgeUnknown : l10n.rcelBadge(def.name),
        body: def?.description,
        target: ProgressionTab.achievements,
      );
    case CelebrationKind.card:
      CardDef? card;
      for (final c in cardCatalogue) {
        if (c.key == event.label) card = c;
      }
      return CelebrationText(
        title: card == null ? l10n.rcelCardUnknown : l10n.rcelCard(card.name),
        body: card?.description,
        target: ProgressionTab.cards,
        card: card,
      );
    case CelebrationKind.challenge:
      return event.label == programCompleteLabel
          ? CelebrationText(
              title: l10n.rcelProgram,
              body: l10n.rcelProgramBody,
              target: ProgressionTab.program,
            )
          : CelebrationText(title: l10n.rcelChallenge);
    case CelebrationKind.streak:
      return CelebrationText(title: l10n.rcelStreak(event.amount));
    case CelebrationKind.combo:
      return CelebrationText(title: l10n.rcelCombo(event.amount));
    case CelebrationKind.xp:
      return CelebrationText(title: l10n.rcelXp(event.amount));
    case CelebrationKind.seasonEnded:
      return CelebrationText(
        title: l10n.rcelSeasonEnded(event.amount, event.label),
        target: ProgressionTab.seasons,
      );
  }
}

class CelebrationHost extends ConsumerWidget {
  const CelebrationHost({
    super.key,
    required this.child,
    this.onView,
  });

  final Widget child;

  /// Opens a section from a card's "View" button.
  final void Function(ProgressionTab tab)? onView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Under the bootstrap gate the database exists from the first frame; a
    // tree mounted without one (a test of the shell) simply has no overlay.
    final ready = ref.watch(syncContextProvider).hasValue;
    final queue = ready ? ref.watch(celebrationControllerProvider) : null;
    final selection =
        ref.watch(moduleSelectionProvider).asData?.value ?? ModuleSelection.all;
    final show = selection.isEnabled(AppModule.habits);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final visible =
        show && queue != null ? queue.visible : const <CelebrationEvent>[];
    return Stack(
      children: [
        Positioned.fill(child: child),
        if (visible.isNotEmpty)
          // The layer takes no pointer events itself: only the card does.
          Positioned.fill(
            child: SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.all(TfSpacing.s4),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: android ? double.infinity : 440,
                    ),
                    child: _CelebrationCard(
                      key: ValueKey('rcel-${visible.first.key}'),
                      event: visible.first,
                      onView: onView,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CelebrationCard extends ConsumerStatefulWidget {
  const _CelebrationCard({super.key, required this.event, this.onView});

  final CelebrationEvent event;
  final void Function(ProgressionTab tab)? onView;

  @override
  ConsumerState<_CelebrationCard> createState() => _CelebrationCardState();
}

class _CelebrationCardState extends ConsumerState<_CelebrationCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(vsync: this);
  bool _announced = false;

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = TfMotion.of(context);
    _in.duration = motion.slow;
    if (!_in.isCompleted && !_in.isAnimating) _in.forward();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final text = celebrationText(l10n, widget.event);
    final spoken =
        text.body == null ? text.title : '${text.title}. ${text.body}';
    if (!_announced) {
      _announced = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          SemanticsService.sendAnnouncement(
            View.of(context),
            spoken,
            Directionality.of(context),
          );
        } on Object {
          // An announcement is a courtesy; the live region still speaks.
        }
      });
    }
    final view = text.target == null || widget.onView == null
        ? null
        : () {
            final target = text.target!;
            ref
                .read(celebrationControllerProvider.notifier)
                .dismiss(widget.event.key);
            widget.onView!(target);
          };
    final card = Material(
      color: c.surface,
      elevation: 6,
      borderRadius: BorderRadius.circular(TfRadius.lg),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (text.card != null) ...[
              CardArt(card: text.card!, owned: true, size: 48, reveal: true),
              const SizedBox(width: TfSpacing.s4),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (text.body != null)
                    Text(
                      text.body!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: c.textSecondary),
                    ),
                  if (view != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TfButton.tertiary(
                        key: const ValueKey('rcel-view'),
                        label: l10n.rcelView,
                        onPressed: view,
                      ),
                    ),
                ],
              ),
            ),
            // No tooltip: this card sits above the navigator, so there is no
            // Overlay for a tooltip to use. The label is spoken instead.
            Semantics(
              button: true,
              label: l10n.rcelDismiss,
              excludeSemantics: true,
              child: IconButton(
                key: const ValueKey('rcel-dismiss'),
                icon: const Icon(Icons.close),
                onPressed: () => ref
                    .read(celebrationControllerProvider.notifier)
                    .dismiss(widget.event.key),
              ),
            ),
          ],
        ),
      ),
    );
    final animated = AnimatedBuilder(
      animation: _in,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_in.value);
        return Opacity(
          opacity: t,
          child: motion.allowsMovement
              ? Transform.translate(
                  offset: Offset(0, -16 * (1 - t)), child: child)
              : child,
        );
      },
      child: card,
    );
    return Semantics(
      container: true,
      liveRegion: true,
      label: '${l10n.rcelRegion}. $spoken',
      child: animated,
    );
  }
}
