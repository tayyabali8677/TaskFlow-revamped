/// Help (S-93): searchable topics, each with a link to the screen it is about.
///
/// A wide window shows the topic list and the open topic side by side; a
/// narrow one (and Android) shows the list, and a topic opens as its own
/// route (`/settings/help?topic=id`) so back returns to the list. The prose
/// lives in the ARB, the keyboard reference is the one generated from the
/// shortcut registry, and the version line reads the real package info.
///
/// "Take the tour" replays the guided tour (S-93, C-53, P15-T08) over the
/// shell; the first-run offer lives in `features/tour`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_router.dart';
import '../../tour/tour_controller.dart';
import '../shortcuts/shortcuts_reference.dart';
import 'help_topics.dart';

/// Window width from which the list and the topic sit side by side.
const double helpTwoPaneWidth = 720;

class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key, this.topicId, this.packageInfo});

  /// The topic to show (`?topic=`); unknown or null shows the list.
  final String? topicId;

  /// Test seam; defaults to the platform's package info.
  final Future<PackageInfo>? packageInfo;

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  late final Future<PackageInfo> _info =
      widget.packageInfo ?? PackageInfo.fromPlatform();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    setState(() => _query = '');
  }

  /// A wide window swaps the topic in place; a narrow one pushes it, so back
  /// returns to the list.
  void _open(HelpTopic topic, {required bool wide}) {
    final location = Uri(
      path: '${destinationPath(TfDestination.settings)}/$helpPath',
      queryParameters: {'topic': topic.id},
    ).toString();
    if (wide) {
      context.go(location);
    } else {
      context.push(location);
    }
  }

  void _backToList() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('${destinationPath(TfDestination.settings)}/$helpPath');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final requested = helpTopicById(widget.topicId);
    final ranked = rankHelpTopics(l10n, _query);
    final searching = _query.trim().isNotEmpty;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= helpTwoPaneWidth;
            final selected =
                requested ?? (ranked.isEmpty ? null : ranked.first);
            final header = [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TfButton.tertiary(
                  label: l10n.helpBack,
                  onPressed: () =>
                      context.go(destinationPath(TfDestination.settings)),
                ),
              ),
              const SizedBox(height: TfSpacing.s3),
              Semantics(
                header: true,
                child:
                    Text(l10n.helpTitle, style: theme.textTheme.headlineLarge),
              ),
              const SizedBox(height: TfSpacing.s3),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: IntrinsicWidth(
                  child: TfButton.secondary(
                    key: const ValueKey('help-tour'),
                    label: l10n.tourHelpStart,
                    onPressed: () =>
                        ref.read(tourControllerProvider.notifier).start(),
                  ),
                ),
              ),
              const SizedBox(height: TfSpacing.s5),
            ];

            if (wide) {
              return Padding(
                padding: const EdgeInsets.all(TfSpacing.s6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...header,
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 300,
                            child: _TopicList(
                              controller: _search,
                              query: _query,
                              searching: searching,
                              topics: ranked,
                              selectedId: selected?.id,
                              info: _info,
                              onChanged: (v) => setState(() => _query = v),
                              onCleared: _clear,
                              onOpen: (t) => _open(t, wide: true),
                            ),
                          ),
                          const SizedBox(width: TfSpacing.s6),
                          Expanded(
                            child: selected == null
                                ? const SizedBox.shrink()
                                : _TopicView(topic: selected),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            if (requested != null) {
              return ListView(
                key: const ValueKey('help-topic'),
                padding: const EdgeInsets.all(TfSpacing.s6),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TfButton.tertiary(
                      label: l10n.helpBackToTopics,
                      onPressed: _backToList,
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s3),
                  _TopicView(topic: requested),
                ],
              );
            }
            return ListView(
              key: const ValueKey('help-list'),
              padding: const EdgeInsets.all(TfSpacing.s6),
              children: [
                ...header,
                _TopicList(
                  controller: _search,
                  query: _query,
                  searching: searching,
                  topics: ranked,
                  selectedId: null,
                  info: _info,
                  onChanged: (v) => setState(() => _query = v),
                  onCleared: _clear,
                  onOpen: (t) => _open(t, wide: false),
                  shrinkWrap: true,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The search box, the topics (grouped, or ranked while searching) and the
/// version line.
class _TopicList extends StatelessWidget {
  const _TopicList({
    required this.controller,
    required this.query,
    required this.searching,
    required this.topics,
    required this.selectedId,
    required this.info,
    required this.onChanged,
    required this.onCleared,
    required this.onOpen,
    this.shrinkWrap = false,
  });

  final TextEditingController controller;
  final String query;
  final bool searching;
  final List<HelpTopic> topics;
  final String? selectedId;
  final Future<PackageInfo> info;
  final ValueChanged<String> onChanged;
  final VoidCallback onCleared;
  final ValueChanged<HelpTopic> onOpen;

  /// Inside a parent list (narrow): size to the content instead of scrolling
  /// on its own.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);

    final rows = <Widget>[];
    if (searching && topics.isEmpty) {
      rows.add(
        TfEmptyState.noResults(
          title: l10n.helpNoMatchTitle(query.trim()),
          message: l10n.helpNoMatchBody,
          clearLabel: l10n.helpNoMatchClear,
          onClear: onCleared,
        ),
      );
    } else if (searching) {
      for (final t in topics) {
        rows.add(_TopicRow(
          topic: t,
          selected: t.id == selectedId,
          onTap: () => onOpen(t),
        ));
      }
    } else {
      HelpGroup? last;
      for (final t in topics) {
        if (t.group != last) {
          last = t.group;
          rows.add(
            Padding(
              padding: const EdgeInsets.only(
                top: TfSpacing.s4,
                bottom: TfSpacing.s2,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  helpGroupTitle(l10n, t.group),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
          );
        }
        rows.add(_TopicRow(
          topic: t,
          selected: t.id == selectedId,
          onTap: () => onOpen(t),
        ));
      }
    }

    final version = FutureBuilder<PackageInfo>(
      future: info,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final String? text = data != null
            ? l10n.helpVersionLine(data.version, data.buildNumber)
            : snapshot.hasError
                ? l10n.helpVersionUnavailable
                : null;
        if (text == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: TfSpacing.s5),
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        );
      },
    );

    final search = TfSearchField(
      controller: controller,
      hintText: l10n.helpSearchHint,
      semanticLabel: l10n.helpSearchLabel,
      clearLabel: l10n.helpSearchClear,
      onChanged: onChanged,
      onCleared: onCleared,
    );

    if (shrinkWrap) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [search, ...rows, version],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        search,
        Expanded(
          child: Semantics(
            label: l10n.helpListLabel,
            child: ListView(children: [...rows, version]),
          ),
        ),
      ],
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({
    required this.topic,
    required this.selected,
    required this.onTap,
  });

  final HelpTopic topic;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TfRadius.md),
        child: Container(
          constraints: const BoxConstraints(minHeight: TfSize.xl),
          padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s3,
            vertical: TfSpacing.s3,
          ),
          decoration: BoxDecoration(
            color: selected ? c.copperSubtle : null,
            borderRadius: BorderRadius.circular(TfRadius.md),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  topic.title(l10n),
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              Icon(
                TfIcons.chevronRight,
                size: TfIcons.standard,
                color: c.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One topic: title, text and its action.
class _TopicView extends StatelessWidget {
  const _TopicView({required this.topic});

  final HelpTopic topic;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final target = topic.target;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              topic.title(l10n),
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: TfSpacing.s3),
          Text(topic.body(l10n), style: theme.textTheme.bodyLarge),
          const SizedBox(height: TfSpacing.s5),
          if (target != null)
            TfButton.secondary(
              label: l10n.helpOpenScreen(target.screenName(l10n)),
              onPressed: () => context.go(target.path),
            ),
          if (topic.opensShortcuts)
            TfButton.secondary(
              label: l10n.helpShortcutsOpen,
              onPressed: () => showShortcutsReference(context),
            ),
        ],
      ),
    );
  }
}
