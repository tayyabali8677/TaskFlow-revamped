/// TaskFlow legacy importer.
///
/// Reads the old app's export, maps it onto the tf_data schema, and reports
/// what it did. Pure Dart.
library;

export 'src/legacy/collections.dart';
export 'src/legacy/v2/legacy_dataset.dart';
export 'src/legacy/v2/legacy_models.dart';
export 'src/probe/export_shape.dart';
export 'src/source/legacy_source.dart';
export 'src/mapping/finance/finance_mapper.dart';
export 'src/mapping/finance/finance_reconciliation.dart';
export 'src/mapping/finance/legacy_balance_oracle.dart';
export 'src/mapping/finance/money_convert.dart';
export 'src/mapping/habits/habits_mapper.dart';
export 'src/mapping/mapping_core.dart';
export 'src/mapping/org_tasks/legacy_time.dart';
export 'src/mapping/org_tasks/org_tasks_mapper.dart';
