# tf_domain

TaskFlow's domain layer. **Pure Dart.**

This package must never import Flutter, Drift, or anything from the app. That constraint is the point: the rules that have to be correct live here, they test in milliseconds, and they cannot be accidentally coupled to a widget or a database row.

```
dart pub get
dart test
dart analyze --fatal-infos
```

---

## What is here

| Type | Replaces | Why it exists |
|---|---|---|
| `LocalDate` | `DateTime` used as a calendar date | The old app derived "today" from a UTC instant, so at UTC+5 the day flipped at 5am on some screens and midnight on others |
| `Money` | a JavaScript `number` of rupees | Float arithmetic drifts, and a drifting balance stops matching the transactions that produced it |
| `Hlc`, `HlcClock` | `updatedAt` used for ordering | Device clocks disagree, so wall-clock ordering lets an older edit win |
| `RecurrenceRule` | `lib/recurrence/engine.ts` | Rolling month arithmetic drifted a monthly rule off its anchor day, and range queries walked from the rule's first date every call |
| `RecurrenceSchedule` | `TaskScheduleEntry` handling | Per-occurrence exceptions, so rescheduling one Tuesday does not disturb any other |
| `StreakCalculator` | `lib/utils/streaks.ts` + stored `habit.streak` | A stored counter can disagree with the completions that produced it, and a Mon/Wed/Fri habit was treated as having missed Tuesday |
| `Ledger`, `LedgerEntry` | `lib/db/finance.ts` + stored `account.balance` | Two sources of truth for a balance drifted apart, and `contributeToGoal` silently erased contributions |

Each is small, each replaces a specific bug from `tayyabali8677/TaskFlow`, and each is covered by tests written from the spec rather than from the implementation.

---

## LocalDate

A calendar date. No time, no timezone.

```dart
final today = LocalDate.today();          // device local, never UTC
final due = LocalDate.parse('2026-03-10');
final next = due.addDays(7);
final monthly = LocalDate(2026, 1, 31).addMonths(1);  // 2026-02-28, clamped
```

**All arithmetic runs on an epoch day number** using exact integer conversions. Nothing routes through `DateTime`, so a daylight-saving transition cannot add or lose a day. `DateTime(2026, 3, 8).add(Duration(days: 1))` is 23 hours in some zones and can land back on the same date. `addDays(1)` always advances exactly one calendar day.

`DateTime` appears in exactly one place: `LocalDate.today()`, reading the device's local wall clock. That is the only correct use of it here.

Construction is strict. `LocalDate(2026, 2, 31)` throws rather than silently becoming 3 March the way `DateTime` does, because a recurrence rule that quietly generates the wrong day is worse than one that fails.

`addMonths` **clamps** to the end of a short month. 31 January plus a month is 28 or 29 February. That behaviour is specified, not incidental, because "monthly on the 31st" is a real recurrence rule and February is a real month.

## Money

An exact amount in one currency, counted in the currency's smallest unit.

```dart
const balance = Money(125000, Currency.pkr);   // ₨ 1,250.00
balance.format();                              // '₨ 1,250.00'

const Money(100, Currency.pkr).split(3);       // 34, 33, 33 — sums back to 100
```

`double` cannot represent `0.1` exactly, so money is never a `double` anywhere in TaskFlow.

Decimal places are **per currency**, not assumed to be two. PKR and USD have 2, JPY has 0, KWD has 3. Getting that wrong by one is a factor-of-ten money bug, so it is data rather than a constant.

`split` and `allocate` never lose or invent a unit. A naive divide of 100 by 3 gives three lots of 33 and drops a paisa; over a ledger that is how the books stop balancing.

Mixing currencies throws. There is no implicit exchange rate, and silently treating 100 USD as 100 PKR would be an invisible catastrophe.

**One thing this type does not fix.** The old app's worst money bug was `contributeToGoal` writing `account.balance` directly while `recalcBalance` recomputed it from scratch, so the next recompute erased the contribution. That is an architecture problem, not an arithmetic one, and it is solved by deriving balances from the ledger rather than storing and mutating them. See `docs/specs/04-SYNC-READINESS.md` section 6.1.

## Hlc

A hybrid logical clock, implementing `docs/specs/04-SYNC-READINESS.md` section 5.1.

```dart
final clock = HlcClock(deviceId: '8f2a11d4c0b37e91');
final stamp = clock.issue();
stamp.toString();  // '0193c4e8a1f0-0000-8f2a11d4c0b37e91'
```

**Nothing reads these in v1.** They are written and maintained from schema v1 so cross-device sync can be added later without backfilling identity and ordering across forty tables. Retrofitting that is harder than the sync engine itself.

The canonical form is **exactly 34 characters** of lowercase hex: 12 for physical millis, 4 for a counter, 16 for a device discriminator. Fixed width and lowercase are both load-bearing, so that **byte order equals causal order** and `ORDER BY hlc` in SQLite returns the right answer.

Parsing rejects uppercase rather than normalising it. `'A'` is 0x41 and `'a'` is 0x61, so uppercase sorts first; one uppercase writer would silently corrupt ordering for everyone, and the boundary is the cheap place to catch it.

The clock stays monotonic when the wall clock goes backwards, which happens when a user changes the device date or NTP corrects a drift.

**The rule: `hlc` orders, `updatedAt` displays. They are never swapped.**

## Recurrence

