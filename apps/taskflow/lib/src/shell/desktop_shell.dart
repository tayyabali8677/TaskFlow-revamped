import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../l10n/l10n.dart';
import 'capture.dart';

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
      body: FocusTraversalGroup(
        policy: WidgetOrderTraversalPolicy(),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Sidebar(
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
                  _TopBar(
                    onNew: () => launchCapture(context, ref, asSheet: false),
                  ),
                  Expanded(child: widget.navigationShell),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sidebar extends StatefulWidget {
  const _Sidebar({
    required this.expanded,
    required this.canToggle,
    required this.currentIndex,
    required this.onSelect,
    required this.onToggle,
  });

  final bool expanded;
  final bool canToggle;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggle;

  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  final TfRovingFocus _roving = TfRovingFocus();

  static final int _count = TfDestination.values.length;

  @override
  void dispose() {
    _roving.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // Rows are 32px, 40px when text is enlarged so the label still fits.
    final enlarged = MediaQuery.textScalerOf(context).scale(14) > 20;
    final density = enlarged ? TfDensity.comfortable : TfDensity.compact;
    final tabStop = _roving.tabStop(
      count: _count,
      preferred: widget.currentIndex,
      enabled: (_) => true,
    );

    // No width animation: sidebar navigation is deliberately instant
    // (TOKENS section 17.3).
    return Container(
      width: widget.expanded ? desktopSidebarWidth : desktopRailWidth,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.borderDivider)),
      ),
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
                child: widget.expanded
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: TfSpacing.s6,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            l10n.appName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      )
                    : null,
              ),
              Expanded(
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onKeyEvent: (node, event) => _roving.onKey(
                    event,
                    count: _count,
                    enabled: (_) => true,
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
                        for (final (i, destination)
                            in TfDestination.values.indexed) ...[
                          if (i > 0) const SizedBox(height: TfSpacing.s1),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _item(context, i, destination, tabStop),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.canToggle) ...[
                Divider(height: 1, thickness: 1, color: c.borderDivider),
                Padding(
                  padding: const EdgeInsets.all(TfSpacing.s3),
                  child: Align(
                    alignment: widget.expanded
                        ? Alignment.centerRight
                        : Alignment.center,
                    child: TfIconButton(
                      key: const ValueKey('sidebar-toggle'),
                      icon: widget.expanded
                          ? TfIcons.collapseSidebar
                          : TfIcons.expandSidebar,
                      semanticLabel: widget.expanded
                          ? l10n.navCollapseSidebar
                          : l10n.navExpandSidebar,
                      tooltip: widget.expanded
                          ? l10n.navCollapseSidebar
                          : l10n.navExpandSidebar,
                      onPressed: widget.onToggle,
                    ),
                  ),
                ),
              ] else
                const SizedBox(height: TfSpacing.s3),
            ],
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
  ) {
    return TfNavItem.sidebar(
      key: ValueKey('nav-${destination.name}'),
      icon: TfNavDestinationIcon.iconOf(destination),
      label: destinationLabel(context, destination),
      selected: index == widget.currentIndex,
      collapsed: !widget.expanded,
      focusNode: _roving.node(index),
      skipTraversal: index != tabStop,
      onPressed: () => widget.onSelect(index),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onNew});

  final VoidCallback onNew;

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
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                // The command palette is a later phase: the field is shown
                // disabled with its reason rather than pretending to work.
                child: TfSearchField(
                  clearLabel: l10n.shellSearchClear,
                  hintText: l10n.shellSearchHint,
                  semanticLabel: l10n.shellSearchHint,
                  enabled: false,
                  disabledReason: l10n.shellSearchDisabledReason,
                ),
              ),
            ),
          ),
          const SizedBox(width: TfSpacing.s4),
          TfButton.primary(label: l10n.shellNewAction, onPressed: onNew),
        ],
      ),
    );
  }
}
