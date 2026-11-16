/// Choose apps for the blocklist (S-50, P15-T11): the apps the launcher
/// shows, searchable, each a switch that adds or removes a block entry.
/// Only offered where the platform can block apps (Android).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../platform/blocker/blocker_platform.dart';
import 'blocker_controller.dart';
import 'blocker_labels.dart';

Future<void> showBlockerAppPicker(BuildContext context) {
  final c = TfColorSet.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: c.surface,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => const FractionallySizedBox(
      heightFactor: 0.9,
      child: BlockerAppPicker(),
    ),
  );
}

class BlockerAppPicker extends ConsumerStatefulWidget {
  const BlockerAppPicker({super.key});

  @override
  ConsumerState<BlockerAppPicker> createState() => _BlockerAppPickerState();
}

class _BlockerAppPickerState extends ConsumerState<BlockerAppPicker> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  BlockItem? _entryFor(BlockerState s, String package) {
    for (final i in s.list.ofKind(BlockTarget.app)) {
      if (i.mode == BlockMode.block && i.pattern == package) return i;
    }
    return null;
  }

  Future<void> _toggle(LaunchableApp app, bool on) async {
    final controller = ref.read(blockerControllerProvider.notifier);
    final existing =
        _entryFor(ref.read(blockerControllerProvider), app.package);
    if (on && existing == null) {
      await controller.add(app.package, kind: BlockTarget.app);
    } else if (!on && existing != null) {
      await controller.remove(existing.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final secondary =
        text.bodyMedium?.copyWith(color: TfColorSet.of(context).textSecondary);
    final apps = ref.watch(blockerAppsProvider);
    final s = ref.watch(blockerControllerProvider);
    final locked = !s.canEditList;
    final q = _query.trim().toLowerCase();

    Widget message(Widget child) => SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: child,
          ),
        );

    // The header scrolls with the list, so at 2x text on a phone the rows
    // are still reachable; Done stays in view below.
    final Widget body = apps.when(
      loading: () => message(
        Center(
          child: Semantics(
            label: l10n.appblockPickerLoading,
            child: const CircularProgressIndicator(),
          ),
        ),
      ),
      error: (_, __) => message(
        Text(l10n.appblockPickerFailed,
            key: const ValueKey('appblock-picker-failed')),
      ),
      data: (all) {
        final shown = [
          for (final a in all)
            if (q.isEmpty ||
                a.label.toLowerCase().contains(q) ||
                a.package.toLowerCase().contains(q))
              a,
        ];
        if (all.isEmpty) {
          return message(
            Text(l10n.appblockPickerFailed,
                key: const ValueKey('appblock-picker-failed')),
          );
        }
        if (shown.isEmpty) {
          return message(
            Text(l10n.appblockPickerNoMatch,
                key: const ValueKey('appblock-picker-none')),
          );
        }
        return SliverList.builder(
          key: const ValueKey('appblock-picker-list'),
          itemCount: shown.length,
          itemBuilder: (context, i) {
            final app = shown[i];
            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TfSpacing.s5,
                vertical: TfSpacing.s1,
              ),
              child: TfToggle(
                key: ValueKey('appblock-app-${app.package}'),
                value: _entryFor(s, app.package) != null,
                label: l10n.appblockPickerRow(app.label, app.package),
                disabledReason: locked ? l10n.blockerStrictLocked : null,
                onChanged: locked ? null : (on) => _toggle(app, on),
              ),
            );
          },
        );
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TfSpacing.s5,
                    TfSpacing.s5,
                    TfSpacing.s5,
                    TfSpacing.s3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(l10n.appblockPickerTitle,
                            style: text.titleLarge),
                      ),
                      const SizedBox(height: TfSpacing.s2),
                      Text(l10n.appblockPickerBody, style: secondary),
                      const SizedBox(height: TfSpacing.s3),
                      TfSearchField(
                        controller: _search,
                        hintText: l10n.appblockPickerSearch,
                        semanticLabel: l10n.appblockPickerSearch,
                        clearLabel: l10n.appblockPickerClear,
                        onChanged: (v) => setState(() => _query = v),
                        onCleared: () => setState(() {
                          _search.clear();
                          _query = '';
                        }),
                      ),
                    ],
                  ),
                ),
              ),
              body,
            ],
          ),
        ),
        Padding(
          // The sheet keeps clear of the top inset only, so the system
          // navigation bar is added under the Done button.
          padding: EdgeInsets.fromLTRB(
            TfSpacing.s4,
            TfSpacing.s4,
            TfSpacing.s4,
            TfSpacing.s4 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IntrinsicWidth(
              child: TfButton.primary(
                key: const ValueKey('appblock-picker-done'),
                label: l10n.appblockPickerDone,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