A rule is a formula, not a list. Occurrences are computed on demand, and exceptions live separately.

```dart
final rule = RecurrenceRule(
  frequency: Frequency.monthly,
  startDate: LocalDate.parse('2026-01-31'),
);
rule.preview(4);  // 31 Jan, 28 Feb, 31 Mar, 30 Apr
```

**Two bugs deliberately not ported.**

The old engine advanced a monthly rule with `d.setMonth(d.getMonth() + 1)`. In JavaScript 31 January plus a month is 3 March, because the overflow rolls. The next step then works from 3 March, so the rule drifts off its anchor permanently. Here every occurrence is computed **from the start date by index**, never by stepping from the previous one, so a 31st anchor clamps to 28 February and then returns to 31 March.

The old engine also walked from the rule's first date to the start of the requested range, one occurrence at a time, on every call. A daily rule from 2020 queried in 2030 cost thousands of iterations per render. Here the first index in a range is arithmetic.

Rules can also **end**, on a date or after a count. The old schema had no end condition at all, so every rule ran forever.

### Exceptions

`RecurrenceSchedule` combines a rule with stored `OccurrenceOverride` rows. Only touched occurrences are stored.

Identity is the **scheduled** date, not the rescheduled one. Moving Tuesday's instance to Thursday must not collide with Thursday's own instance, and moving it again must update the same row rather than create a second.

`autoAdvance` carries open past occurrences forward to today, and **collapses** a backlog: ten missed weekdays become one thing due today, not ten. The old `runSmartSkip` advanced each missed occurrence by a single day per run, so a backlog only cleared if the app was opened every day, which is exactly when it was not.

## Streaks

Derived, never stored.

```dart
final result = StreakCalculator(
  schedule: HabitSchedule.onWeekdays({1, 3, 5}),
  completions: completions,
  skips: skips,
).calculate(today: LocalDate.today(), availableShields: 2);
```

The old app kept `habit.streak` and `habit.longestStreak` as columns and updated them on completion, so the number could drift from the history behind it. A schema version exists in that repo purely to add an index so `orderBy('streak')` would stop throwing. Sync makes stored counters worse: two devices each applying a delta to one total silently lose one of them.

### One rule, stated once

Walk backwards from today through **scheduled days only**:

| Day | Effect |
|---|---|
| Completed | counts, keep walking |
| Skipped | no credit, no penalty, keep walking |
| Today, not yet done | no credit, keep walking. The day is not over |
| Missed | spend a shield if one is left, otherwise stop |

That produces the old "the streak must start today or yesterday" behaviour for a daily habit as a **consequence** rather than a special case, and it also gets a Monday/Wednesday/Friday habit right on a Sunday, which the old rule could not express.

Shields and skips differ deliberately. A skip was a decision made at the time, so it counts in the longest streak. A shield is a present-tense resource the user spends, so it bridges the current streak but never retroactively rewrites history.

## Finance ledger

Money records are **append-only facts**. Balances are derived, never stored.

The old app's worst bug was not arithmetic. `contributeToGoal` wrote `account.balance` directly while `recalcBalance` recomputed it from the transactions. Two sources of truth for the same number, so the next recompute silently erased the contribution and the user's money quietly changed.

Here a balance is `openingBalance + sum(live records)`, computed on demand. There is no second source to disagree with.

### Edit and Delete without mutation

Every finance screen offers both. Neither changes anything:

| User sees | Actually | When |
|---|---|---|
| Edit | **Correct**: writes a new record superseding the original, which is retained | It was wrong when entered |
| Reverse | Linked opposite entry. Both stay visible, both count, they net to zero | It really happened, then was undone |
| Delete | **Void**: excluded from totals, retained in the audit view | It should never have existed |

Category and description are **not** money facts, so `reclassify` and `annotate` change them in place and create no new record. Bulk recategorising a year of groceries must not write 200 supersession rows.

`voidedAt` is deliberately not the sync tombstone. `deletedAt` means gone and will be purged; `voidedAt` means this fact does not count but the record of it does. Reconciling against a real bank statement months later needs to see what was voided and when.

Transfer fees are charged separately rather than folded into the transferred amount, so they stay visible in spending analysis.

An unknown account throws rather than returning zero. A plausible-looking zero balance is worse than an error.

---

## Testing

256 tests, all written from the frozen specs rather than from the implementation.

The suite runs in CI under five timezones and must produce identical results in each:

| Zone | Why |
|---|---|
| `UTC` | baseline |
| `Asia/Karachi` | UTC+5, the primary user, no DST |
| `Pacific/Chatham` | UTC+12:45, a 45-minute offset |
| `America/Los_Angeles` | DST in both directions |
| `Pacific/Kiritimati` | UTC+14, furthest ahead |

Run it locally the same way:

```bash
TZ=Pacific/Chatham dart test
```

A calendar-date behaviour that changes with the timezone is a bug, and this matrix is what makes that statement enforceable rather than aspirational.

---

## Rules for this package

1. **No Flutter import. Ever.** Not for a `Color`, not for a `Duration` convenience, not for anything.
2. **No Drift import.** Domain types know nothing about how they are stored.
3. **No feature imports another feature's rules.** Shared logic moves into this package.
4. **Tests are written from the spec**, not from reading the implementation. A test that only restates the code proves nothing.
5. The audit sets a **90% coverage floor** here. There is no floor on presentation code, because this is where the bugs that matter live.
