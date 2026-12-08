import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/data/auth_repository.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart'
    as auth_pres;
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class DeviceUnpairDialog extends ConsumerStatefulWidget {
  const DeviceUnpairDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const DeviceUnpairDialog(),
    );
  }

  @override
  ConsumerState<DeviceUnpairDialog> createState() => _DeviceUnpairDialogState();
}

class _DeviceUnpairDialogState extends ConsumerState<DeviceUnpairDialog> {
  bool _isLoading = false;
  bool _isSyncing = false;
  bool _isCheckingOutbox = true;
  int _unsyncedCount = 0;
  bool _forceOfflineConfirmed = false;
  bool _showLocalFallback = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      if (ref.read(activeShiftProvider).asData?.value != null) {
        setState(() => _isCheckingOutbox = false);
        return;
      }
      _refreshUnsyncedCount();
    });
  }

  Future<void> _refreshUnsyncedCount() async {
    int count = 0;
    try {
      count = await ref.read(syncOutboxDaoProvider).getUnsyncedCount();
    } catch (_) {
      final syncState = ref.read(syncStatusProvider);
      count = syncState.pendingCount + syncState.failedCount;
    }

    if (!mounted) return;
    setState(() {
      _unsyncedCount = count;
      _isCheckingOutbox = false;
      if (count == 0) {
        _forceOfflineConfirmed = false;
      }
    });
  }

  Future<void> _handleSyncNow() async {
    if (_isSyncing || _isLoading) return;
    setState(() {
      _isSyncing = true;
      _errorMessage = null;
      _showLocalFallback = false;
    });

    try {
      await ref.read(syncEngineProvider).syncNow(trigger: SyncTrigger.manual);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Sinkronisasi gagal: ${e.toString().replaceFirst('Exception: ', '')}';
        });
      }
    } finally {
      await _refreshUnsyncedCount();
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _handleUnpair({bool forceIgnoreOffline = false}) async {
    if (_isLoading || _isSyncing) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _showLocalFallback = false;
    });

    try {
      // 1. Pastikan tidak ada shift kasir terbuka di perangkat ini
      try {
        final activeShift = await ref
            .read(shiftRepositoryProvider)
            .getActiveShift();
        if (activeShift != null) {
          throw Exception(
            'Shift #${activeShift.shiftNumber} masih terbuka. Tutup shift terlebih dahulu sebelum memutuskan perangkat.',
          );
        }
      } catch (e) {
        if (e.toString().contains('masih terbuka')) rethrow;
      }

      // 2. Periksa ulang antrean data offline terbaru
      await _refreshUnsyncedCount();
      if (_unsyncedCount > 0 && !forceIgnoreOffline) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
        return;
      }

      // 3. Kirim user_id hanya jika akun aktif memiliki izin setting.device (audit)
      final activeEmployee = ref.read(auth_pres.activeEmployeeProvider);
      final hasDevicePermission =
          activeEmployee != null &&
          auth_pres.ActiveEmployeePermissions(
            activeEmployee,
          ).hasPermission('setting.device');
      final String? auditUserId = hasDevicePermission
          ? activeEmployee['id']?.toString()
          : null;

      // 4. Putus koneksi perangkat di sistem pusat (tanpa PIN)
      await ref
          .read(authNotifierProvider.notifier)
          .unpairDevice(userId: auditUserId);

      // AuthNotifier telah mengubah AuthState menjadi unauthenticated
      // sehingga GoRouter otomatis mengarahkan ke /login.
      if (mounted) {
        await Navigator.of(context).maybePop();
      }
    } on OpenShiftUnpairException catch (e) {
      try {
        unawaited(
          ref.read(syncEngineProvider).syncNow(trigger: SyncTrigger.manual),
        );
      } catch (_) {}
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _isLoading = false;
        });
      }
    } on UnpairNetworkException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _showLocalFallback = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleLocalDisconnect() async {
    if (_isLoading || _isSyncing) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authNotifierProvider.notifier).disconnectLocallyForRepair();
      if (mounted) {
        await Navigator.of(context).maybePop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeEmployee = ref.watch(auth_pres.activeEmployeeProvider);
    final employeeName = (activeEmployee?['name'] ?? 'Pengembang').toString();
    final employeeRole =
        (activeEmployee?['role'] ?? 'Mode Developer').toString();
    final activeShift = ref.watch(activeShiftProvider).asData?.value;
    final hasBlockingShift = activeShift != null;
    final hasUnsyncedData = _unsyncedCount > 0;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: SolluColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          decoration: BoxDecoration(
            color: SolluColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: SolluColors.danger.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: SolluColors.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.link_off_rounded,
                        color: SolluColors.danger,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Putuskan Perangkat dari Outlet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Mode Developer • $employeeName ($employeeRole)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: SolluColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (hasBlockingShift) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SolluColors.warning.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: SolluColors.warning.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lock_clock_outlined,
                          size: 20,
                          color: SolluColors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tidak dapat memutuskan perangkat: Shift #${activeShift.shiftNumber} masih terbuka. Tutup shift kasir terlebih dahulu sebelum memutuskan perangkat.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: SolluColors.textDark,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        GoRouter.maybeOf(context)?.go('/pos');
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: SolluColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.point_of_sale, size: 18),
                      label: const Text('Buka Kasir untuk Tutup Shift'),
                    ),
                  ),
                ] else if (_isCheckingOutbox) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ] else if (hasUnsyncedData) ...[
                  // HARD WARNING untuk data offline belum tersinkron
                  Container(
                    key: const Key('unpair_offline_warning_banner'),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: SolluColors.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: SolluColors.danger.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.gpp_maybe_rounded,
                              size: 20,
                              color: SolluColors.danger,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'PERINGATAN KERAS: Ada Data Offline Belum Tersinkron!',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Terdapat $_unsyncedCount data transaksi/shift offline di perangkat ini yang belum dikirim ke server.\n'
                          'Jika Anda memutus koneksi sekarang, data tersebut berisiko HILANG PERMANEN saat penyambungan ulang!',
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textDark,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const Key('unpair_sync_now_button'),
                            onPressed:
                                (_isSyncing || _isLoading)
                                    ? null
                                    : _handleSyncNow,
                            style: FilledButton.styleFrom(
                              backgroundColor: SolluColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: _isSyncing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded, size: 18),
                            label: Text(
                              _isSyncing
                                  ? 'Menyinkronkan Data...'
                                  : 'Sinkronkan Sekarang ($_unsyncedCount Data)',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: (_isLoading || _isSyncing)
                        ? null
                        : () => setState(
                            () => _forceOfflineConfirmed =
                                !_forceOfflineConfirmed,
                          ),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: SolluColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: SolluColors.border),
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            key: const Key('unpair_force_confirm_checkbox'),
                            value: _forceOfflineConfirmed,
                            activeColor: SolluColors.danger,
                            onChanged: (_isLoading || _isSyncing)
                                ? null
                                : (val) => setState(
                                    () =>
                                        _forceOfflineConfirmed = val ?? false,
                                  ),
                          ),
                          const Expanded(
                            child: Text(
                              'Saya paham data offline yang belum tersinkron akan hilang permanen.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: SolluColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SolluColors.danger.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: SolluColors.danger.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 20,
                          color: SolluColors.danger,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tindakan ini akan memutuskan sambungan perangkat dari outlet, menghapus data kasir operasional lokal, dan mengarahkan ke layar pairing ulang.',
                            style: TextStyle(
                              fontSize: 12,
                              color: SolluColors.textDark,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: SolluColors.danger.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.danger,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed:
                          (_isLoading || _isSyncing)
                              ? null
                              : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        minimumSize: const Size(72, 48),
                        foregroundColor: SolluColors.textMuted,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                    if (!hasBlockingShift && !_isCheckingOutbox) ...[
                      if (_showLocalFallback)
                        OutlinedButton.icon(
                          key: const Key('unpair_local_fallback_button'),
                          onPressed:
                              (_isLoading || _isSyncing)
                                  ? null
                                  : _handleLocalDisconnect,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: SolluColors.danger,
                            side: const BorderSide(color: SolluColors.danger),
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.phonelink_erase, size: 18),
                          label: const Text('Putuskan Lokal Saja'),
                        ),
                      ElevatedButton.icon(
                        key: const Key('unpair_confirm_button'),
                        onPressed:
                            (_isLoading ||
                                    _isSyncing ||
                                    (hasUnsyncedData &&
                                        !_forceOfflineConfirmed))
                                ? null
                                : () => _handleUnpair(
                                    forceIgnoreOffline: hasUnsyncedData,
                                  ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SolluColors.danger,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: SolluColors.danger
                              .withValues(alpha: 0.35),
                          disabledForegroundColor: Colors.white70,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: _isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.link_off_rounded, size: 18),
                        label: Text(
                          _isLoading
                              ? 'Memutuskan...'
                              : (hasUnsyncedData
                                    ? 'Tetap Putuskan Paksa'
                                    : 'Putuskan Perangkat'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
