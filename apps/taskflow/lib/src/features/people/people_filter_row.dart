/// The person filter and the vote sort of the Tasks workspace (S-07, S-11).
/// Shown only when there is a person or a vote to filter by, so a person who
/// never uses either never sees it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'people_providers.dart';

class PeopleFilterRow extends ConsumerWidget {
  const PeopleFilterRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final people = ref.watch(peopleProvider).value ?? PeopleList.empty;
    final votes = ref.watch(voteCountsProvider).value ?? const {};
    final filter = ref.watch(peopleFilterProvider);
    final notifier = ref.read(peopleFilterProvider.notifier);
    // A person deleted while selected stops filtering.
    if (filter.assigneeId != null &&
        people.byId(filter.assigneeId) == null &&
        ref.watch(peopleProvider).hasValue) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => notifier.set(filter.copyWith(assigneeId: null)),
      );
    }
    if (people.people.isEmpty && votes.isEmpty && !filter.isActive) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: TfSpacing.s3),
      child: Wrap(
        key: const ValueKey('people-filter-row'),
        spacing: TfSpacing.s2,
        runSpacing: TfSpacing.s2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final p in people.people)
            TfChip.selectable(
              label: p.name,
              selected: filter.assigneeId == p.id,
              onSelectedChanged: (on) => notifier.set(
                filter.copyWith(assigneeId: on ? p.id : null),
              ),
            ),
          TfChip.selectable(
            label: l10n.peopleSortByVotes,
            selected: filter.byVotes,
            onSelectedChanged: (on) =>
                notifier.set(filter.copyWith(byVotes: on)),
          ),
        ],
      ),
    );
  }
}
