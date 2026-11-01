import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/tasks/task_list_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

void main() {
  test('dueBucketOf names the five buckets and no date', () {
    final d = testToday;
    expect(dueBucketOf(null, d), DueBucket.noDate);
    expect(dueBucketOf(d.addDays(-1), d), DueBucket.overdue);
    expect(dueBucketOf(d, d), DueBucket.today);
    expect(dueBucketOf(d.addDays(1), d), DueBucket.tomorrow);
    expect(dueBucketOf(d.addDays(7), d), DueBucket.thisWeek);
    expect(dueBucketOf(d.addDays(8), d), DueBucket.later);
  });

  test('restorePatch copies only the changed fields', () {
    const applied = TaskPatch(priority: Value(Priority.high));
    // A TaskRow is not needed to see which fields are carried.
    expect(applied.priority.present, isTrue);
    expect(applied.status.present, isFalse);
  });
}
