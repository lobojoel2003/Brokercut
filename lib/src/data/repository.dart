import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'database.dart';
import 'models.dart';

/// Thrown when a backup file is not a Brokercut backup or is too new.
class BackupFormatException implements Exception {
  BackupFormatException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Everything the app stores, as plain lists.
class Snapshot {
  const Snapshot({
    required this.settings,
    required this.brokers,
    required this.loads,
    required this.requests,
    required this.records,
  });

  final Map<String, String> settings;
  final List<Broker> brokers;
  final List<Load> loads;
  final List<RecordRequest> requests;
  final List<BrokerRecord> records;
}

/// Reads and writes the local SQLite store.
class Repository {
  Repository(this.db);

  final Database db;

  static const int backupFormat = 1;

  Future<Snapshot> readAll() async {
    final settingsRows = await db.query('settings');
    final brokerRows = await db.query('brokers', orderBy: 'name COLLATE NOCASE');
    final loadRows = await db.query(
      'loads',
      orderBy: 'COALESCE(pickup_date, delivery_date, created_at) DESC, id DESC',
    );
    final extraRows = await db.query('load_extras', orderBy: 'id');
    final requestRows = await db.query('record_requests', orderBy: 'sent_at DESC');
    final recordRows = await db.query('broker_records');

    final extrasByLoad = <int, List<LoadExtra>>{};
    for (final r in extraRows) {
      extrasByLoad.putIfAbsent(r['load_id'] as int, () => []).add(LoadExtra.fromRow(r));
    }

    return Snapshot(
      settings: {for (final r in settingsRows) r['key'] as String: r['value'] as String},
      brokers: brokerRows.map(Broker.fromRow).toList(),
      loads: [for (final r in loadRows) Load.fromRow(r, extrasByLoad[r['id'] as int] ?? const [])],
      requests: requestRows.map(RecordRequest.fromRow).toList(),
      records: recordRows.map(BrokerRecord.fromRow).toList(),
    );
  }

  Future<void> setSetting(String key, String? value) async {
    if (value == null) {
      await db.delete('settings', where: 'key = ?', whereArgs: [key]);
    } else {
      await db.insert('settings', {
        'key': key,
        'value': value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<Broker> saveBroker(Broker broker) async {
    if (broker.id == null) {
      final id = await db.insert('brokers', broker.toRow());
      return broker.copyWith(id: id);
    }
    await db.update('brokers', broker.toRow(), where: 'id = ?', whereArgs: [broker.id]);
    return broker;
  }

  Future<void> deleteBroker(int id) => db.delete('brokers', where: 'id = ?', whereArgs: [id]);

  /// Inserts or updates [load] and replaces its extras atomically.
  Future<Load> saveLoad(Load load) async {
    return db.transaction((txn) async {
      int id;
      if (load.id == null) {
        id = await txn.insert('loads', load.toRow());
      } else {
        id = load.id!;
        await txn.update('loads', load.toRow(), where: 'id = ?', whereArgs: [id]);
        await txn.delete('load_extras', where: 'load_id = ?', whereArgs: [id]);
      }
      final extras = <LoadExtra>[];
      for (final e in load.extras) {
        final extraId = await txn.insert('load_extras', e.toRow(id));
        extras.add(e.copyWith(id: extraId));
      }
      return load.copyWith(id: id, extras: extras);
    });
  }

  Future<void> deleteLoad(int id) => db.delete('loads', where: 'id = ?', whereArgs: [id]);

  Future<RecordRequest> saveRequest(RecordRequest request) async {
    if (request.id == null) {
      final id = await db.insert('record_requests', request.toRow());
      return request.copyWith(id: id);
    }
    await db.update('record_requests', request.toRow(), where: 'id = ?', whereArgs: [request.id]);
    return request;
  }

  Future<void> deleteRequest(int id) =>
      db.delete('record_requests', where: 'id = ?', whereArgs: [id]);

  /// Stores the broker's record for a load, replacing any earlier one.
  Future<BrokerRecord> saveRecord(BrokerRecord record) async {
    final row = record.toRow()..remove('id');
    final id = await db.insert('broker_records', row, conflictAlgorithm: ConflictAlgorithm.replace);
    return BrokerRecord(
      id: id,
      loadId: record.loadId,
      requestId: record.requestId,
      shipperPaid: record.shipperPaid,
      brokerCompensation: record.brokerCompensation,
      carrierPaidOn: record.carrierPaidOn,
      receivedAt: record.receivedAt,
      notes: record.notes,
    );
  }

  Future<void> deleteRecordForLoad(int loadId) =>
      db.delete('broker_records', where: 'load_id = ?', whereArgs: [loadId]);

  /// Deletes every row. The schema stays.
  Future<void> eraseAll() async {
    await db.transaction((txn) async {
      for (final t in [
        'broker_records',
        'record_requests',
        'load_extras',
        'loads',
        'brokers',
        'settings',
      ]) {
        await txn.delete(t);
      }
    });
  }

  static const List<String> _tables = [
    'settings',
    'brokers',
    'loads',
    'load_extras',
    'record_requests',
    'broker_records',
  ];

  /// A JSON backup of the whole store. Scanned source text is included so a
  /// restore can re-parse rate confirmations; source file paths are not,
  /// because they point inside this install's private storage.
  Future<String> exportBackup({required DateTime now}) async {
    final out = <String, Object?>{
      'app': 'brokercut',
      'format': backupFormat,
      'schema': kSchemaVersion,
      'exportedAt': now.toUtc().toIso8601String(),
    };
    for (final t in _tables) {
      final rows = await db.query(t);
      out[t] = [
        for (final r in rows)
          if (t == 'loads') ({...r}..['source_file'] = null) else r,
      ];
    }
    return const JsonEncoder.withIndent('  ').convert(out);
  }

  /// Replaces everything with the contents of a backup made by [exportBackup].
  Future<void> importBackup(String json) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      throw BackupFormatException('This file is not valid JSON.');
    }
    if (decoded is! Map<String, Object?> || decoded['app'] != 'brokercut') {
      throw BackupFormatException('This file is not a Brokercut backup.');
    }
    final Map<String, Object?> data = decoded;
    final format = data['format'];
    if (format is! int || format > backupFormat) {
      throw BackupFormatException(
        'This backup was made by a newer version of Brokercut. Update the app first.',
      );
    }
    await db.transaction((txn) async {
      for (final t in _tables.reversed) {
        await txn.delete(t);
      }
      for (final t in _tables) {
        final rows = data[t];
        if (rows is! List) continue;
        for (final row in rows) {
          if (row is Map<String, Object?>) {
            await txn.insert(t, row);
          }
        }
      }
    });
  }
}
