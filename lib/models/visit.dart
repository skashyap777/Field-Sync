enum VisitOutcome {
  visited('Visited'),
  orderPlaced('Order placed'),
  closed('Closed'),
  noStock('No stock'),
  followUp('Follow-up');

  const VisitOutcome(this.label);

  final String label;
}

enum SyncStatus { pending, syncing, synced, failed }

class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.createdAt,
    this.note,
    this.syncStatus = SyncStatus.pending,
    this.retryCount = 0,
  });

  factory Visit.fromRow(Map<String, Object?> row) => Visit(
    id: row['id'] as String,
    shopName: row['shop_name'] as String,
    outcome: VisitOutcome.values.byName(row['outcome'] as String),
    note: row['note'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    syncStatus: SyncStatus.values.byName(row['sync_status'] as String),
    retryCount: row['retry_count'] as int,
  );

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String? note;
  final DateTime createdAt;
  final SyncStatus syncStatus;
  final int retryCount;

  Map<String, Object?> toRow() => {
    'id': id,
    'shop_name': shopName,
    'outcome': outcome.name,
    'note': note,
    'created_at': createdAt.millisecondsSinceEpoch,
    'sync_status': syncStatus.name,
    'retry_count': retryCount,
  };

  Visit withSyncStatus(SyncStatus status) => Visit(
    id: id,
    shopName: shopName,
    outcome: outcome,
    note: note,
    createdAt: createdAt,
    syncStatus: status,
    retryCount: status == SyncStatus.failed ? retryCount + 1 : retryCount,
  );
}
