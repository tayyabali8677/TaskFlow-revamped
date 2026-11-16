import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/capture/capture_launcher.dart';
import '../features/inbox/inbox_providers.dart';
import '../features/onboarding/onboarding_providers.dart';
import '../features/search/command_palette_launcher.dart';
import '../features/tour/tour_layer.dart';
import '../features/tour/tour_steps.dart';
import '../l10n/l10n.dart';
import 'focus_overlay.dart';

/// Window width at and above which the sidebar may show its labels. Below it
/// the sidebar is always the icon rail (`03-OVERLAYS-RESPONSIVE-PLATFORM.md`
/// section 6.2, decision D5).
const double desktopSidebarBreakpoint = 1024;

/// Sidebar width with labels, and as an icon rail.
const double desktopSidebarWidth = 232;
const double desktopRailWidth = 56;

/// Height of the top bar and of the sidebar head, so their rules line up.
const double desktopTopBarHeight = 56;

/// Desktop chrome (SH-01 / SH-02): a sidebar with all twelve destinations,
/// expanded or as an icon rail, and a quiet top bar.
///
/// The expanded or collapsed choice is local state and not persisted (app
/// scaffold spec section 3). Below [desktopSidebarBreakpoint] the rail is
/// forced and the toggle is hidden.
class DesktopShell extends ConsumerStatefulWidget {
  const DesktopShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends ConsumerState<DesktopShell> {
  bool _preferExpanded = true;
  final TfRovingFocus roving = TfRovingFocus();

  @override
  void dispose() {
    roving.dispose();
    super.dispose();
  }

  /// Tab on a page with nothing focusable would otherwise stay in the page's
  /// empty route scope and never reach the sidebar: send it to the sidebar's
  /// Tab stop instead. Pages with controls keep Flutter's own traversal.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (event.logicalKey != LogicalKeyboardKey.tab || keyboard.isShiftPressed) {
      return KeyEventResult.ignored;
    }
    final focused = FocusManager.instance.primaryFocus;
    if (focused is FocusScopeNode && focused.traversalDescendants.isEmpty) {
      roving.node(widget.navigationShell.currentIndex).requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _openCapture() => launchCapture(context, ref, asSheet: false);

  void _openPalette() => launchCommandPalette(context, ref, asSheet: false);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final canExpand = width >= desktopSidebarBreakpoint;
    final expanded = canExpand && _preferExpanded;
    final c = TfColorSet.of(context);

    return Scaffold(
      backgroundColor: c.background,
      // Tab order is the tree order: sidebar, top bar, then the page. The default
      // reading-order policy ranks the page's route scope ahead of the sidebar
      // rows, which makes Tab skip the sidebar.
      body: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: FocusTraversalGroup(
          policy: WidgetOrderTraversalPolicy(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Sidebar(
                roving: roving,
                expanded: expanded,
                canToggle: canExpand,
                currentIndex: widget.navigationShell.currentIndex,
                onSelect: (index) => widget.navigationShell.goBranch(
                  index,
                  initialLocation: index == widget.navigationShell.currentIndex,
                ),
                onToggle: () =>
                    setState(() => _preferExpanded = !_preferExpanded),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopBar(onNew: _openCapture, onSearch: _openPalette),
                    Expanded(child: widget.navigationShell),
                    // The focus timer, along the bottom of the content: in
                    // the flow of the column, so it covers nothing.
                    FocusMiniBar(
                      hidden: isFocusHubPath(
                        widget.navigationShell.shellRouteContext.routerState.uri
                            .path,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.roving,
    required this.expanded,
    required this.canToggle,
    required this.currentIndex,
    required this.onSelect,
    required this.onToggle,
  });

  final TfRovingFocus roving;
  final bool expanded;
  final bool canToggle;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggle;

  static final int _count = TfDestination.values.length;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sidebar = TfColorSet.of(context).sidebar;
    // Watching the count keeps the always-mounted counts stream alive for as
    // long as the sidebar is on screen. Null (not yet loaded) shows nothing,
    // never a false zero.
    final inboxCount = ref.watch(inboxCountProvider);
    // A hidden module has no row. The roving focus still counts every
    // destination (rows are keyed by branch), and skips the hidden ones.
    final visible = ref.watch(visibleDestinationsProvider);
    bool shown(int i) => visible.contains(TfDestination.values[i]);
    // Rows are 32px, 40px when text is enlarged so the label still fits.
    final enlarged = MediaQuery.textScalerOf(context).scale(14) > 20;
    final density = enlarged ? TfDensity.comfortable : TfDensity.compact;
    final tabStop = roving.tabStop(
      count: _count,
      preferred: currentIndex,
      enabled: shown,
    );

    // No width animation: sidebar navigation is deliberately instant
    // (TOKENS section 17.3).
    return TourAnchor(
      target: TourTarget.navigation,
      child: Container(
        width: expanded ? desktopSidebarWidth : desktopRailWidth,
        decoration: BoxDecoration(color: sidebar.background),
        child: Semantics(
          container: true,
          label: l10n.navPrimaryLabel,
          child: TfDensityScope(
            density: density,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: desktopTopBarHeight,
                  child: expanded
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: TfSpacing.s6,
                          ),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              l10n.appName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: sidebar.wordmark,
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
                Expanded(
                  child: Focus(
                    canRequestFocus: false,
                    skipTraversal: true,
                    onKeyEvent: (node, event) => roving.onKey(
                      event,
                      count: _count,
                      enabled: shown,
                      vertical: true,
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TfSpacing.s4,
                        vertical: TfSpacing.s2,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (n, i) in [
                            for (var i = 0; i < _count; i++)
                              if (shown(i)) i,
                          ].indexed) ...[
                            if (n > 0) const SizedBox(height: TfSpacing.s1),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: _item(
                                context,
                                i,
                                TfDestination.values[i],
                                tabStop,
                                inboxCount,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (canToggle) ...[
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: sidebar.divider,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TfSpacing.s4,
                      vertical: TfSpacing.s3,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TfNavItem.sidebar(
                        key: const ValueKey('sidebar-toggle'),
                        tone: TfNavTone.onNavy,
                        icon: expanded
                            ? TfIcons.collapseSidebar
                            : TfIcons.expandSidebar,
                        label: expanded
                            ? l10n.navCollapseSidebar
                            : l10n.navExpandSidebar,
                        selected: false,
                        collapsed: !expanded,
                        onPressed: onToggle,
                      ),
                    ),
                  ),
                ] else
                  const SizedBox(height: TfSpacing.s3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    int index,
    TfDestination destination,
    int tabStop,
    int? inboxCount,
  ) {
    final count = destination == TfDestination.inbox ? inboxCount : null;
    final item = TfNavItem.sidebar(
      count: count,
      countSemanticLabel:
          count == null ? null : context.l10n.navInboxCount(count),
      key: ValueKey('nav-${destination.name}'),
      icon: TfNavDestinationIcon.iconOf(destination),
      label: destinationLabel(context, destination),
      tone: TfNavTone.onNavy,
      selected: index == currentIndex,
      collapsed: !expanded,
      focusNode: roving.node(index),
      skipTraversal: index != tabStop,
      onPressed: () => onSelect(index),
    );
    return destination == TfDestination.focus
        ? TourAnchor(target: TourTarget.focus, child: item)
        : item;
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onNew, required this.onSearch});

  final VoidCallback onNew;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    return Container(
      constraints: const BoxConstraints(minHeight: desktopTopBarHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: TfSpacing.s5,
        vertical: TfSpacing.s3,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                // The field is a launcher: typing happens in the command
                // palette, which opens on click (and on Ctrl+K from anywhere,
                // the keyboard route, so the field itself stays out of the Tab
                // order like the rest of the top bar's chrome).
                child: TourAnchor(
                  target: TourTarget.search,
                  child: Semantics(
                    key: const ValueKey('shell-search'),
                    button: true,
                    label: l10n.shellSearchHint,
                    excludeSemantics: true,
                    onTap: onSearch,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.text,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onSearch,
                        child: ExcludeFocus(
                          child: IgnorePointer(
                            child: TfSearchField(
                              clearLabel: l10n.shellSearchClear,
                              hintText: l10n.shellSearchHint,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: TfSpacing.s4),
          TourAnchor(
            target: TourTarget.capture,
            child:
                TfButton.primary(label: l10n.shellNewAction, onPressed: onNew),
          ),
        ],
      ),
    );
  }
}
