/// Transaction Status Enums - SSOT synchronized with Laravel backend
enum TransactionStatus {
  draft('draft', 'Draf'),
  hold('hold', 'Ditahan'),
  pendingApproval('pending_approval', 'Menunggu Persetujuan'),
  completed('completed', 'Selesai'),
  voided('void', 'Dibatalkan (Void)'),
  cancelled('cancel', 'Batal');

  final String value;
  final String label;
  const TransactionStatus(this.value, this.label);

  static TransactionStatus fromValue(String? value) {
    if (value == null) return TransactionStatus.completed;
    final normalized = value.trim().toLowerCase();
    switch (normalized) {
      case 'draft':
        return TransactionStatus.draft;
      case 'hold':
        return TransactionStatus.hold;
      case 'pending_approval':
      case 'pendingapproval':
        return TransactionStatus.pendingApproval;
      case 'completed':
        return TransactionStatus.completed;
      case 'void':
      case 'voided':
        return TransactionStatus.voided;
      case 'cancel':
      case 'cancelled':
        return TransactionStatus.cancelled;
      default:
        return TransactionStatus.values.firstWhere(
          (e) => e.value == normalized,
          orElse: () => TransactionStatus.completed,
        );
    }
  }
}

/// Financial Settlement Status - SSOT synchronized with Laravel backend
enum TransactionPaymentStatus {
  draft('draft', 'Draf'),
  unpaid('unpaid', 'Belum Dibayar'),
  partial('partial', 'Dibayar Sebagian'),
  paid('paid', 'Lunas');

  final String value;
  final String label;
  const TransactionPaymentStatus(this.value, this.label);

  static TransactionPaymentStatus fromValue(String? value) {
    return TransactionPaymentStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TransactionPaymentStatus.paid,
    );
  }
}

/// Offline Sync Lifecycle Status for Transactions Queue
enum SyncStatus {
  pending('pending', 'Menunggu'),
  syncing('syncing', 'Menyinkronkan'),
  synced('synced', 'Tersinkron'),
  failed('failed', 'Gagal');

  final String value;
  final String label;
  const SyncStatus(this.value, this.label);

  static SyncStatus fromValue(String? value) {
    return SyncStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => SyncStatus.pending,
    );
  }
}

/// Transaction Type Enums - SSOT synchronized with Laravel backend
enum TransactionType {
  walkIn('walk_in', 'Walk-In'),
  dineIn('dine_in', 'Dine-In'),
  takeAway('take_away', 'Take-Away'),
  invoice('invoice', 'Faktur / Wholesale');

  final String value;
  final String label;
  const TransactionType(this.value, this.label);

  static TransactionType fromValue(String? value) {
    return TransactionType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TransactionType.walkIn,
    );
  }
}

/// Sales Channel Enums - SSOT synchronized with Laravel backend
enum SalesChannel {
  pos('pos', 'POS', 'POS'),
  wholesale('wholesale', 'Wholesale', 'WS'),
  online('online', 'Online', 'ON'),
  marketplace('marketplace', 'Marketplace', 'MP');

  final String value;
  final String label;
  final String initial;
  const SalesChannel(this.value, this.label, this.initial);

  static SalesChannel fromValue(String? value) {
    if (value == null) return SalesChannel.pos;
    final normalized = value.trim().toLowerCase();
    switch (normalized) {
      case 'pos':
        return SalesChannel.pos;
      case 'wholesale':
      case 'ws':
        return SalesChannel.wholesale;
      case 'online':
      case 'on':
        return SalesChannel.online;
      case 'marketplace':
      case 'mp':
        return SalesChannel.marketplace;
      default:
        return SalesChannel.values.firstWhere(
          (e) => e.value == normalized,
          orElse: () => SalesChannel.pos,
        );
    }
  }
}
