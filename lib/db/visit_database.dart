import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/visit.dart';

class VisitDatabase {
  Future<Database>? _opening;

  Future<Database> get _database => _opening ??= _open();

  Future<Database> _open() async {
    try {
      return await openDatabase(
        path.join(await getDatabasesPath(), 'field_sync.db'),
        version: 1,
        onCreate: (db, version) => db.execute('''
          CREATE TABLE visits (
            id TEXT PRIMARY KEY NOT NULL,
            shop_name TEXT NOT NULL,
            outcome TEXT NOT NULL,
            note TEXT,
            created_at INTEGER NOT NULL,
            sync_status TEXT NOT NULL DEFAULT 'pending',
            retry_count INTEGER NOT NULL DEFAULT 0
          )
        '''),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<List<Visit>> loadVisits() async {
    final db = await _database;
    final rows = await db.query(
      'visits',
      orderBy: 'created_at DESC, rowid DESC',
    );
    return rows.map(Visit.fromRow).toList();
  }

  Future<void> insert(Visit visit) async {
    final db = await _database;
    await db.insert('visits', visit.toRow());
  }

  Future<void> updateSyncStatus(Visit visit) async {
    final db = await _database;
    await db.update(
      'visits',
      {'sync_status': visit.syncStatus.name, 'retry_count': visit.retryCount},
      where: 'id = ?',
      whereArgs: [visit.id],
    );
  }

  Future<void> recoverInterruptedUploads() async {
    final db = await _database;
    await db.update(
      'visits',
      {'sync_status': SyncStatus.pending.name},
      where: 'sync_status = ?',
      whereArgs: [SyncStatus.syncing.name],
    );
  }
}
