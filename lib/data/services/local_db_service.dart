import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDbService {
  static final LocalDbService instance = LocalDbService();
  LocalDbService({Database? database}) : _db = database;
  Database? _db;
  Future<Database>? _opening;

  Future<Database> get db async {
    final existing = _db;
    if (existing != null) return existing;
    final opening = _opening ??= _open();
    try {
      final opened = await opening;
      _db = opened;
      return opened;
    } finally {
      _opening = null;
    }
  }

  Future<Database> _open() async {
    try {
      final dir = await getDatabasesPath();
      final path = p.join(dir, 'cognivoice_local.db');
      return await openDatabase(path, version: 3, onCreate: _create, onUpgrade: _upgrade, onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      });
    } catch (_) {
      return await databaseFactory.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(version: 3, onCreate: _create, onUpgrade: _upgrade));
    }
  }

  Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createDailyPlans(db);
    }
    if (oldVersion < 3) {
      final columns = await db.rawQuery('PRAGMA table_info(stress_logs)');
      final names = columns.map((column) => column['name'] as String).toSet();
      if (!names.contains('text_stress_label')) {
        await db.execute('ALTER TABLE stress_logs ADD COLUMN text_stress_label TEXT');
      }
      if (!names.contains('text_confidence_score')) {
        await db.execute('ALTER TABLE stress_logs ADD COLUMN text_confidence_score REAL');
      }
      if (!names.contains('text_model_name')) {
        await db.execute('ALTER TABLE stress_logs ADD COLUMN text_model_name TEXT');
      }
    }
  }

  Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tasks (
        task_id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '',
        title TEXT NOT NULL,
        description TEXT,
        priority TEXT NOT NULL,
        status TEXT NOT NULL,
        due_date TEXT,
        created_at TEXT NOT NULL,
        completed_at TEXT,
        elapsed_seconds INTEGER NOT NULL DEFAULT 0,
        difficulty_weight INTEGER NOT NULL DEFAULT 2,
        timer_started_at TEXT,
        velocity_score REAL NOT NULL DEFAULT 0,
        estimated_minutes INTEGER NOT NULL DEFAULT 30,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');
    await db.execute('''
      CREATE TABLE stress_logs (
        stress_id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '',
        stress_label TEXT NOT NULL,
        confidence_score REAL NOT NULL,
        recorded_at TEXT NOT NULL,
        model_name TEXT,
        audio_duration_seconds REAL,
        jitter_val REAL,
        shimmer_val REAL,
        pitch_f0 REAL,
        transcript TEXT,
        pss4_score INTEGER,
        task_id TEXT,
        task_title TEXT,
        text_stress_label TEXT,
        text_confidence_score REAL,
        text_model_name TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');
    await db.execute('''
      CREATE TABLE feedbacks (
        feed_id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '',
        rating INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        accuracy_match INTEGER NOT NULL DEFAULT 0,
        category TEXT NOT NULL DEFAULT 'General',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');
    await db.execute('''
      CREATE TABLE sync_outbox (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL DEFAULT '',
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        created_at TEXT NOT NULL,
        attempt_count INTEGER NOT NULL DEFAULT 0,
        last_attempt_at TEXT,
        last_error TEXT,
        synced_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE sync_state (
        entity_type TEXT NOT NULL,
        user_id TEXT NOT NULL DEFAULT '',
        last_pulled_at TEXT,
        last_pushed_at TEXT,
        PRIMARY KEY(entity_type, user_id)
      )
    ''');
    await _createDailyPlans(db);
    await db.execute('CREATE INDEX idx_tasks_user ON tasks(user_id, updated_at)');
    await db.execute('CREATE INDEX idx_stress_user ON stress_logs(user_id, recorded_at)');
    await db.execute('CREATE INDEX idx_feedback_user ON feedbacks(user_id, created_at)');
    await db.execute('CREATE INDEX idx_outbox_pending ON sync_outbox(synced_at, created_at)');
  }

  Future<void> _createDailyPlans(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_plans (
        user_id TEXT NOT NULL,
        date TEXT NOT NULL,
        stress_checked INTEGER NOT NULL DEFAULT 0,
        questionnaire_done INTEGER NOT NULL DEFAULT 0,
        plan_created INTEGER NOT NULL DEFAULT 0,
        questionnaire_score INTEGER,
        stress_label TEXT,
        stress_confidence REAL,
        task_ids_json TEXT NOT NULL DEFAULT '[]',
        metrics_json TEXT NOT NULL DEFAULT '[]',
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        PRIMARY KEY (user_id, date)
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_daily_plans_user_updated ON daily_plans(user_id, updated_at)');
  }

  Future<void> enqueueOutbox(DatabaseExecutor db, {
    required String userId,
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
  }) async {
    await db.insert('sync_outbox', {
      'user_id': userId,
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'payload_json': jsonEncode(payload),
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'attempt_count': 0,
    });
  }

  Future<List<Map<String, dynamic>>> pendingOutbox(String userId, {int limit = 50}) async {
    final database = await db;
    return database.query('sync_outbox', where: 'user_id = ? AND synced_at IS NULL', whereArgs: [userId], orderBy: 'id ASC', limit: limit);
  }

  Future<void> markOutboxSynced(int id) async {
    final database = await db;
    await database.update('sync_outbox', {'synced_at': DateTime.now().toUtc().toIso8601String()}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markOutboxFailed(int id, String error) async {
    final database = await db;
    await database.rawUpdate('UPDATE sync_outbox SET attempt_count = attempt_count + 1, last_attempt_at = ?, last_error = ? WHERE id = ?',
      [DateTime.now().toUtc().toIso8601String(), error, id]);
  }

  Future<String?> getLastPulledAt(String entityType, String userId) async {
    final database = await db;
    final rows = await database.query('sync_state', where: 'entity_type = ? AND user_id = ?', whereArgs: [entityType, userId], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['last_pulled_at'] as String?;
  }

  Future<void> setLastPulledAt(String entityType, String userId, String value) async {
    final database = await db;
    await database.insert('sync_state', {
      'entity_type': entityType, 'user_id': userId, 'last_pulled_at': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearUserData(String userId) async {
    final database = await db;
    await database.delete('tasks', where: 'user_id = ?', whereArgs: [userId]);
    await database.delete('stress_logs', where: 'user_id = ?', whereArgs: [userId]);
    await database.delete('feedbacks', where: 'user_id = ?', whereArgs: [userId]);
    await database.delete('daily_plans', where: 'user_id = ?', whereArgs: [userId]);
    await database.delete('sync_outbox', where: 'user_id = ?', whereArgs: [userId]);
    await database.delete('sync_state', where: 'user_id = ?', whereArgs: [userId]);
  }

  Future<void> clearLegacyNullUserData() async {
    final database = await db;
    for (final table in ['tasks', 'stress_logs', 'feedbacks', 'daily_plans']) {
      await database.delete(table, where: "user_id IS NULL OR user_id = ''");
    }
    await database.delete('sync_outbox', where: "user_id IS NULL OR user_id = ''");
    await database.delete('sync_state', where: "user_id IS NULL OR user_id = ''");
  }
}
