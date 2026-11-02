/// The smart view tabs (All, Inbox, Today, Upcoming, Anytime, Someday) with
/// live counts. The counts come from SQL and are never stored.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

const List<SmartView> smartViewOrder = [
  SmartView.all,
  SmartView.inbox,
  SmartView.today,
  SmartView.upcoming,
  SmartView.anytime,
  SmartView.someday,
];

String smartViewName(AppLocalizations l10n, SmartView view) => switch (view) {
      SmartView.all => l10n.tasklistTabAll,
      SmartView.inbox => l10n.tasklistTabInbox,
      SmartView.today => l10n.tasklistTabToday,
      SmartView.upcoming => l10n.tasklistTabUpcoming,
      SmartView.anytime => l10n.tasklistTabAnytime,
      SmartView.someday => l10n.tasklistTabSomeday,
    };

class SmartViewTabs extends StatelessWidget {
  const SmartViewTabs({
    super.key,
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  final SmartView selected;

  /// Null while the counts load: the tabs show no number rather than a 0.
  final Map<SmartView, int>? counts;
  final ValueChanged<SmartView> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfTabs(
      semanticLabel: l10n.tasklistTabsLabel,
      selectedIndex: smartViewOrder.indexOf(selected),
      onChanged: (i) => onChanged(smartViewOrder[i]),
      tabs: [
        for (final v in smartViewOrder)
          TfTab(
            label: smartViewName(l10n, v),
            count: counts == null || (counts![v] ?? 0) == 0
                ? null
                : '${counts![v]}',
          ),
      ],
    );
  }
}
