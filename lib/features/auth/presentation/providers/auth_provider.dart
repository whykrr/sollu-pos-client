import 'dart:convert';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';

class ActiveEmployeeNotifier extends Notifier<Map<String, dynamic>?> {
  @override
  Map<String, dynamic>? build() {
    return null;
  }

  void login(Map<String, dynamic> employee) {
    state = employee;
  }

  void logout() {
    state = null;
  }

  /// Menyegarkan profil & hak akses karyawan aktif dari tabel lokal `employees`
  /// setelah sinkronisasi data dari Cloud, tanpa memaksa logout jika masih aktif.
  Future<void> refreshFromLocalDb(AppDatabase db) async {
    final current = state;
    if (current == null) return;
    final employeeId = current['id']?.toString();
    if (employeeId == null || employeeId.isEmpty) return;

    final emp = await (db.select(db.employees)
          ..where((t) => t.id.equals(employeeId))
          ..limit(1))
        .getSingleOrNull();

    if (emp == null) {
      final hasAnyEmployees =
          (await (db.select(db.employees)..limit(1)).get()).isNotEmpty;
      if (hasAnyEmployees) {
        state = null;
      }
      return;
    }

    List<String> perms = [];
    if (emp.permissions != null) {
      try {
        final decoded = jsonDecode(emp.permissions!);
        if (decoded is List) {
          perms = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }

    final isRoot = emp.isRootUser || emp.role == 'Akun Utama';
    final roleLabel = isRoot ? 'Akun Utama' : (emp.role ?? 'Kasir');

    final updated = <String, dynamic>{
      'id': emp.id,
      'name': emp.name,
      'role': roleLabel,
      'is_root_user': isRoot,
      'is_owner': (emp.isOwner ?? false) || isRoot,
      'permissions': perms,
    };

    if (!const DeepCollectionEquality().equals(current, updated)) {
      state = updated;
    }
  }
}

final activeEmployeeProvider =
    NotifierProvider<ActiveEmployeeNotifier, Map<String, dynamic>?>(
      ActiveEmployeeNotifier.new,
    );

extension ActiveEmployeePermissions on Map<String, dynamic> {
  bool get isRootUser =>
      this['is_root_user'] == true ||
      (this['role'] ?? '').toString().toLowerCase() == 'akun utama';

  /// Evaluasi apakah staf termasuk kandidat Pemilik (Owner) untuk kebijakan `allow_owner_bypass` SoD Inventori.
  bool get isOwnerUser =>
      isRootUser ||
      this['is_owner'] == true ||
      (this['role'] ?? '').toString().toLowerCase() == 'owner' ||
      hasPermission('business.*');

  /// Setara dengan `InventorySodService::canBypass()` di Laravel.
  bool canBypassInventorySod({required bool allowOwnerBypass}) {
    if (isRootUser) return true;
    if (!allowOwnerBypass) return false;
    return isOwnerUser;
  }

  List<String> get permissions {
    final raw = this['permissions'];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return [];
  }

  bool hasPermission(String permission) {
    if (isRootUser) {
      return true;
    }

    final perms = permissions;
    if (perms.contains('*') || perms.contains('all')) {
      return true;
    }
    if (perms.contains(permission)) {
      return true;
    }
    for (final perm in perms) {
      if (perm.endsWith('.*')) {
        final prefix = perm.substring(0, perm.length - 2);
        if (permission == prefix || permission.startsWith('$prefix.')) {
          return true;
        }
      }
    }
    return false;
  }

  /// Memeriksa apakah user memiliki hak akses pengelolaan perangkat ('setting.device' atau wildcard)
  bool hasDevicePermission() {
    return hasPermission('setting.device');
  }

  /// Memeriksa hak akses pengawas / supervisor / otorisator berbasis hak akses eksplisit.
  /// Decoupled dari nama peran dinamis sesuai PRD V1.2 Bab 8.2 & 9.2.
  bool isSupervisor() {
    return isRootUser ||
        hasPermission('transaction.validation_supervision') ||
        hasPermission('transaction.*') ||
        hasPermission('*') ||
        hasPermission('all');
  }
}
