/// The "Repeating" block of a list: a heading, the collapsed older-overdue row
/// and one row per open occurrence. Built as slivers for the Tasks list and as
/// a column for Today.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'occurrence_model.dart';
import 'occurrence_row.dart';

class OccurrenceHeading extends StatelessWidget {
  const OccurrenceHeading(
      {super.key, required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    return Semantics(
      header: true,
      child: Container(
        color: c.surfaceSubtle,
        margin: const EdgeInsets.only(top: TfSpacing.s3),
        padding: const EdgeInsets.symmetric(
          horizontal: TfSpacing.s3,
          vertical: TfSpacing.s3,
        ),
        child: Row(
          children: [
            Icon(TfIcons.recurring,
                size: TfIcons.dense, color: c.textSecondary),
            const SizedBox(width: TfSpacing.s2),
            Flexible(
              child: Text(
                title,
                style: text.labelLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            Text('$count', style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Slivers for [list] (empty when there is nothing to show).
List<Widget> occurrenceSlivers(BuildContext context, OccurrenceList list) {
  if (list.isEmpty) return const [];
  return [
    SliverToBoxAdapter(
      child: OccurrenceHeading(
        title: context.l10n.occSectionTitle,
        count: list.openCount,
      ),
    ),
    if (!list.older.isEmpty)
      SliverToBoxAdapter(child: OlderOverdueRow(older: list.older)),
    SliverList.builder(
      itemCount: list.items.length,
      itemBuilder: (_, i) => OccurrenceRow(
        key: ValueKey('occ-${list.items[i].key}'),
        item: list.items[i],
      ),
    ),
  ];
}

/// The same block as a plain column (Today, whose lists are short).
class OccurrenceColumn extends StatelessWidget {
  const OccurrenceColumn({
    super.key,
    required this.title,
    required this.items,
    this.older,
  });

  final String title;
  final List<OccurrenceItem> items;
  final OlderOverdue? older;

  @override
  Widget build(BuildContext context) {
    final hidden = older?.count ?? 0;
    if (items.isEmpty && hidden == 0) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OccurrenceHeading(title: title, count: items.length + hidden),
        if (older != null && !older!.isEmpty) OlderOverdueRow(older: older!),
        for (final item in items)
          OccurrenceRow(key: ValueKey('occ-${item.key}'), item: item),
      ],
    );
  }
}
