import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/core/security/sqlcipher_helper.dart';
import 'dao/duty_sessions_dao.dart';
import 'dao/patrol_sessions_dao.dart';
import 'dao/patrol_events_dao.dart';
import 'dao/checkpoints_dao.dart';
import 'dao/routes_dao.dart';
import 'dao/schedules_dao.dart';
import 'dao/incidents_dao.dart';
import 'dao/incident_priorities_dao.dart';
import 'dao/outbox_dao.dart';
import 'dao/media_assets_dao.dart';
import 'dao/sync_state_dao.dart';
import 'dao/users_dao.dart';
import 'dao/outbox_uploads_dao.dart';
import 'dao/qr_signing_keys_dao.dart';
import 'dao/checkpoint_qr_codes_dao.dart';
import 'dao/checkpoint_checklist_items_dao.dart';
import 'dao/building_directory_dao.dart';
import 'dao/patrol_findings_dao.dart';

part 'app_database.g.dart';

/// Users table
class Users extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get username => text()();
  TextColumn get email => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get role => text()();
  TextColumn get status => text()();
  TextColumn get passwordHash => text().named('password_hash').nullable()();
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Devices table
class Devices extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().named('user_id')();
  TextColumn get deviceUuid => text().named('device_uuid')();
  TextColumn get deviceName => text().named('device_name')();
  TextColumn get platform => text()();
  TextColumn get fcmToken => text().named('fcm_token').nullable()();
  TextColumn get publicKey => text().named('public_key').nullable()();
  TextColumn get status => text()();
  DateTimeColumn get registeredAt => dateTime().named('registered_at')();
  DateTimeColumn get lastSeenAt => dateTime().named('last_seen_at')();
  DateTimeColumn get revokedAt => dateTime().named('revoked_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Duty Sessions table
class DutySessions extends Table {
  TextColumn get id => text()();
  TextColumn get assignmentId => text().named('assignment_id')();
  TextColumn get guardUserId => text().named('guard_user_id')();
  TextColumn get deviceId => text().named('device_id')();
  TextColumn get status => text()();
  DateTimeColumn get checkInServerAt => dateTime().named('check_in_server_at').nullable()();
  DateTimeColumn get checkOutServerAt => dateTime().named('check_out_server_at').nullable()();
  DateTimeColumn get checkInDeviceAt => dateTime().named('check_in_device_at').nullable()();
  DateTimeColumn get checkOutDeviceAt => dateTime().named('check_out_device_at').nullable()();
  DateTimeColumn get syncedAt => dateTime().named('synced_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Patrol Sessions table
class PatrolSessions extends Table {
  TextColumn get id => text()();
  TextColumn get dutySessionId => text().named('duty_session_id')();
  TextColumn get guardUserId => text().named('guard_user_id')();
  TextColumn get assignmentId => text().named('assignment_id')();
  TextColumn get routeId => text().named('route_id')();
  IntColumn get routeVersionSnapshot => integer().named('route_version_snapshot')();
  IntColumn get runNumber => integer().named('run_number').withDefault(const Constant(1))();
  TextColumn get sequenceModeSnapshot => text().named('sequence_mode_snapshot')();
  TextColumn get status => text()();
  DateTimeColumn get startedAtServer => dateTime().named('started_at_server').nullable()();
  DateTimeColumn get completedAtServer => dateTime().named('completed_at_server').nullable()();
  DateTimeColumn get startedAtDevice => dateTime().named('started_at_device').nullable()();
  DateTimeColumn get completedAtDevice => dateTime().named('completed_at_device').nullable()();
  DateTimeColumn get syncedAt => dateTime().named('synced_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Patrol Events table
class PatrolEvents extends Table {
  TextColumn get id => text()();
  TextColumn get patrolSessionId => text().named('patrol_session_id')();
  TextColumn get checkpointId => text().named('checkpoint_id')();
  TextColumn get eventType => text().named('event_type')();
  IntColumn get sequenceOrder => integer().named('sequence_order')();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  RealColumn get gpsAccuracyM => real().named('gps_accuracy_m').nullable()();
  TextColumn get photoPath => text().named('photo_path').nullable()();
  TextColumn get photoSha256 => text().named('photo_sha256').nullable()();
  TextColumn get selfiePath => text().named('selfie_path').nullable()();
  TextColumn get selfieSha256 => text().named('selfie_sha256').nullable()();
  TextColumn get faceResult => text().named('face_result').nullable()();
  TextColumn get faceLiveness => text().named('face_liveness').nullable()();
  TextColumn get faceModelVersion => text().named('face_model_version').nullable()();
  DateTimeColumn get occurredAtDevice => dateTime().named('occurred_at_device')();
  DateTimeColumn get occurredAtServer => dateTime().named('occurred_at_server').nullable()();
  DateTimeColumn get syncedAt => dateTime().named('synced_at').nullable()();
  TextColumn get idempotencyKey => text().named('idempotency_key')();
  // New columns for v2
  IntColumn get localSequence => integer().named('local_sequence').nullable()();
  TextColumn get payloadHash => text().named('payload_hash').nullable()();
  DateTimeColumn get recordedAtDevice => dateTime().named('recorded_at_device').nullable()();
  TextColumn get deviceTimezone => text().named('device_timezone').nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE (idempotency_key)'];
}

/// Checkpoints table
class Checkpoints extends Table {
  TextColumn get id => text()();
  TextColumn get zoneId => text().named('zone_id')();
  TextColumn get roomId => text().named('room_id').nullable()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  BoolColumn get requiresPhoto => boolean().named('requires_photo').withDefault(const Constant(false))();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  RealColumn get gpsRadiusM => real().named('gps_radius_m').nullable()();
  BoolColumn get isActive => boolean().named('is_active').withDefault(const Constant(true))();
  TextColumn get qrPublicKey => text().named('qr_public_key').nullable()();
  IntColumn get qrKeyVersion => integer().named('qr_key_version').nullable()();
  IntColumn get qrValidityDays => integer().named('qr_validity_days').nullable()();
  IntColumn get qrGraceDays => integer().named('qr_grace_days').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Per-checkpoint checklist items synced from the server.
class CheckpointChecklistItems extends Table {
  TextColumn get id => text()();
  TextColumn get checkpointId => text().named('checkpoint_id')();
  TextColumn get itemKey => text().named('item_key')();
  TextColumn get label => text()();
  TextColumn get description => text().nullable()();
  BoolColumn get isRequired => boolean().named('is_required').withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().named('sort_order').withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().named('is_active').withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Zones table
class Zones extends Table {
  TextColumn get id => text()();
  TextColumn get buildingId => text().named('building_id')();
  TextColumn get code => text()();
  TextColumn get name => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Buildings table
class Buildings extends Table {
  TextColumn get id => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Floors synced from the server's building directory.
class BuildingFloors extends Table {
  TextColumn get id => text()();
  TextColumn get buildingId => text().named('building_id')();
  TextColumn get floorCode => text().named('floor_code')();
  IntColumn get floorNumber => integer().named('floor_number')();
  TextColumn get name => text()();
  RealColumn get elevationM => real().named('elevation_m').nullable()();
  RealColumn get floorHeightM => real().named('floor_height_m').nullable()();
  TextColumn get verificationStatus =>
      text().named('verification_status').withDefault(const Constant('draft'))();
  BoolColumn get isActive =>
      boolean().named('is_active').withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Rooms synced from the server's building directory.
class BuildingRooms extends Table {
  TextColumn get id => text()();
  TextColumn get floorId => text().named('floor_id')();
  TextColumn get roomCode => text().named('room_code')();
  TextColumn get name => text()();
  TextColumn get aliases => text().withDefault(const Constant('[]'))();
  TextColumn get roomType => text().named('room_type').nullable()();
  RealColumn get areaM2 => real().named('area_m2').nullable()();
  BoolColumn get isRestricted =>
      boolean().named('is_restricted').withDefault(const Constant(false))();
  TextColumn get verificationStatus =>
      text().named('verification_status').withDefault(const Constant('draft'))();
  BoolColumn get isActive =>
      boolean().named('is_active').withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Routes table
class Routes extends Table {
  TextColumn get id => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get sequenceMode => text().named('sequence_mode')();
  IntColumn get selfieMin => integer().named('selfie_min').withDefault(const Constant(0))();
  IntColumn get selfieMax => integer().named('selfie_max').withDefault(const Constant(0))();
  TextColumn get selfieChallenges => text().named('selfie_challenges').withDefault(const Constant('[]'))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get createdByUserId => text().named('created_by_user_id')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Route Checkpoints table
class RouteCheckpoints extends Table {
  TextColumn get id => text()();
  TextColumn get routeId => text().named('route_id')();
  TextColumn get checkpointId => text().named('checkpoint_id')();
  IntColumn get sequenceOrder => integer().named('sequence_order')();
  BoolColumn get isRequired => boolean().named('is_required').withDefault(const Constant(true))();
  BoolColumn get photoRequired => boolean().named('photo_required').withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Shifts table
class Shifts extends Table {
  TextColumn get id => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get startsAt => text().named('starts_at')();
  TextColumn get endsAt => text().named('ends_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Schedules table
class Schedules extends Table {
  TextColumn get id => text()();
  TextColumn get shiftId => text().named('shift_id')();
  DateTimeColumn get dutyDate => dateTime().named('duty_date')();
  DateTimeColumn get startsAt => dateTime().named('starts_at')();
  DateTimeColumn get endsAt => dateTime().named('ends_at')();
  IntColumn get earlyStartMinutes => integer().named('early_start_minutes').withDefault(const Constant(30))();
  IntColumn get lateGraceMinutes => integer().named('late_grace_minutes').withDefault(const Constant(30))();
  TextColumn get status => text()();
  TextColumn get createdByUserId => text().named('created_by_user_id')();
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Assignments table
class Assignments extends Table {
  TextColumn get id => text()();
  TextColumn get scheduleId => text().named('schedule_id')();
  TextColumn get guardUserId => text().named('guard_user_id')();
  TextColumn get routeId => text().named('route_id')();
  DateTimeColumn get windowStartAt => dateTime().named('window_start_at')();
  DateTimeColumn get windowEndAt => dateTime().named('window_end_at')();
  IntColumn get expectedPatrolCount => integer().named('expected_patrol_count').withDefault(const Constant(1))();
  TextColumn get status => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Assignment routes table: ordered routes and targets for an assignment.
/// Sync pull replaces these rows from the assignment payload's `routes[]`.
class AssignmentRoutes extends Table {
  TextColumn get assignmentId => text().named('assignment_id')();
  TextColumn get routeId => text().named('route_id')();
  TextColumn get routeName => text().named('route_name')();
  IntColumn get expectedPatrolCount =>
      integer().named('expected_patrol_count').withDefault(const Constant(1))();
  IntColumn get sortOrder => integer().named('sort_order').withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {assignmentId, routeId};
}

/// Incidents table
class Incidents extends Table {
  TextColumn get id => text()();
  TextColumn get reportNumber => text().named('report_number').nullable()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  TextColumn get status => text()();
  TextColumn get priorityId => text().named('priority_id').nullable()();
  TextColumn get categoryId => text().named('category_id').nullable()();
  TextColumn get reporterUserId => text().named('reporter_user_id')();
  TextColumn get reporterName => text().named('reporter_name').nullable()();
  TextColumn get dutySessionId => text().named('duty_session_id').nullable()();
  TextColumn get patrolSessionId => text().named('patrol_session_id').nullable()();
  TextColumn get checkpointId => text().named('checkpoint_id').nullable()();
  TextColumn get buildingId => text().named('building_id').nullable()();
  TextColumn get zoneId => text().named('zone_id').nullable()();
  TextColumn get roomId => text().named('room_id').nullable()();
  DateTimeColumn get occurredAtDevice => dateTime().named('occurred_at_device').nullable()();
  DateTimeColumn get reportedAtDevice => dateTime().named('reported_at_device').nullable()();
  DateTimeColumn get receivedAtServer => dateTime().named('received_at_server').nullable()();
  RealColumn get latitude => real().named('latitude').nullable()();
  RealColumn get longitude => real().named('longitude').nullable()();
  RealColumn get gpsAccuracyM => real().named('gps_accuracy_m').nullable()();
  DateTimeColumn get resolvedAt => dateTime().named('resolved_at').nullable()();
  DateTimeColumn get closedAt => dateTime().named('closed_at').nullable()();
  TextColumn get acknowledgementState =>
      text().named('acknowledgement_state').withDefault(const Constant('none'))();
  BoolColumn get canAcknowledge =>
      boolean().named('can_acknowledge').withDefault(const Constant(false))();
  DateTimeColumn get acknowledgedAtDevice =>
      dateTime().named('acknowledged_at_device').nullable()();
  TextColumn get acknowledgementError =>
      text().named('acknowledgement_error').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Outbox table
class Outbox extends Table {
  TextColumn get id => text()();
  TextColumn get eventType => text().named('event_type')();
  TextColumn get payloadJson => text().named('payload_json')();
  TextColumn get idempotencyKey => text().named('idempotency_key')();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().named('last_error').nullable()();
  TextColumn get errorCode => text().named('error_code').nullable()();
  DateTimeColumn get archivedAt => dateTime().named('archived_at').nullable()();
  TextColumn get archiveReason => text().named('archive_reason').nullable()();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get sentAt => dateTime().named('sent_at').nullable()();
  // New columns for v2
  IntColumn get localSequence => integer().named('local_sequence').nullable()();
  TextColumn get payloadHash => text().named('payload_hash').nullable()();
  DateTimeColumn get recordedAtDevice => dateTime().named('recorded_at_device').nullable()();
  TextColumn get deviceTimezone => text().named('device_timezone').nullable()();
  IntColumn get schemaVersion => integer().named('schema_version').withDefault(const Constant(1))();
  TextColumn get syncBatchId => text().named('sync_batch_id').nullable()();

  @override
  List<String> get customConstraints => ['UNIQUE (idempotency_key)'];

  @override
  Set<Column> get primaryKey => {id};
}

/// Patrol findings captured on device: light findings that stay separate from
/// incidents until an admin promotes them.
class PatrolFindings extends Table {
  /// Client generated finding UUID, also used as the finding idempotency key.
  TextColumn get id => text()();
  TextColumn get patrolSessionId => text().named('patrol_session_id')();
  TextColumn get checkpointId => text().named('checkpoint_id').nullable()();
  TextColumn get source => text()();
  TextColumn get note => text()();
  TextColumn get urgency => text()();
  TextColumn get handlingStatus => text().named('handling_status')();
  TextColumn get resolutionNote => text().named('resolution_note').nullable()();
  DateTimeColumn get resolvedAt => dateTime().named('resolved_at').nullable()();
  TextColumn get serverFindingId => text().named('server_finding_id').nullable()();
  TextColumn get syncStatus =>
      text().named('sync_status').withDefault(const Constant('pending'))();
  TextColumn get syncError => text().named('sync_error').nullable()();
  DateTimeColumn get occurredAtDevice => dateTime().named('occurred_at_device')();
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Media Assets table
class MediaAssets extends Table {
  TextColumn get id => text()();
  TextColumn get patrolEventId => text().named('patrol_event_id').nullable()();
  TextColumn get incidentId => text().named('incident_id').nullable()();
  TextColumn get patrolFindingId => text().named('patrol_finding_id').nullable()();
  TextColumn get attachmentType => text().named('attachment_type')();
  TextColumn get filePath => text().named('file_path')();
  TextColumn get sha256 => text()();
  IntColumn get fileSize => integer().named('file_size')();
  TextColumn get caption => text().nullable()();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  // New column for v2: server media ID after upload
  TextColumn get serverMediaId => text().named('server_media_id').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Incident Priorities table
class IncidentPriorities extends Table {
  TextColumn get id => text()();
  TextColumn get code => text()(); // urgent, normal, low
  TextColumn get name => text()(); // Display name
  TextColumn get color => text().nullable()(); // Hex color for UI
  IntColumn get sortOrder => integer().named('sort_order')(); // For ordering in dropdown
  DateTimeColumn get createdAt => dateTime().named('created_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Sync State table
class SyncState extends Table {
  TextColumn get key => text()();
  TextColumn get valueJson => text().named('value_json')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at')();

  @override
  Set<Column> get primaryKey => {key};
}

/// Outbox Uploads table (for media upload queue)
class OutboxUploads extends Table {
  TextColumn get id => text()();
  TextColumn get outboxId => text().named('outbox_id')();
  TextColumn get mediaAssetId => text().named('media_asset_id')();
  TextColumn get uploadSessionId => text().named('upload_session_id').nullable()();
  TextColumn get status => text().withDefault(const Constant('pending'))(); // pending, uploading, completed, failed
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().named('last_error').nullable()();
  TextColumn get serverMediaId => text().named('server_media_id').nullable()();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get uploadedAt => dateTime().named('uploaded_at').nullable()();
  DateTimeColumn get nextAttemptAt => dateTime().named('next_attempt_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// QR Signing Keys table
class QrSigningKeys extends Table {
  TextColumn get id => text()(); // key_id from server
  TextColumn get publicKeyPem => text().named('public_key_pem')(); // PEM format
  TextColumn get publicKeyRaw => text().named('public_key_raw').nullable()(); // Raw 32-byte hex
  TextColumn get algorithm => text().withDefault(const Constant('Ed25519'))();
  DateTimeColumn get notAfter => dateTime().named('not_after')();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  BoolColumn get isActive => boolean().named('is_active').withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Checkpoint QR Codes table
class CheckpointQrCodes extends Table {
  TextColumn get id => text()();
  TextColumn get checkpointId => text().named('checkpoint_id')();
  TextColumn get keyId => text().named('key_id')(); // References QrSigningKeys.id
  TextColumn get payload => text()(); // JSON payload: {"v":1,"site_id":"...","checkpoint_code":"...","not_after":"..."}
  TextColumn get signature => text()(); // Ed25519 signature of payload
  IntColumn get version => integer()(); // QR version
  DateTimeColumn get notAfter => dateTime().named('not_after')(); // Expiry from payload
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE (checkpoint_id, key_id, version)'];
}

/// Drift Database
@DriftDatabase(tables: [
  Users,
  Devices,
  DutySessions,
  PatrolSessions,
  PatrolEvents,
  Checkpoints,
  Zones,
  Buildings,
  BuildingFloors,
  BuildingRooms,
  Routes,
  RouteCheckpoints,
  Shifts,
  Schedules,
  Assignments,
  AssignmentRoutes,
  Incidents,
  IncidentPriorities,
  Outbox,
  MediaAssets,
  SyncState,
  OutboxUploads,
  QrSigningKeys,
  CheckpointQrCodes,
  CheckpointChecklistItems,
  PatrolFindings,
])
class AppDatabase extends _$AppDatabase {
  late final UsersDao usersDao;
  late final DevicesDao devicesDao;
  late final DutySessionsDao dutySessionsDao;
  late final PatrolSessionsDao patrolSessionsDao;
  late final PatrolEventsDao patrolEventsDao;
  late final CheckpointsDao checkpointsDao;
  late final ZonesDao zonesDao;
  late final BuildingsDao buildingsDao;
  late final RoutesDao routesDao;
  late final RouteCheckpointsDao routeCheckpointsDao;
  late final ShiftsDao shiftsDao;
  late final SchedulesDao schedulesDao;
  late final AssignmentsDao assignmentsDao;
  late final IncidentsDao incidentsDao;
  late final IncidentPrioritiesDao incidentPrioritiesDao;
  late final OutboxDao outboxDao;
  late final MediaAssetsDao mediaAssetsDao;
  late final SyncStateDao syncStateDao;
  late final OutboxUploadsDao outboxUploadsDao;
  late final QrSigningKeysDao qrSigningKeysDao;
  late final CheckpointQrCodesDao checkpointQrCodesDao;
  late final CheckpointChecklistItemsDao checkpointChecklistItemsDao;
  late final BuildingDirectoryDao buildingDirectoryDao;
  late final PatrolFindingsDao patrolFindingsDao;

  AppDatabase(QueryExecutor executor) : super(executor) {
    usersDao = UsersDao(this);
    devicesDao = DevicesDao(this);
    dutySessionsDao = DutySessionsDao(this);
    patrolSessionsDao = PatrolSessionsDao(this);
    patrolEventsDao = PatrolEventsDao(this);
    checkpointsDao = CheckpointsDao(this);
    zonesDao = ZonesDao(this);
    buildingsDao = BuildingsDao(this);
    routesDao = RoutesDao(this);
    routeCheckpointsDao = RouteCheckpointsDao(this);
    shiftsDao = ShiftsDao(this);
    schedulesDao = SchedulesDao(this);
    assignmentsDao = AssignmentsDao(this);
    incidentsDao = IncidentsDao(this);
    incidentPrioritiesDao = IncidentPrioritiesDao(this);
    outboxDao = OutboxDao(this);
    mediaAssetsDao = MediaAssetsDao(this);
    syncStateDao = SyncStateDao(this);
    outboxUploadsDao = OutboxUploadsDao(this);
    qrSigningKeysDao = QrSigningKeysDao(this);
    checkpointQrCodesDao = CheckpointQrCodesDao(this);
    checkpointChecklistItemsDao = CheckpointChecklistItemsDao(this);
    buildingDirectoryDao = BuildingDirectoryDao(this);
    patrolFindingsDao = PatrolFindingsDao(this);
  }

  /// Opens the encrypted database using the SQLCipher key from [storage].
  static QueryExecutor encryptedConnection(
    SecureStorage storage, {
    bool createKeyIfMissing = true,
  }) {
    return encryptedDatabaseFromSecureStorage(
      storage,
      createKeyIfMissing: createKeyIfMissing,
    );
  }

  /// Factory for testing with an in-memory database.
  static AppDatabase forTesting() {
    return AppDatabase(NativeDatabase.memory());
  }

  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          // Add new tables
          await m.createTable(outboxUploads);
          await m.createTable(qrSigningKeys);
          await m.createTable(checkpointQrCodes);
          await m.createTable(incidentPriorities);

          // Add new columns to outbox
          await m.addColumn(outbox, outbox.localSequence);
          await m.addColumn(outbox, outbox.payloadHash);
          await m.addColumn(outbox, outbox.recordedAtDevice);
          await m.addColumn(outbox, outbox.deviceTimezone);
          await m.addColumn(outbox, outbox.schemaVersion);
          await m.addColumn(outbox, outbox.syncBatchId);

          // Add new columns to patrol_events
          await m.addColumn(patrolEvents, patrolEvents.localSequence);
          await m.addColumn(patrolEvents, patrolEvents.payloadHash);
          await m.addColumn(patrolEvents, patrolEvents.recordedAtDevice);
          await m.addColumn(patrolEvents, patrolEvents.deviceTimezone);

          // Add new columns to incidents
          await m.addColumn(incidents, incidents.latitude);
          await m.addColumn(incidents, incidents.longitude);
          await m.addColumn(incidents, incidents.gpsAccuracyM);
          await m.addColumn(incidents, incidents.resolvedAt);
          await m.addColumn(incidents, incidents.closedAt);

          // Add server_media_id to media_assets
          await m.addColumn(mediaAssets, mediaAssets.serverMediaId);
        }

        if (from < 3) {
          await m.addColumn(routes, routes.selfieChallenges);
        }

        if (from < 4) {
          await m.createTable(checkpointChecklistItems);
        }

        if (from < 5) {
          await m.addColumn(incidents, incidents.buildingId);
          await m.addColumn(incidents, incidents.zoneId);
        }

        if (from < 6) {
          await m.createTable(buildingFloors);
          await m.createTable(buildingRooms);
          await m.addColumn(checkpoints, checkpoints.roomId);
          await m.addColumn(incidents, incidents.roomId);
        }

        if (from < 7) {
          await m.createTable(assignmentRoutes);
          // Every pre-v7 assignment had exactly one route on the assignment
          // row. Older test/upgrade databases may not have those tables yet.
          final tables = (await customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          ).get())
              .map((row) => row.data['name']?.toString())
              .whereType<String>()
              .toSet();
          if (tables.contains('assignments')) {
            final hasRoutes = tables.contains('routes');
            await customStatement('''
              INSERT OR IGNORE INTO assignment_routes (
                assignment_id,
                route_id,
                route_name,
                expected_patrol_count,
                sort_order
              )
              SELECT
                a.id,
                a.route_id,
                ${hasRoutes ? 'COALESCE(r.name, a.route_id)' : 'a.route_id'},
                a.expected_patrol_count,
                0
              FROM assignments a
              ${hasRoutes ? 'LEFT JOIN routes r ON r.id = a.route_id' : ''}
              WHERE a.route_id IS NOT NULL AND a.route_id <> ''
            ''');
          }
        }

        if (from < 8) {
          final tables = (await customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          ).get())
              .map((row) => row.data['name']?.toString())
              .whereType<String>()
              .toSet();
          if (tables.contains('incidents')) {
            await m.addColumn(incidents, incidents.acknowledgementState);
            await m.addColumn(incidents, incidents.canAcknowledge);
            await m.addColumn(incidents, incidents.acknowledgedAtDevice);
            await m.addColumn(incidents, incidents.acknowledgementError);

            if (tables.contains('outbox')) {
              await customStatement('''
                UPDATE incidents
                SET acknowledgement_state = COALESCE((
                      SELECT CASE o.status
                        WHEN 'pending' THEN 'syncing'
                        WHEN 'synced' THEN 'acknowledged'
                        WHEN 'rejected' THEN 'rejected'
                        ELSE 'none'
                      END
                      FROM outbox o
                      WHERE o.event_type = 'incident.acknowledged'
                        AND o.payload_json LIKE '%"incident_id":"' || incidents.id || '"%'
                      ORDER BY o.created_at DESC, o.id DESC
                      LIMIT 1
                    ), 'none'),
                    acknowledgement_error = (
                      SELECT o.last_error
                      FROM outbox o
                      WHERE o.event_type = 'incident.acknowledged'
                        AND o.status = 'rejected'
                        AND o.payload_json LIKE '%"incident_id":"' || incidents.id || '"%'
                      ORDER BY o.created_at DESC, o.id DESC
                      LIMIT 1
                    )
                WHERE status = 'acknowledged'
              ''');
            }

            await customStatement('''
              UPDATE incidents
              SET status = 'submitted', can_acknowledge = 0
              WHERE status = 'acknowledged'
            ''');
          }
        }

        if (from < 9) {
          final tables = (await customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          ).get())
              .map((row) => row.data['name']?.toString())
              .whereType<String>()
              .toSet();
          if (tables.contains('outbox')) {
            await m.addColumn(outbox, outbox.errorCode);
          }
        }

        if (from < 10) {
          final tables = (await customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          ).get())
              .map((row) => row.data['name']?.toString())
              .whereType<String>()
              .toSet();
          if (tables.contains('outbox')) {
            await m.addColumn(outbox, outbox.archivedAt);
            await m.addColumn(outbox, outbox.archiveReason);
          }
        }

        if (from < 11) {
          await m.createTable(patrolFindings);
          // Hand-built migration fixtures may not carry every earlier table.
          final tables = (await customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          ).get())
              .map((row) => row.data['name']?.toString())
              .whereType<String>()
              .toSet();
          if (tables.contains('media_assets')) {
            await m.addColumn(mediaAssets, mediaAssets.patrolFindingId);
          }
        }

        if (from < 12) {
          final tables = (await customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          ).get())
              .map((row) => row.data['name']?.toString())
              .whereType<String>()
              .toSet();
          if (tables.contains('incidents')) {
            await m.addColumn(incidents, incidents.reporterName);
          }
        }
      },
    );
  }
}

