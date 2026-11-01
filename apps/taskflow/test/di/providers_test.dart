import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

ProviderContainer containerFor(TaskFlowDatabase db) => ProviderContainer(
      overrides: [databaseProvider.overrideWith((ref) async => db)],
    );

void main() {
  late TaskFlowDatabase db;

  setUp(() => db = TaskFlowDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('deviceProvider yields a stable id across two container lifetimes',
      () async {
    final first = containerFor(db);
    final id1 = await first.read(deviceProvider.future);
    first.dispose();

    final second = containerFor(db);
    addTearDown(second.dispose);
    final id2 = await second.read(deviceProvider.future);

    expect(id2.toString(), id1.toString());
    expect(await db.select(db.device).get(), hasLength(1));
  });

  test('device row records the platform of the platformKindProvider', () async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        platformKindProvider.overrideWithValue(TfPlatformKind.android),
      ],
    );
    addTearDown(container.dispose);

    await container.read(deviceProvider.future);

    expect((await db.select(db.device).getSingle()).platform, 'android');
  });

  test('syncContextProvider is a single instance using the device id',
      () async {
    final container = containerFor(db);
    addTearDown(container.dispose);

    final a = await container.read(syncContextProvider.future);
    final b = await container.read(syncContextProvider.future);
    final id = await container.read(deviceProvider.future);

    expect(identical(a, b), isTrue);
    expect(a.deviceId.toString(), id.toString());
  });

  test('syncContextProvider seeds the clock from the newest stored HLC',
      () async {
    final future = Hlc(
      millis: DateTime.utc(2099).millisecondsSinceEpoch,
      counter: 5,
      deviceId: 'abcdef0123456789',
    );
    await db.customStatement(
      "INSERT INTO areas (id, hlc, updated_at, last_device_id, name, position, archived) "
      "VALUES ('a1', ?, 1, 'd', 'A', 0, 0)",
      [future.toString()],
    );
    final container = containerFor(db);
    addTearDown(container.dispose);
    final sync = await container.read(syncContextProvider.future);
    expect(sync.stamp().hlc > future, isTrue);
  });

  test('every repository provider constructs once bootstrapped', () async {
    final container = containerFor(db);
    addTearDown(container.dispose);
    await container.read(syncContextProvider.future);

    expect(container.read(tombstoneServiceProvider), isA<TombstoneService>());
    expect(container.read(taskRepositoryProvider), isA<TaskRepository>());
    expect(container.read(areaRepositoryProvider), isA<AreaRepository>());
    expect(container.read(projectRepositoryProvider), isA<ProjectRepository>());
    expect(container.read(subtaskRepositoryProvider), isA<SubtaskRepository>());
    expect(container.read(tagRepositoryProvider), isA<TagRepository>());
    expect(
      container.read(taskTagRepositoryProvider),
      isA<TaskTagRepository>(),
    );
    expect(
      identical(
        container.read(taskRepositoryProvider),
        container.read(taskRepositoryProvider),
      ),
      isTrue,
    );
  });

  test('a repository written through the container stamps with the device',
      () async {
    final container = containerFor(db);
    addTearDown(container.dispose);
    await container.read(syncContextProvider.future);

    final task =
        await container.read(taskRepositoryProvider).create(title: 'Via DI');

    final id = await container.read(deviceProvider.future);
    expect(task.lastDeviceId, id.toString());
  });

  group('platformKindFor', () {
    test('android is android, everything else is desktop', () {
      expect(platformKindFor(TargetPlatform.android), TfPlatformKind.android);
      expect(platformKindFor(TargetPlatform.windows), TfPlatformKind.desktop);
      expect(platformKindFor(TargetPlatform.linux), TfPlatformKind.desktop);
      expect(platformKindFor(TargetPlatform.macOS), TfPlatformKind.desktop);
    });
  });

  group('todayProvider', () {
    testWidgets('is the local calendar date and rolls over at midnight',
        (tester) async {
      var now = DateTime(2026, 11, 1, 23, 59, 30);
      final container = ProviderContainer(
        overrides: [clockProvider.overrideWithValue(() => now)],
      );

      expect(container.read(todayProvider), LocalDate(2026, 11, 1));

      now = DateTime(2026, 11, 2, 0, 0, 1);
      await tester.pump(const Duration(seconds: 31));

      expect(container.read(todayProvider), LocalDate(2026, 11, 2));
      // Disposed inside the test: the provider's midnight timer must be gone
      // before the binding checks for pending timers.
      container.dispose();
    });

    test('does not use UTC: a late-evening local time stays on its date', () {
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => DateTime(2026, 1, 31, 23, 30)),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(todayProvider), LocalDate(2026, 1, 31));
    });
  });
}
