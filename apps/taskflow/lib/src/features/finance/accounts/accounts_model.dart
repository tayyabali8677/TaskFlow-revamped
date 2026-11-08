/// What an account card shows besides the balance, derived from the ledger.
///
/// The count and the last activity come from the live movements of the
/// account (transactions, transfers, contributions and repayments that count),
/// so a voided or corrected row neither inflates the count nor moves the date.
library;

import 'package:tf_domain/tf_domain.dart';

/// Counts and dates of one account's live movements.
final class AccountStats {
  const AccountStats({required this.recordCount, this.lastActivity});

  /// Records that count toward the balance.
  final int recordCount;

  /// The latest date among them, or null when there are none.
  final LocalDate? lastActivity;

  static const empty = AccountStats(recordCount: 0);

  static AccountStats of(Ledger ledger, String accountId) {
    final moves = ledger.movementsOf(accountId);
    LocalDate? last;
    for (final m in moves) {
      if (last == null || m.date > last) last = m.date;
    }
    return AccountStats(recordCount: moves.length, lastActivity: last);
  }
}

/// Kinds an account can have, in the order the form lists them.
const List<String> accountKinds = ['cash', 'bank', 'card', 'wallet'];

/// Moves the account at [index] by [delta] places and returns the id/position
/// pairs that change, or an empty list when it cannot move. Positions are
/// swapped with the neighbour, so every other account keeps its place.
List<({String id, int position})> reorderSwap(
  List<({String id, int position})> accounts,
  int index,
  int delta,
) {
  final other = index + delta;
  if (index < 0 ||
      index >= accounts.length ||
      other < 0 ||
      other >= accounts.length) {
    return const [];
  }
  final a = accounts[index];
  final b = accounts[other];
  // Equal positions (older data) would make a swap a no-op; renumber by index.
  final pa = a.position == b.position ? index : a.position;
  final pb = a.position == b.position ? other : b.position;
  return [(id: a.id, position: pb), (id: b.id, position: pa)];
}
