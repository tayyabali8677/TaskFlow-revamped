/// Automations (S-79, S-81, S-82): the rules, the scheduled triggers and the
/// run log under one heading, three tabs. The rule builder (S-80) is its own
/// route (`rule_builder.dart`).
///
/// Everything that is built here runs: rules react to local task writes
/// (`AutomationRunner`), rules with a time and the scheduled triggers run from
/// the automation ticker on the primary device while the app is open, a "send
/// notification" action and a trigger's message are shown through the
/// notification abstraction. A rule or a write is never blocked or rolled
/// back by a rule (`ListenerGuard`).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'automation_logs.dart';
import 'automation_tabs.dart';
import 'rule_list.dart';
import 'scheduled_triggers.dart';

class AutomationsScreen extends ConsumerWidget {
  const AutomationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tab = ref.watch(automationTabProvider);
    final gutter =
        MediaQuery.sizeOf(context).width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    return SingleChildScrollView(
      key: const ValueKey('automations-scroll'),
      padding: EdgeInsets.all(gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.autoTitle,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.autoSubtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: TfColorSet.of(context).textSecondary,
                ),
          ),
          const SizedBox(height: TfSpacing.s5),
          TfTabs(
            semanticLabel: l10n.autoTabsLabel,
            tabs: [
              TfTab(label: l10n.autoTabRules),
              TfTab(label: l10n.autoTabScheduled),
              TfTab(label: l10n.autoTabLogs),
            ],
            selectedIndex: tab.index,
            onChanged: (i) => ref
                .read(automationTabProvider.notifier)
                .select(AutomationTab.values[i]),
          ),
          const SizedBox(height: TfSpacing.s5),
          switch (tab) {
            AutomationTab.rules => const RulesTab(),
            AutomationTab.scheduled => const ScheduledTab(),
            AutomationTab.logs => const LogsTab(),
          },
        ],
      ),
    );
  }
}
