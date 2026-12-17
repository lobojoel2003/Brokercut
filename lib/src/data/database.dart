import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Current schema version. Bump it and add a step to [_migrations] whenever
/// the schema changes; never edit an old step.
const int kSchemaVersion = 1;

const String kDatabaseFile = 'brokercut.db';

final Map<int, List<String>> _migrations = {
  1: [
    '''
    CREATE TABLE settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )''',
    '''
    CREATE TABLE brokers (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      mc_number TEXT,
      email TEXT,
      phone TEXT,
      contact_name TEXT,
      notes TEXT,
      created_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_brokers_mc ON brokers(mc_number)',
    '''
    CREATE TABLE loads (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      broker_id INTEGER NOT NULL REFERENCES brokers(id) ON DELETE CASCADE,
      reference TEXT,
      origin_city TEXT NOT NULL DEFAULT '',
      origin_state TEXT NOT NULL DEFAULT '',
      dest_city TEXT NOT NULL DEFAULT '',
      dest_state TEXT NOT NULL DEFAULT '',
      pickup_date INTEGER,
      delivery_date INTEGER,
      linehaul_cents INTEGER NOT NULL DEFAULT 0,
      miles INTEGER,
      equipment TEXT,
      commodity TEXT,
      weight_lbs INTEGER,
      notes TEXT,
      source_file TEXT,
      source_text TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_loads_broker ON loads(broker_id)',
    '''
    CREATE TABLE load_extras (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      load_id INTEGER NOT NULL REFERENCES loads(id) ON DELETE CASCADE,
      kind TEXT NOT NULL,
      label TEXT,
      amount_cents INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_extras_load ON load_extras(load_id)',
    '''
    CREATE TABLE record_requests (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      load_id INTEGER NOT NULL REFERENCES loads(id) ON DELETE CASCADE,
      broker_id INTEGER NOT NULL REFERENCES brokers(id) ON DELETE CASCADE,
      template_id TEXT NOT NULL,
      template_version TEXT NOT NULL,
      sent_at INTEGER NOT NULL,
      due_at INTEGER NOT NULL,
      channel TEXT NOT NULL DEFAULT 'email',
      outcome TEXT NOT NULL DEFAULT 'pending',
      responded_at INTEGER,
      follow_ups INTEGER NOT NULL DEFAULT 0,
      last_follow_up_at INTEGER,
      notes TEXT
    )''',
    'CREATE INDEX idx_requests_load ON record_requests(load_id)',
    'CREATE INDEX idx_requests_broker ON record_requests(broker_id)',
    '''
    CREATE TABLE broker_records (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      load_id INTEGER NOT NULL UNIQUE REFERENCES loads(id) ON DELETE CASCADE,
      request_id INTEGER REFERENCES record_requests(id) ON DELETE SET NULL,
      shipper_paid_cents INTEGER,
      broker_comp_cents INTEGER,
      carrier_paid_on INTEGER,
      received_at INTEGER NOT NULL,
      notes TEXT
    )''',
  ],
};

Future<void> _configure(Database db) async {
  await db.execute('PRAGMA foreign_keys = ON');
}

Future<void> _migrate(Database db, int from, int to) async {
  for (var v = from + 1; v <= to; v++) {
    final steps = _migrations[v];
    if (steps == null) {
      throw StateError('Missing migration to schema version $v');
    }
    final batch = db.batch();
    for (final sql in steps) {
      batch.execute(sql);
    }
    await batch.commit(noResult: true);
  }
}

/// Options shared by the on-device database and in-memory test databases.
OpenDatabaseOptions brokercutDatabaseOptions({bool singleInstance = true}) => OpenDatabaseOptions(
  version: kSchemaVersion,
  singleInstance: singleInstance,
  onConfigure: _configure,
  onCreate: (db, version) => _migrate(db, 0, version),
  onUpgrade: _migrate,
);

/// Opens the app database in the platform's private databases directory.
/// Nothing leaves the device.
Future<Database> openBrokercutDatabase({DatabaseFactory? factory}) async {
  final f = factory ?? databaseFactory;
  final dir = await f.getDatabasesPath();
  return f.openDatabase(p.join(dir, kDatabaseFile), options: brokercutDatabaseOptions());
}
