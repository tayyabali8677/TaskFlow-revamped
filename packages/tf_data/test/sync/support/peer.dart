/// One simulated install: its own in-memory database, real repositories and a
/// [SyncService] on a shared in-memory mailbox hub.
library;

import 'package:drift/drift.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import '../../support/fixture.dart';

/// A [DeviceId] whose clock discriminator is [disc] (16 hex characters, the
/// first one 8, 9, a or b).
DeviceId deviceWithDiscriminator(String disc) {
  assert(disc.length == 16);
  return DeviceId.parse(
    '00000000-0000-7000-${disc.substring(0, 4)}-${disc.substring(4)}',
  );
}

/// Discriminators with distinct two character prefixes, so the task numbers
/// of different peers cannot collide (that fix is a separate task, D14).
const List<String> peerDiscriminators = [
  'a100000000000001',
  'b200000000000002',
  '9300000000000003',
  'a400000000000004',
  'b500000000000005',
];

final class Peer {
  Peer._({
    required this.db,
    required this.device,
    required this.context,
    required this.service,
    this.clock,
  })  : tombstones = TombstoneService(db, context),
        areas = AreaRepository(db, context, TombstoneService(db, context)),
        projects =
            ProjectRepository(db, context, TombstoneService(db, context)),
        tasks = TaskRepository(db, context, TombstoneService(db, context)),
        subtasks =
            SubtaskRepository(db, context, TombstoneService(db, context)),
        tags = TagRepository(db, context, TombstoneService(db, context)),
        taskTags =
            TaskTagRepository(db, context, TombstoneService(db, context)),
        rules = RecurrenceRuleRepository(
          db,
          context,
          TombstoneService(db, context),
        ),
        overrides = RecurrenceOverrideRepository(
          db,
          context,
          TombstoneService(db, context),
        ),
        reminders =
            ReminderRepository(db, context, TombstoneService(db, context)),
        scheduling = SchedulingRepository(db, context),
        focusSessions = FocusSessionRepository(
          db,
          context,
          TombstoneService(db, context),
        ),
        energyZones = EnergyZoneRepository(
          db,
          context,
          TombstoneService(db, context),
        ),
        habits = HabitRepository(db, context, TombstoneService(db, context)),
        routine = RoutineRepository(db, context, TombstoneService(db, context)),
        mood = MoodRepository(db, context, TombstoneService(db, context)),
        sleep = SleepRepository(db, context, TombstoneService(db, context)),
        gratitude =
            GratitudeRepository(db, context, TombstoneService(db, context)),
        wellnessDays =
            WellnessDayRepository(db, context, TombstoneService(db, context)),
        goals = GoalRepository(db, context, TombstoneService(db, context)),
        milestones =
            MilestoneRepository(db, context, TombstoneService(db, context)),
        rituals = RitualRepository(db, context, TombstoneService(db, context)),
        reviews = WeeklyReviewRepository(
          db,
          context,
          TombstoneService(db, context),
          TaskRepository(db, context, TombstoneService(db, context)),
        ),
        noteFolders =
            NoteFolderRepository(db, context, TombstoneService(db, context)),
        notes = NoteRepository(db, context, TombstoneService(db, context)),
        noteVersions =
            NoteVersionRepository(db, context, TombstoneService(db, context)),
        noteLinks =
            NoteLinkRepository(db, context, TombstoneService(db, context)),
        reading = ReadingRepository(
          db,
          context,
          TombstoneService(db, context),
          TaskRepository(db, context, TombstoneService(db, context)),
        ),
        templates =
            TemplateRepository(db, context, TombstoneService(db, context)),
        templateApplier = TemplateApplier(
          db,
          TemplateRepository(db, context, TombstoneService(db, context)),
          TaskRepository(db, context, TombstoneService(db, context)),
          ProjectRepository(db, context, TombstoneService(db, context)),
          MilestoneRepository(db, context, TombstoneService(db, context)),
          NoteRepository(db, context, TombstoneService(db, context)),
        ),
        accounts =
            AccountRepository(db, context, TombstoneService(db, context)),
        fcats = FinanceCategoryRepository(
          db,
          context,
          TombstoneService(db, context),
        ),
        txs = TransactionRepository(db, context),
        xfers = TransferRepository(db, context),
        savings = SavingsRepository(db, context, TombstoneService(db, context)),
        debts = DebtRepository(db, context, TombstoneService(db, context)),
        budgets = BudgetRepository(db, context, TombstoneService(db, context)),
        customFields =
            CustomFieldRepository(db, context, TombstoneService(db, context)),
        assignees =
            AssigneeRepository(db, context, TombstoneService(db, context)),
        votes = VoteRepository(db, context, TombstoneService(db, context)),
        relations =
            TaskRelationRepository(db, context, TombstoneService(db, context)),
        awards = RpgAwardRepository(db, context),
        whiteboards =
            WhiteboardRepository(db, context, TombstoneService(db, context)),
        autoRules = AutomationRuleRepository(
            db, context, TombstoneService(db, context)),
        autoLogs = AutomationLogRepository(db, context),
        activity = ActivityRepository(db, context),
        subjects =
            SubjectRepository(db, context, TombstoneService(db, context)),
        assignments =
            AssignmentRepository(db, context, TombstoneService(db, context)),
        exams = ExamRepository(db, context, TombstoneService(db, context)),
        studyLogs =
            StudyLogRepository(db, context, TombstoneService(db, context)),
        widgets = DashboardWidgetRepository(
          db,
          context,
          TombstoneService(db, context),
        ),
        scheduledTriggers = ScheduledTriggerRepository(
          db,
          context,
          TombstoneService(db, context),
          MemoryPreferenceStore(),
        ),
        fileStore = MemoryFileStore(),
        ledger = LedgerReadModel(db) {
    awarder = RpgAwarder(
      db,
      awards,
      now: () => DateTime.fromMillisecondsSinceEpoch(context.nowMillis),
    );
    sprints = SprintRepository(
      db,
      context,
      TombstoneService(db, context),
      onCompleted: (sprint) async {
        await awarder.sprintCompleted(sprint);
      },
    );
    programs = RpgProgramRepository(
      db,
      context,
      TombstoneService(db, context),
      awarder: awarder,
    );
    fileRepo = FileRepository(db, context, fileStore, tombstones);
    receipts = ReceiptRepository(db, context, fileRepo, tombstones);
  }

