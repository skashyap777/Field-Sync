import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../db/visit_database.dart';
import '../models/visit.dart';
import 'fake_sync_api.dart';

class SyncService extends ChangeNotifier {
  SyncService(this._database, this._api);

  final VisitDatabase _database;
  final FakeSyncApi _api;
  List<Visit> _visits = [];
  Future<void>? _loading;
  Future<void>? _syncRun;
  bool _ready = false;
  bool _disposed = false;
  String? _error;

  bool get isLoading => !_ready && _error == null;
  bool get isSyncing => _syncRun != null;
  String? get error => _error;
  int get pendingCount =>
      _visits.where((visit) => visit.syncStatus != SyncStatus.synced).length;

  List<Visit> visitsOn(DateTime day) => _visits.where((visit) {
    final date = visit.createdAt;
    return date.year == day.year &&
        date.month == day.month &&
        date.day == day.day;
  }).toList();

  Future<void> saveVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
    required DateTime createdAt,
  }) async {
    await _ensureLoaded();
    final visit = Visit(
      id: const Uuid().v4(),
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim().isEmpty ? null : note.trim(),
      createdAt: createdAt.toLocal(),
    );
    await _database.insert(visit);
    final position = _visits.indexWhere(
      (item) =>
          item.createdAt.millisecondsSinceEpoch <=
          visit.createdAt.millisecondsSinceEpoch,
    );
    _visits.insert(position == -1 ? _visits.length : position, visit);
    _publish();
    unawaited(sync());
  }

  Future<void> sync() {
    return _syncRun ??= _syncVisits();
  }

  Future<void> _ensureLoaded() {
    if (_ready) return Future.value();
    return _loading ??= _loadVisits().whenComplete(() => _loading = null);
  }

  Future<void> _loadVisits() async {
    await _database.recoverInterruptedUploads();
    _visits = await _database.loadVisits();
    _ready = true;
    _publish();
  }

  Future<void> _syncVisits() async {
    _error = null;
    try {
      await _ensureLoaded();
      // Try existing failures once per run, while allowing new saves to join.
      final attempted = <String>{};
      _publish();
      while (!_disposed) {
        final queue = _visits.reversed.where(
          (visit) =>
              visit.syncStatus != SyncStatus.synced &&
              !attempted.contains(visit.id),
        );
        if (queue.isEmpty) break;
        final visit = queue.first;
        attempted.add(visit.id);
        await _upload(visit);
      }
    } catch (error, stack) {
      debugPrint('Field Sync storage error: $error\n$stack');
      _error = _ready
          ? 'Sync paused. Try again.'
          : 'Couldn’t load your visits. Try again.';
    } finally {
      _syncRun = null;
      _publish();
    }
  }

  Future<void> _upload(Visit visit) async {
    await _setStatus(visit.withSyncStatus(SyncStatus.syncing));
    var status = SyncStatus.synced;
    try {
      await _api.uploadVisit(visit);
    } catch (_) {
      status = SyncStatus.failed;
    }
    await _setStatus(visit.withSyncStatus(status));
  }

  Future<void> _setStatus(Visit visit) async {
    await _database.updateSyncStatus(visit);
    final index = _visits.indexWhere((item) => item.id == visit.id);
    _visits[index] = visit;
    _publish();
  }

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
