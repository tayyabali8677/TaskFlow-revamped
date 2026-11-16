import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/capture/capture_launcher.dart';
import '../features/onboarding/onboarding_providers.dart';
import '../features/search/command_palette_launcher.dart';
import '../features/tour/tour_layer.dart';
import '../features/tour/tour_steps.dart';
import '../l10n/l10n.dart';
import 'fab_visibility.dart';
import 'focus_overlay.dart';

/// The four destinations with their own slot in the bottom bar, in order; the
/// fifth slot is "More" (`00-STAGE-A-DECISIONS.md` section 2.2).
const List<TfDestination> androidPrimaryDestinations = [
  TfDestination.today,
  TfDestination.tasks,
  TfDestination.calendar,
  TfDestination.focus,
];

/// The destinations behind "More", in [TfDestination] order.
final List<TfDestination> androidMoreDestinations = [
  for (final d in TfDestination.values)
    if (!androidPrimaryDestinations.contains(d)) d,
];

/// Diameter of the add button.
const double androidFabSize = 56;

/// How far toasts are lifted so they clear the bottom navigation bar.
const double androidToastBottomInset = 72;

/// Android chrome (SH-03): top bar, bottom navigation with Today, Tasks,
/// Calendar, Focus and More, and a floating add button.
///
/// "More" opens a sheet listing the other eight destinations; each navigates
/// to the same route the desktop sidebar reaches directly.
///
/// Back: from any destination but Today, back returns to Today; from Today it
/// leaves the app (the system default). Sub-routes pop first, and the sheet
/// and capture panel are modal routes that back dismisses.
class AndroidShell extends ConsumerWidget {
  const AndroidShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _goTo(TfDestination destination) {
    final index = TfDestination.values.indexOf(destination);
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  Future<void> _openMore(BuildContext context, Set<TfDestination> visible) {
    final c = TfColorSet.of(context);
    final current = TfDestination.values[navigationShell.currentIndex];
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => _MoreSheet(
        current: current,
        destinations: [
          for (final d in androidMoreDestinations)
            if (visible.contains(d)) d,
        ],
        onSelect: (destination) {
          Navigator.of(sheetContext).pop();
          _goTo(destination);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    final currentIndex = navigationShell.currentIndex;
    final current = TfDestination.values[currentIndex];
    // A hidden module has no slot in the bar and no row in More.
    final visible = ref.watch(visibleDestinationsProvider);
    final onMore = !androidPrimaryDestinations.contains(current);

    return _FabScope(
      resetKey: currentIndex,
      builder: (context, fab) => PopScope(
        canPop: currentIndex == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) navigationShell.goBranch(0);
        },
        child: Scaffold(
          backgroundColor: c.background,
          body: NotificationListener<ScrollNotification>(
            onNotification: fab.onNotification,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _TopBar(),
                // Sibling destinations fade and shift a little when the bar
                // switches (a shared-axis feel); the branches keep their state.
                Expanded(
                  child: TfSiblingTransition(
                    index: currentIndex,
                    child: navigationShell,
                  ),
                ),
              ],
            ),
          ),
          // The scaffold's button slot sits above the bottom bar, never over
          // it. A later focus-session control belongs in this same slot's
          // column so the two cannot collide (CI-INV C-39).
          floatingActionButton: TourAnchor(
            target: TourTarget.capture,
            child: _AddButton(
              visibility: fab,
              label: l10n.shellCaptureTitle,
              onPressed: () => launchCapture(context, ref, asSheet: true),
            ),
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The focus timer sits in the bottom bar, above the navigation:
              // the add button floats above the whole bar, so none of the
              // three can overlap.
              FocusMiniBar(
                hidden: isFocusHubPath(
                  navigationShell.shellRouteContext.routerState.uri.path,
                ),
              ),
              TourAnchor(
                target: TourTarget.navigation,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border(top: BorderSide(color: c.borderDivider)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TfSpacing.s3,
                        vertical: TfSpacing.s2,
                      ),
                      child: Row(
                        children: [
                          for (final destination in androidPrimaryDestinations)
                            if (visible.contains(destination))
                              Expanded(
                                child: _anchored(
                                  destination,
                                  TfNavItem.bottom(
                                    key: ValueKey('bottom-${destination.name}'),
                                    icon: TfNavDestinationIcon.iconOf(
                                        destination),
                                    label:
                                        destinationLabel(context, destination),
                                    selected: destination == current,
                                    onPressed: () => _goTo(destination),
                                  ),
                                ),
                              ),
                          Expanded(
                            child: TfNavItem.bottom(
                              key: const ValueKey('bottom-more'),
                              icon: TfIcons.more,
                              label: l10n.navMore,
                              selected: onMore,
                              onPressed: () => _openMore(context, visible),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The Focus slot is what the tour's Focus step points at.
  static Widget _anchored(TfDestination destination, Widget item) =>
      destination == TfDestination.focus
          ? TourAnchor(target: TourTarget.focus, child: item)
          : item;
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s5,
            vertical: TfSpacing.s2,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              // Opens the command palette overlay. There is no notification
              // bell: nothing stands behind it yet (D5).
              TourAnchor(
                target: TourTarget.search,
                child: TfIconButton(
                  icon: TfIcons.search,
                  semanticLabel: l10n.shellSearchHint,
                  onPressed: () =>
                      launchCommandPalette(context, ref, asSheet: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Owns the scroll-driven visibility of the add button and puts it back when
/// the destination changes.
class _FabScope extends StatefulWidget {
  const _FabScope({required this.resetKey, required this.builder});

  final int resetKey;
  final Widget Function(BuildContext context, FabScrollVisibility fab) builder;

  @override
  State<_FabScope> createState() => _FabScopeState();
}

class _FabScopeState extends State<_FabScope> {
  final FabScrollVisibility _fab = FabScrollVisibility();

  @override
  void didUpdateWidget(_FabScope old) {
    super.didUpdateWidget(old);
    if (old.resetKey != widget.resetKey) _fab.show();
  }

  @override
  void dispose() {
    _fab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _fab);
}

class _AddButton extends StatefulWidget {
  const _AddButton({
    required this.label,
    required this.onPressed,
    required this.visibility,
  });

  final FabScrollVisibility visibility;
  final String label;
  final VoidCallback onPressed;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _appear;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // Appears once with the shell: a scale from 0.9 and a fade (`base`).
    _appear = AnimationController(vsync: this, value: 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = TfMotion.of(context);
    if (motion.reduced) return;
    _appear.duration = motion.base;
    _appear.forward(from: 0);
  }

  @override
  void dispose() {
    _appear.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final curved = CurvedAnimation(parent: _appear, curve: motion.enter);
    // A screen reader user does not scroll by flicking, so the button never
    // hides for them. Keyboard focus on the button brings it back (below).
    final alwaysShown = MediaQuery.accessibleNavigationOf(context);
    return ListenableBuilder(
      listenable: widget.visibility,
      builder: (context, child) {
        final shown = alwaysShown || widget.visibility.visible;
        // Reduced motion: opacity only, and `base` is zero, so it is instant.
        return IgnorePointer(
          key: const ValueKey('shell-fab-ignore'),
          ignoring: !shown,
          child: AnimatedSlide(
            key: const ValueKey('shell-fab-slide'),
            offset: shown || !motion.allowsMovement
                ? Offset.zero
                : const Offset(0, 2),
            duration: motion.base,
            curve: shown ? motion.enter : motion.exit,
            child: AnimatedOpacity(
              key: const ValueKey('shell-fab-fade'),
              opacity: shown ? 1 : 0,
              duration: motion.base,
              curve: shown ? motion.enter : motion.exit,
              child: child,
            ),
          ),
        );
      },
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) {
          if (focused) widget.visibility.show();
        },
        child: _button(context, c, motion, curved),
      ),
    );
  }

  Widget _button(
    BuildContext context,
    TfColorSet c,
    TfMotion motion,
    Animation<double> curved,
  ) {
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.9, end: 1).animate(curved),
        child: Semantics(
          button: true,
          label: widget.label,
          child: TfInteractive(
            onActivate: widget.onPressed,
            builder: (context, state) => TfPressScale(
              pressed: state.pressed,
              child: AnimatedContainer(
                key: const ValueKey('shell-fab'),
                duration: motion.fast,
                curve: motion.standard,
                width: androidFabSize,
                height: androidFabSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.accentFill,
                  shape: BoxShape.circle,
                  boxShadow: [
                    ...TfElevation.medium,
                    ...?tfFocusRing(c, focused: state.focused),
                  ],
                ),
                child: Icon(
                  TfIcons.add,
                  size: TfIcons.standard,
                  color: c.onAccent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreSheet extends StatelessWidget {
  const _MoreSheet({
    required this.current,
    required this.destinations,
    required this.onSelect,
  });

  final TfDestination current;
  final List<TfDestination> destinations;
  final ValueChanged<TfDestination> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      container: true,
      label: l10n.navMoreSheetTitle,
      child: ListView(
        shrinkWrap: true,
        // A modal sheet only keeps clear of the top inset, so the system
        // navigation bar (three-button mode) is added here, or the last row
        // sits under it.
        padding: EdgeInsets.fromLTRB(
          TfSpacing.s4,
          TfSpacing.s4,
          TfSpacing.s4,
          TfSpacing.s5 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          for (final destination in destinations)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s2),
              child: TfNavItem.sidebar(
                key: ValueKey('more-${destination.name}'),
                icon: TfNavDestinationIcon.iconOf(destination),
                label: destinationLabel(context, destination),
                selected: destination == current,
                onPressed: () => onSelect(destination),
              ),
            ),
        ],
      ),
    );
  }
}
