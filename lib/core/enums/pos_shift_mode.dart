/// Mode pengelolaan sesi laci kasir per outlet (selaras dengan PHP `ShiftModeEnum`).
enum PosShiftMode {
  sharedDrawer('shared_drawer'),
  dedicated('dedicated');

  final String value;

  const PosShiftMode(this.value);

  bool get isDedicated => this == PosShiftMode.dedicated;
  bool get isSharedDrawer => this == PosShiftMode.sharedDrawer;

  String get label => switch (this) {
        PosShiftMode.sharedDrawer => 'Shared Drawer',
        PosShiftMode.dedicated => 'Dedicated Shift',
      };

  static PosShiftMode fromValue(dynamic raw) {
    final normalized = raw?.toString().trim().toLowerCase();
    return normalized == 'dedicated'
        ? PosShiftMode.dedicated
        : PosShiftMode.sharedDrawer;
  }
}

/// Kebijakan kunci layar otomatis POS per outlet (selaras dengan PHP `PosIdleLockPolicyEnum`).
enum PosIdleLockPolicy {
  off('off'),
  afterIdle('after_idle'),
  afterTransaction('after_transaction');

  final String value;

  const PosIdleLockPolicy(this.value);

  bool get isOff => this == PosIdleLockPolicy.off;
  bool get isAfterIdle => this == PosIdleLockPolicy.afterIdle;
  bool get isAfterTransaction => this == PosIdleLockPolicy.afterTransaction;

  static PosIdleLockPolicy fromValue(dynamic raw) {
    final normalized = raw?.toString().trim().toLowerCase();
    return switch (normalized) {
      'after_idle' => PosIdleLockPolicy.afterIdle,
      'after_transaction' => PosIdleLockPolicy.afterTransaction,
      _ => PosIdleLockPolicy.off,
    };
  }
}