  static Future<Peer> open({
    required String discriminator,
    required InMemoryMailboxHub hub,
    required TestClock clock,
    GcPolicy gc = const GcPolicy(),
    TaskFlowDatabase? database,
    int? schemaVersion,
  }) =>
      openWith(
        discriminator: discriminator,
        mailbox: hub.mailbox(discriminator),
        wallMs: clock.call,
        clock: clock,
        gc: gc,
        database: database,
        schemaVersion: schemaVersion,
      );

  /// Like [open] for any mailbox and wall clock (the simulator's).
  static Future<Peer> openWith({
    required String discriminator,
    required Mailbox mailbox,
    required int Function() wallMs,
    TestClock? clock,
    GcPolicy gc = const GcPolicy(),
    TaskFlowDatabase? database,
    int? schemaVersion,
  }) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = database ?? openTestDatabase();
    final device = deviceWithDiscriminator(discriminator);
    final context = SyncContext(deviceId: device, wallClock: wallMs);
    final service = await SyncService.create(
      db: db,
      context: context,
      mailbox: mailbox,
      wallMs: wallMs,
      label: discriminator,
      platform: 'test',
      gc: gc,
      schemaVersion: schemaVersion,
    );
    return Peer._(
      db: db,
      device: device,
      context: context,
      service: service,
      clock: clock,
    );
  }

  final TaskFlowDatabase db;
  final DeviceId device;
  final SyncContext context;
  final SyncService service;
  final TestClock? clock;
  final TombstoneService tombstones;
  final AreaRepository areas;
  final ProjectRepository projects;
  final TaskRepository tasks;
  final SubtaskRepository subtasks;
  final TagRepository tags;
  final TaskTagRepository taskTags;
  final RecurrenceRuleRepository rules;
  final RecurrenceOverrideRepository overrides;
  final ReminderRepository reminders;
  final SchedulingRepository scheduling;
  final FocusSessionRepository focusSessions;
  final EnergyZoneRepository energyZones;
  final HabitRepository habits;
  final RoutineRepository routine;
  final MoodRepository mood;
  final SleepRepository sleep;
  final GratitudeRepository gratitude;
  final WellnessDayRepository wellnessDays;
  final GoalRepository goals;
  final MilestoneRepository milestones;
  final RitualRepository rituals;
  final WeeklyReviewRepository reviews;
  final NoteFolderRepository noteFolders;
  final NoteRepository notes;
  final NoteVersionRepository noteVersions;
  final NoteLinkRepository noteLinks;
  final ReadingRepository reading;
  final TemplateRepository templates;
  final TemplateApplier templateApplier;
  final AccountRepository accounts;
  final FinanceCategoryRepository fcats;
  final TransactionRepository txs;
  final TransferRepository xfers;
  final SavingsRepository savings;
  final DebtRepository debts;
  final BudgetRepository budgets;
  final CustomFieldRepository customFields;
  final AssigneeRepository assignees;
  final VoteRepository votes;
  final TaskRelationRepository relations;
  final RpgAwardRepository awards;
  final WhiteboardRepository whiteboards;
  final AutomationRuleRepository autoRules;
  final AutomationLogRepository autoLogs;
  final ActivityRepository activity;
  final SubjectRepository subjects;
  final AssignmentRepository assignments;
  final ExamRepository exams;
  final StudyLogRepository studyLogs;
  final DashboardWidgetRepository widgets;
  final ScheduledTriggerRepository scheduledTriggers;
  late final RpgAwarder awarder;
  late final SprintRepository sprints;
  late final RpgProgramRepository programs;
  final MemoryFileStore fileStore;
  final LedgerReadModel ledger;
  late final FileRepository fileRepo;
  late final ReceiptRepository receipts;

  String get id => service.deviceId;

  Future<void> close() => db.close();

  /// Every row of the enabled tables, including tombstones, as plain maps in
  /// a stable order. Two peers that converged have equal dumps apart from
  /// the row envelope's `updated_at` / `last_device_id`, which the caller
  /// can drop with [dump]'s `envelope: false`.
  Future<List<String>> dump({bool envelope = true}) async {
    final out = <String>[];
    for (final spec in syncEnabledTables) {
      final rows =
          await db.customSelect('SELECT * FROM ${spec.name} ORDER BY id').get();
      for (final r in rows) {
        final data = Map<String, Object?>.of(r.data);
        if (!envelope) {
          data
            ..remove('updated_at')
            ..remove('last_device_id')
            ..remove('hlc');
        }
        out.add('${spec.name} ${canonicalJson(data)}');
      }
    }
    return out;
  }

  Future<int> count(String sql) async =>
      (await db.customSelect(sql).getSingle()).read<int>('n');
}
