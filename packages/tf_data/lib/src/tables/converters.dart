/// Type converters between domain value types and SQLite storage types.
///
/// These exist so a repository never hands a raw `String` to the domain, and
/// never hands a `DateTime` to the database. The conversion is one place, it is
/// tested, and a malformed value fails at the boundary rather than propagating.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

/// [LocalDate] as a `YYYY-MM-DD` string.
///
/// Stored as TEXT rather than an epoch-day integer for two reasons. ISO dates
/// sort lexicographically in exactly calendar order, so indexes and `BETWEEN`
/// work unchanged; and the stored value is the same string that feeds
/// deterministic id derivation, so an id and the row it identifies cannot
/// disagree about what day they mean.
///
/// Crucially this is a **calendar date with no instant**, so it cannot shift
/// with a timezone. The old app stored dates as UTC instants, which is why the
/// day flipped at 5am for a user at UTC+5.
class LocalDateConverter extends TypeConverter<LocalDate, String> {
  const LocalDateConverter();

  @override
  LocalDate fromSql(String fromDb) => LocalDate.parse(fromDb);

  @override
  String toSql(LocalDate value) => value.toString();
}

/// [Hlc] as its canonical 34-character lowercase hex form.
///
/// The fixed width and lowercase are load-bearing: they are what make byte
/// order equal causal order, so `ORDER BY hlc` in SQLite returns the right
/// answer. Parsing rejects anything else rather than repairing it.
class HlcConverter extends TypeConverter<Hlc, String> {
  const HlcConverter();

  @override
  Hlc fromSql(String fromDb) => Hlc.parse(fromDb);

  @override
  String toSql(Hlc value) => value.toString();
}

/// [Currency] as its ISO 4217 code.
///
/// The decimal places live in the [Currency] constant, not in the database, so
/// a JPY amount cannot be read back as if it had two decimal places. Getting
/// that wrong is a factor-of-ten money bug.
class CurrencyConverter extends TypeConverter<Currency, String> {
  const CurrencyConverter();

  @override
  Currency fromSql(String fromDb) => Currency.byCode(fromDb);

  @override
  String toSql(Currency value) => value.code;
}

/// [TaskStatus] as its stable database string.
///
/// The enum's `dbValue`, never its index. An index would renumber the moment
/// someone inserts a status into the middle of the enum, silently rewriting
/// the meaning of every stored row.
class TaskStatusConverter extends TypeConverter<TaskStatus, String> {
  const TaskStatusConverter();

  @override
  TaskStatus fromSql(String fromDb) => TaskStatus.fromDb(fromDb);

  @override
  String toSql(TaskStatus value) => value.dbValue;
}

/// [Priority] as its stable database string, for the same reason.
class PriorityConverter extends TypeConverter<Priority, String> {
  const PriorityConverter();

  @override
  Priority fromSql(String fromDb) => Priority.fromDb(fromDb);

  @override
  String toSql(Priority value) => value.dbValue;
}
