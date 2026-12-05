import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/pin_security_helper.dart';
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
  String? _errorMessage;
  final PinAttemptLimiter _pinLimiter = PinAttemptLimiter();

  Future<void> _handleUnpair(String pin) async {
    if (_pinLimiter.isLocked) {
      setState(() {
        _errorMessage =
            'Terlalu banyak percobaan PIN gagal. Coba lagi dalam ${_pinLimiter.remainingLockoutSeconds} detik.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final activeEmployee = ref.read(auth_pres.activeEmployeeProvider);
      if (activeEmployee == null) {
        throw Exception('Sesi akun tidak ditemukan.');
      }

      final hasPermission =
          auth_pres.ActiveEmployeePermissions(activeEmployee)
              .hasPermission('setting.device');

      if (!hasPermission) {
        throw Exception(
          'Anda tidak memiliki izin untuk mengelola perangkat ini.',
        );
      }

      // 1. Validasi PIN lokal terhadap user yang sedang aktif
      final database = ref.read(databaseProvider);
      final activeUserId = (activeEmployee['id'] ?? '').toString();
      final currentEmp = await (database.select(database.employees)
            ..where((tbl) => tbl.id.equals(activeUserId)))
          .getSingleOrNull();

      if (currentEmp == null || !PinSecurityHelper.verifyPin(pin, currentEmp.pin)) {
        final locked = _pinLimiter.recordFailure();
        if (locked) {
          throw Exception(
            'Terlalu banyak percobaan PIN gagal. Coba lagi dalam ${_pinLimiter.remainingLockoutSeconds} detik.',
          );
        }
        throw Exception('PIN yang Anda masukkan salah.');
      }
      _pinLimiter.reset();

      // 2. Pastikan tidak ada shift kasir terbuka di perangkat ini
      final activeShift =
          await ref.read(shiftRepositoryProvider).getActiveShift();
      if (activeShift != null) {
        throw Exception(
          'Shift #${activeShift.shiftNumber} masih terbuka. Tutup shift terlebih dahulu sebelum memutuskan perangkat.',
        );
      }

      // 3. Kirim antrean tertunda agar seluruh data transaksi aman
      final outboxDao = ref.read(syncOutboxDaoProvider);
      var unsyncedCount = await outboxDao.getUnsyncedCount();
      if (unsyncedCount > 0) {
        await ref.read(syncEngineProvider).syncNow(trigger: SyncTrigger.manual);
        unsyncedCount = await outboxDao.getUnsyncedCount();
        if (unsyncedCount > 0) {
          throw Exception(
            'Masih ada $unsyncedCount data transaksi atau shift yang belum tersinkron. Selesaikan sinkronisasi terlebih dahulu.',
          );
        }
      }

      // 4. Putus koneksi perangkat di sistem pusat dengan identitas terverifikasi
      await ref
          .read(authNotifierProvider.notifier)
          .unpairDevice(userId: activeUserId);

      // 5. Bersihkan sesi akun aktif
      ref.read(auth_pres.activeEmployeeProvider.notifier).logout();

      if (mounted) {
        Navigator.of(context).pop();
        context.go('/login');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Koneksi perangkat berhasil diputuskan.'),
              ],
            ),
            backgroundColor: SolluColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } on OpenShiftUnpairException catch (e) {
      unawaited(
        ref.read(syncEngineProvider).syncNow(trigger: SyncTrigger.manual),
      );
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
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

  @override
  Widget build(BuildContext context) {
    final activeEmployee = ref.watch(auth_pres.activeEmployeeProvider);
    final bool isAuthorized = activeEmployee != null &&
        auth_pres.ActiveEmployeePermissions(activeEmployee)
            .hasPermission('setting.device');

    if (!isAuthorized) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: SolluColors.surface,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: SolluColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 30,
                    color: SolluColors.danger,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Akses Ditolak',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  activeEmployee == null
                      ? 'Silakan masuk dengan akun yang memiliki izin mengelola perangkat.'
                      : 'Akun Anda (${activeEmployee['name']}) tidak memiliki izin mengelola perangkat.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: SolluColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(120, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final employeeName = (activeEmployee['name'] ?? 'Pengguna').toString();
    final employeeRole = (activeEmployee['role'] ?? 'Kasir').toString();
    final activeShift = ref.watch(activeShiftProvider).asData?.value;
    final hasBlockingShift = activeShift != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: SolluColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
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
                            'Diproses oleh: $employeeName ($employeeRole)',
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (hasBlockingShift
                            ? SolluColors.warning
                            : SolluColors.danger)
                        .withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (hasBlockingShift
                              ? SolluColors.warning
                              : SolluColors.danger)
                          .withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        hasBlockingShift
                            ? Icons.lock_clock_outlined
                            : Icons.warning_amber_rounded,
                        size: 20,
                        color: hasBlockingShift
                            ? SolluColors.warning
                            : SolluColors.danger,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          hasBlockingShift
                              ? 'Tidak dapat memutuskan perangkat: Shift #${activeShift.shiftNumber} masih terbuka. Tutup shift kasir terlebih dahulu sebelum memutuskan perangkat.'
                              : 'Tindakan ini akan menghapus seluruh data kasir di perangkat ini dan mengeluarkan akun aktif. Masukkan PIN Anda untuk melanjutkan.',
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
                if (hasBlockingShift)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.go('/pos');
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
                  )
                else ...[
                  Center(
                    child: Text(
                      'Masukkan PIN $employeeName',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _isLoading
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      : _PinSingleCharForm(
                          errorMessage: _errorMessage ?? '',
                          onCompleted: _handleUnpair,
                        ),
                ],
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed:
                          _isLoading ? null : () => Navigator.of(context).pop(),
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

class _PinSingleCharForm extends StatefulWidget {
  final ValueChanged<String> onCompleted;
  final String errorMessage;

  const _PinSingleCharForm({
    required this.onCompleted,
    required this.errorMessage,
  });

  @override
  State<_PinSingleCharForm> createState() => _PinSingleCharFormState();
}

class _PinSingleCharFormState extends State<_PinSingleCharForm> {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  final List<FocusNode> _listenerFocusNodes = List.generate(
    6,
    (_) => FocusNode(skipTraversal: true),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNodes[0].requestFocus();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _PinSingleCharForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorMessage.isNotEmpty &&
        oldWidget.errorMessage != widget.errorMessage) {
      for (final c in _controllers) {
        c.clear();
      }
      if (mounted) {
        _focusNodes[0].requestFocus();
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    for (final f in _listenerFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _onChanged(int index, String value) {
    if (value.isNotEmpty) {
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    }
    final pin = _controllers.map((c) => c.text).join();
    if (pin.length == 6) {
      widget.onCompleted(pin);
    }
  }

  Widget _buildSingleBox(int index) {
    final hasError = widget.errorMessage.isNotEmpty;
    return SizedBox(
      width: 48,
      height: 54,
      child: KeyboardListener(
        focusNode: _listenerFocusNodes[index],
        onKeyEvent: (event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace) {
            if (_controllers[index].text.isEmpty && index > 0) {
              _focusNodes[index - 1].requestFocus();
            }
          }
        },
        child: TextField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          obscureText: true,
          obscuringCharacter: '•',
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 1,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: SolluColors.primary,
          ),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            counterText: '',
            contentPadding: EdgeInsets.zero,
            filled: true,
            fillColor: SolluColors.surface,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError ? SolluColors.danger : SolluColors.neutral,
                width: hasError ? 2 : 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError ? SolluColors.danger : SolluColors.primary,
                width: 2,
              ),
            ),
          ),
          onChanged: (val) => _onChanged(index, val),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < 6; i++) ...[
                _buildSingleBox(i),
                if (i < 5) const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        if (widget.errorMessage.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            widget.errorMessage,
            style: const TextStyle(
              color: SolluColors.danger,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
