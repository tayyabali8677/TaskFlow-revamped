/// Tests for `lib/src/repository/device_provisioning.dart`.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';

void main() {
  late TaskFlowDatabase db;
  late DeviceProvisioning provisioning;

  setUp(() {
    db = openTestDatabase();
    provisioning = DeviceProvisioning(db, wallClock: () => 1700000000000);
  });

  tearDown(() => db.close());

  test('first call creates the device row', () async {
    final id = await provisioning.ensureDevice(
      platform: 'windows',
      label: 'Desk',
    );

    final rows = await db.select(db.device).get();
    expect(rows, hasLength(1));
    expect(rows.single.id, id.toString());
    expect(rows.single.platform, 'windows');
    expect(rows.single.label, 'Desk');
    expect(rows.single.createdAt, 1700000000000);
  });

  test('second call returns the same id and does not rewrite the row',
      () async {
    final first = await provisioning.ensureDevice(
      platform: 'android',
      label: 'Phone',
    );
    final second = await provisioning.ensureDevice(
      platform: 'windows',
      label: 'Different label',
    );

    expect(second.toString(), first.toString());
    final rows = await db.select(db.device).get();
    expect(rows, hasLength(1));
    expect(rows.single.platform, 'android');
    expect(rows.single.label, 'Phone');
  });

  test('concurrent calls produce exactly one row and one id', () async {
    final ids = await Future.wait([
      for (var i = 0; i < 5; i++)
        provisioning.ensureDevice(platform: 'windows', label: 'Desk'),
    ]);

    expect({for (final id in ids) id.toString()}, hasLength(1));
    expect(await db.select(db.device).get(), hasLength(1));
  });

  test('a second provisioning object on the same db sees the existing id',
      () async {
    final first =
        await provisioning.ensureDevice(platform: 'windows', label: 'Desk');
    final again = await DeviceProvisioning(db)
        .ensureDevice(platform: 'windows', label: 'Desk');
    expect(again.toString(), first.toString());
  });

  test('rejects an unknown platform', () async {
    expect(
      () => provisioning.ensureDevice(platform: 'ios', label: 'x'),
      throwsArgumentError,
    );
    expect(await db.select(db.device).get(), isEmpty);
  });
}
