import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/theme/sollu_spacing.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/core/utils/currency_input_formatter.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class OpenShiftDialog extends ConsumerStatefulWidget {
  const OpenShiftDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const OpenShiftDialog(),
    );
  }

  @override
  ConsumerState<OpenShiftDialog> createState() => _OpenShiftDialogState();
}

class _OpenShiftDialogState extends ConsumerState<OpenShiftDialog> {
  final TextEditingController _cashController = TextEditingController();
  final TextEditingController _openingNoteController = TextEditingController();

  bool _isLoading = false;
  bool _prefilledFromLastShift = false;
  bool _isProgrammaticCashUpdate = false;
  bool _userEditedCash = false;

  String? _previousShiftId;
  double? _expectedOpeningCash;
  double _openingCash = 0.0;

  @override
  void initState() {
    super.initState();
    _cashController.addListener(_onOpeningCashChanged);
  }

  void _onOpeningCashChanged() {
    final parsed = CurrencyInputFormatter.parse(_cashController.text);
    if (!_isProgrammaticCashUpdate) {
      _userEditedCash = true;
    }
    if (mounted) {
      setState(() {
        _openingCash = parsed;
      });
    }
  }

  void _applyCarryOverIfNeeded(Shift? lastShift) {
    if (lastShift == null) return;
    _previousShiftId = lastShift.id;
    _expectedOpeningCash = lastShift.retainedCash;

    if (!_prefilledFromLastShift && !_userEditedCash) {
      _prefilledFromLastShift = true;
      if (lastShift.retainedCash > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _userEditedCash) return;
          _isProgrammaticCashUpdate = true;
          _cashController.text = CurrencyInputFormatter.format(
            lastShift.retainedCash.toInt(),
          );
          _openingCash = lastShift.retainedCash;
          _isProgrammaticCashUpdate = false;
          setState(() {});
        });
      }
    }
  }

  @override
  void dispose() {
    _cashController.removeListener(_onOpeningCashChanged);
    _cashController.dispose();
    _openingNoteController.dispose();
    super.dispose();
  }

  void _cancel() {
    if (_isLoading) return;
    final router = GoRouter.of(context);
    final currentPath = router.routerDelegate.currentConfiguration.uri.path;
    Navigator.of(context).pop();
    if (currentPath != '/dashboard') {
      router.go('/dashboard');
    }
  }

  Future<void> _submit() async {
    final openingCash = CurrencyInputFormatter.parse(_cashController.text);
    final activeEmployee = ref.read(activeEmployeeProvider);
    final userId = activeEmployee?['id']?.toString() ?? 'default-cashier';
    final note = _openingNoteController.text.trim();

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = ref.read(shiftRepositoryProvider);
      await repository.openShift(
        openingCash: openingCash,
        userId: userId,
        previousShiftId: _previousShiftId,
        expectedOpeningCash: _expectedOpeningCash,
        openingNote: note.isNotEmpty ? note : null,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Shift berhasil dibuka dengan kas awal ${CurrencyFormatter.format(openingCash.toInt())}',
            ),
            backgroundColor: SolluColors.success,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuka shift: $e'),
            backgroundColor: SolluColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final lastClosedShiftAsync = ref.watch(lastClosedShiftProvider);
    final lastClosedShift = lastClosedShiftAsync.maybeWhen(
      data: (s) => s,
      orElse: () => null,
    );
    _applyCarryOverIfNeeded(lastClosedShift);

    final cashierName =
        activeEmployee?['name']?.toString() ?? 'Kasir Default';
    final isRoot = activeEmployee?.isRootUser ?? false;
    final cashierRole = isRoot
        ? 'Akun Utama'
        : (activeEmployee?['role']?.toString() ?? 'Kasir');

    final double handoverDiscrepancy = _expectedOpeningCash != null
        ? (_openingCash - _expectedOpeningCash!)
        : 0.0;
    final bool hasCarryOverMismatch =
        _expectedOpeningCash != null &&
        _expectedOpeningCash! > 0 &&
        handoverDiscrepancy != 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _cancel();
        }
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          if (event.logicalKey == LogicalKeyboardKey.escape) {
            _cancel();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: SolluColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.wb_sunny_outlined,
                  color: SolluColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Buka Shift Kasir',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: SolluColors.textDark,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Masukkan modal awal (kas) di laci untuk memulai shift dengan akun kasir yang sedang aktif.',
                    style: TextStyle(
                      color: SolluColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Kasir yang Bertugas (Read-Only sesuai user login)
                  const Text(
                    'Kasir yang Bertugas',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: SolluColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: SolluColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: SolluColors.neutral),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 18,
                          color: SolluColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$cashierName ($cashierRole)',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: SolluColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (lastClosedShift != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: lastClosedShift.retainedCash > 0
                            ? SolluColors.primary.withValues(alpha: 0.06)
                            : SolluColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: lastClosedShift.retainedCash > 0
                              ? SolluColors.primary.withValues(alpha: 0.25)
                              : SolluColors.neutral,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 18,
                            color: lastClosedShift.retainedCash > 0
                                ? SolluColors.primary
                                : SolluColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              lastClosedShift.retainedCash > 0
                                  ? 'Modal bawaan dari saldo ditahan Shift #${lastClosedShift.shiftNumber}: ${CurrencyFormatter.format(lastClosedShift.retainedCash.toInt())}'
                                  : 'Shift #${lastClosedShift.shiftNumber} sebelumnya mengosongkan laci (Rp 0 ditahan).',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: SolluColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Text(
                    'Modal Awal (Kas di Laci)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: SolluColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _cashController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [CurrencyInputFormatter()],
                    autofocus: true,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.primary,
                    ),
                    decoration: InputDecoration(
                      prefixText: 'Rp ',
                      hintText: '0',
                      contentPadding: SolluSpacing.inputPadding,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),

                  if (hasCarryOverMismatch) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: handoverDiscrepancy > 0
                            ? SolluColors.warning.withValues(alpha: 0.1)
                            : SolluColors.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: handoverDiscrepancy > 0
                              ? SolluColors.warning
                              : SolluColors.danger,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Selisih Serah-Terima Modal:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: SolluColors.textDark,
                            ),
                          ),
                          Text(
                            handoverDiscrepancy > 0
                                ? '+${CurrencyFormatter.format(handoverDiscrepancy.toInt())}'
                                : CurrencyFormatter.format(
                                    handoverDiscrepancy.toInt(),
                                  ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: handoverDiscrepancy > 0
                                  ? SolluColors.warning
                                  : SolluColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (hasCarryOverMismatch ||
                      _openingNoteController.text.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Catatan Serah-Terima (Opsional)',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: SolluColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _openingNoteController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText:
                            'Contoh: Tambah uang receh Rp 50rb atau selisih fisik...',
                        contentPadding: SolluSpacing.inputPadding,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _isLoading ? null : _cancel,
              child: const Text(
                'Batal (Ke Dashboard)',
                style: TextStyle(
                  color: SolluColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: SolluColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Mulai Shift'),
            ),
          ],
        ),
      ),
    );
  }
}

class CloseShiftDialog extends ConsumerStatefulWidget {
  const CloseShiftDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (context) => const CloseShiftDialog(),
    );
  }

  @override
  ConsumerState<CloseShiftDialog> createState() => _CloseShiftDialogState();
}

class _CloseShiftDialogState extends ConsumerState<CloseShiftDialog> {
  final TextEditingController _actualCashController = TextEditingController();
  final TextEditingController _retainedCashController = TextEditingController();
  final TextEditingController _depositedCashController =
      TextEditingController();
  final TextEditingController _closingNoteController = TextEditingController();

  bool _isLoading = false;
  bool _isSyncingAllocation = false;
  bool _userEditedAllocation = false;
  bool _initializedPolicyTarget = false;

  double _actualCash = 0.0;
  double _retainedCash = 0.0;
  double _policyTargetRetained = 0.0;

  @override
  void initState() {
    super.initState();
    _actualCashController.addListener(_onActualCashChanged);
    _retainedCashController.addListener(_onRetainedCashChanged);
    _depositedCashController.addListener(_onDepositedCashChanged);
  }

  void _initPolicyTargetIfNeeded({
    required ShiftSummary summary,
    required String policy,
    required double fixedAmount,
  }) {
    if (_initializedPolicyTarget) return;
    _initializedPolicyTarget = true;
    switch (policy) {
      case 'follow_opening':
        _policyTargetRetained = summary.openingCash;
        break;
      case 'fixed':
        _policyTargetRetained = fixedAmount;
        break;
      case 'zero':
      default:
        _policyTargetRetained = 0.0;
        break;
    }
  }

  void _syncAllocationControllers({
    required double retained,
    required double deposited,
    bool updateRetainedText = true,
    bool updateDepositedText = true,
  }) {
    _isSyncingAllocation = true;
    if (updateRetainedText) {
      final text = retained > 0
          ? CurrencyInputFormatter.format(retained.toInt())
          : '0';
      if (_retainedCashController.text != text) {
        _retainedCashController.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    }
    if (updateDepositedText) {
      final text = deposited > 0
          ? CurrencyInputFormatter.format(deposited.toInt())
          : '0';
      if (_depositedCashController.text != text) {
        _depositedCashController.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    }
    _isSyncingAllocation = false;
  }

  void _onActualCashChanged() {
    if (_isSyncingAllocation) return;
    final parsedActual = CurrencyInputFormatter.parse(
      _actualCashController.text,
    );
    final double targetRetained = _userEditedAllocation
        ? _retainedCash
        : _policyTargetRetained;
    final double nextRetained = targetRetained.clamp(0.0, parsedActual);
    final double nextDeposited = (parsedActual - nextRetained).clamp(
      0.0,
      parsedActual,
    );

    setState(() {
      _actualCash = parsedActual;
      _retainedCash = nextRetained;
    });
    _syncAllocationControllers(
      retained: nextRetained,
      deposited: nextDeposited,
    );
  }

  void _onRetainedCashChanged() {
    if (_isSyncingAllocation) return;
    _userEditedAllocation = true;
    final raw = CurrencyInputFormatter.parse(_retainedCashController.text);
    final double clampedRetained = raw.clamp(0.0, _actualCash);
    final double nextDeposited = (_actualCash - clampedRetained).clamp(
      0.0,
      _actualCash,
    );

    setState(() {
      _retainedCash = clampedRetained;
    });
    _syncAllocationControllers(
      retained: clampedRetained,
      deposited: nextDeposited,
      updateRetainedText: raw > _actualCash,
      updateDepositedText: true,
    );
  }

  void _onDepositedCashChanged() {
    if (_isSyncingAllocation) return;
    _userEditedAllocation = true;
    final raw = CurrencyInputFormatter.parse(_depositedCashController.text);
    final double clampedDeposited = raw.clamp(0.0, _actualCash);
    final double nextRetained = (_actualCash - clampedDeposited).clamp(
      0.0,
      _actualCash,
    );

    setState(() {
      _retainedCash = nextRetained;
    });
    _syncAllocationControllers(
      retained: nextRetained,
      deposited: clampedDeposited,
      updateRetainedText: true,
      updateDepositedText: raw > _actualCash,
    );
  }

  void _applyRetainedPreset(double targetAmount) {
    _userEditedAllocation = true;
    final double nextRetained = targetAmount.clamp(0.0, _actualCash);
    final double nextDeposited = (_actualCash - nextRetained).clamp(
      0.0,
      _actualCash,
    );
    setState(() {
      _retainedCash = nextRetained;
    });
    _syncAllocationControllers(
      retained: nextRetained,
      deposited: nextDeposited,
    );
  }

  @override
  void dispose() {
    _actualCashController.removeListener(_onActualCashChanged);
    _retainedCashController.removeListener(_onRetainedCashChanged);
    _depositedCashController.removeListener(_onDepositedCashChanged);
    _actualCashController.dispose();
    _retainedCashController.dispose();
    _depositedCashController.dispose();
    _closingNoteController.dispose();
    super.dispose();
  }

  Future<void> _processCloseShift(Shift shift, ShiftSummary summary) async {
    try {
      final repository = ref.read(shiftRepositoryProvider);
      final double clampedRetained = _retainedCash.clamp(0.0, _actualCash);
      final double resolvedDeposited =
          (_actualCash - clampedRetained).clamp(0.0, _actualCash);
      final String closingNote = _closingNoteController.text.trim();

      final activeEmployee = ref.read(activeEmployeeProvider);
      await repository.closeShift(
        shiftId: shift.id,
        closingCash: _actualCash,
        expectedCash: summary.expectedCash,
        totalSales: summary.totalSales,
        retainedCash: clampedRetained,
        depositedCash: resolvedDeposited,
        closingNote: closingNote.isNotEmpty ? closingNote : null,
        closedByUserId: activeEmployee?['id']?.toString(),
      );

      // --- Cetak otomatis laporan shift (Z-Report lengkap dengan data aktual terpusat) ---
      if (ref.read(selectedPrinterProvider) != null) {
        printShiftReportAction(
          ref: ref,
          summary: summary,
          cashierUserId: shift.userId,
          closingCash: _actualCash,
          retainedCash: clampedRetained,
          depositedCash: resolvedDeposited,
          closingNote: closingNote.isNotEmpty ? closingNote : null,
          hideExpected: false,
        ).then((result) {
          if (!result.success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Gagal mencetak laporan otomatis: ${result.message}',
                ),
                backgroundColor: SolluColors.warning,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        });
      }
      // --------------------------------------------------------

      if (mounted) {
        Navigator.of(context).pop();
        context.go('/dashboard');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Shift berhasil ditutup! Laporan shift tercatat.'),
            backgroundColor: SolluColors.success,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menutup shift: $e'),
            backgroundColor: SolluColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submitCloseShift(Shift shift, ShiftSummary summary) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final txRepo = ref.read(transactionRepositoryProvider);

      // Paksa sinkronisasi terpusat via SyncEngine V2 sebelum menutup shift
      await ref.read(syncEngineProvider).syncNow(trigger: SyncTrigger.shift);

      // Pastikan semua transaksi sudah tersinkronisasi
      final unsyncedCount = await txRepo.getUnsyncedTransactionsCount();
      if (unsyncedCount > 0) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text(
                'Koneksi Internet Diperlukan',
                style: TextStyle(color: SolluColors.danger),
              ),
              content: Text(
                'Terdapat $unsyncedCount transaksi offline yang belum tersinkronisasi.\n\nHarap hubungkan perangkat ke internet agar data dapat dikirim ke server sebelum shift ditutup.\n\nAtau abaikan jika ini adalah kesalahan sistem/jaringan dan Anda harus mengakhiri shift.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: SolluColors.textMuted),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    setState(() {
                      _isLoading = true;
                    });
                    _processCloseShift(shift, summary);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.danger,
                  ),
                  child: const Text(
                    'Tutup Paksa Shift',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        }
        return; // Batalkan proses tutup shift normal
      }

      await _processCloseShift(shift, summary);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $e'),
            backgroundColor: SolluColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeShiftAsync = ref.watch(activeShiftProvider);
    final bool blindCloseShift = ref.watch(blindCloseShiftProvider);
    final String retainedPolicy = ref.watch(retainedCashPolicyProvider);
    final double defaultRetainedAmount = ref.watch(
      defaultRetainedCashAmountProvider,
    );

    return activeShiftAsync.when(
      data: (shift) {
        if (shift == null) {
          return AlertDialog(
            title: const Text('Tutup Shift (F12)'),
            content: const Text('Tidak ada shift yang sedang aktif.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tutup'),
              ),
            ],
          );
        }

        final summaryAsync = ref.watch(shiftSummaryProvider(shift.id));

        return AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: SolluColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.nightlight_round,
                  color: SolluColors.danger,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Tutup Shift Kasir (F12)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: SolluColors.textDark,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: summaryAsync.when(
              data: (summary) {
                _initPolicyTargetIfNeeded(
                  summary: summary,
                  policy: retainedPolicy,
                  fixedAmount: defaultRetainedAmount,
                );
                final double variance = _actualCash - summary.expectedCash;

                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SummaryRow(
                        'Modal Awal',
                        CurrencyFormatter.format(summary.openingCash.toInt()),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Pendapatan per Metode:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...summary.salesByPaymentMethod.entries.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: _SummaryRow(
                            '- ${e.key}',
                            CurrencyFormatter.format(e.value.toInt()),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Mutasi Kas Laci:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                              fontSize: 13,
                            ),
                          ),
                          TextButton.icon(
                            key: const Key('cash_movement_detail_button'),
                            onPressed: () => _CashMovementDetailDialog.show(
                              context,
                              summary.cashLogs,
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: SolluColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.receipt_long_outlined,
                              size: 15,
                            ),
                            label: Text(
                              summary.cashLogs.isNotEmpty
                                  ? 'Detail (${summary.cashLogs.length})'
                                  : 'Detail',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _SummaryRow(
                        'Kas Masuk (+)',
                        '+${CurrencyFormatter.format(summary.cashIn.toInt())}',
                        valueColor: SolluColors.success,
                      ),
                      const SizedBox(height: 4),
                      _SummaryRow(
                        'Kas Keluar (-)',
                        '-${CurrencyFormatter.format(summary.cashOut.toInt())}',
                        valueColor: SolluColors.danger,
                      ),
                      const Divider(height: 24, color: SolluColors.neutral),
                      if (!blindCloseShift) ...[
                        _SummaryRow(
                          'Ekspektasi Kas di Laci',
                          CurrencyFormatter.format(summary.expectedCash.toInt()),
                          isBold: true,
                        ),
                        const SizedBox(height: 16),
                      ] else ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: SolluColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: SolluColors.neutral),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.visibility_off_outlined,
                                size: 16,
                                color: SolluColors.textMuted,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Mode Blind Close aktif: hitung dan masukkan jumlah kas fisik di laci secara objektif.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const Text(
                        'Kas Aktual di Laci',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _actualCashController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [CurrencyInputFormatter()],
                        autofocus: true,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.primary,
                        ),
                        decoration: InputDecoration(
                          prefixText: 'Rp ',
                          hintText: '0',
                          contentPadding: SolluSpacing.inputPadding,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      if (!blindCloseShift) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Selisih Kas:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: SolluColors.textDark,
                              ),
                            ),
                            Text(
                              variance == 0
                                  ? 'Rp 0 (Pas)'
                                  : (variance > 0
                                        ? '+${CurrencyFormatter.format(variance.toInt())} (Lebih)'
                                        : '${CurrencyFormatter.format(variance.toInt())} (Kurang)'),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: variance == 0
                                    ? SolluColors.success
                                    : (variance > 0
                                          ? SolluColors.warning
                                          : SolluColors.danger),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: SolluColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SolluColors.neutral),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Alokasi Kas Akhir Laci',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: SolluColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tentukan saldo kas yang ditinggal di laci untuk modal shift berikutnya.',
                              style: TextStyle(
                                fontSize: 11,
                                color: SolluColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                ActionChip(
                                  label: const Text(
                                    'Kosongkan (Rp 0)',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                  onPressed: _actualCash >= 0
                                      ? () => _applyRetainedPreset(0)
                                      : null,
                                ),
                                if (summary.openingCash > 0)
                                  ActionChip(
                                    label: Text(
                                      'Sama dgn Modal Awal (${CurrencyFormatter.format(summary.openingCash.toInt())})',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    onPressed: _actualCash > 0
                                        ? () => _applyRetainedPreset(
                                            summary.openingCash,
                                          )
                                        : null,
                                  ),
                                if (retainedPolicy == 'fixed' &&
                                    defaultRetainedAmount > 0)
                                  ActionChip(
                                    label: Text(
                                      'Default Outlet (${CurrencyFormatter.format(defaultRetainedAmount.toInt())})',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    onPressed: _actualCash > 0
                                        ? () => _applyRetainedPreset(
                                            defaultRetainedAmount,
                                          )
                                        : null,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Ditahan (Modal Next)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                          color: SolluColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextField(
                                        key: const Key('retained_cash_field'),
                                        controller: _retainedCashController,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          CurrencyInputFormatter(),
                                        ],
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: SolluColors.primary,
                                        ),
                                        decoration: InputDecoration(
                                          prefixText: 'Rp ',
                                          hintText: '0',
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding:
                                              SolluSpacing.inputPadding,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Kas Disetor / Diambil',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                          color: SolluColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextField(
                                        key: const Key('deposited_cash_field'),
                                        controller: _depositedCashController,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          CurrencyInputFormatter(),
                                        ],
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: SolluColors.success,
                                        ),
                                        decoration: InputDecoration(
                                          prefixText: 'Rp ',
                                          hintText: '0',
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding:
                                              SolluSpacing.inputPadding,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),
                      const Text(
                        'Catatan Tutup Shift (Opsional)',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: SolluColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        key: const Key('closing_note_field'),
                        controller: _closingNoteController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText:
                              'Catatan selisih kas atau serah-terima laci...',
                          contentPadding: SolluSpacing.inputPadding,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
              loading: () => const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Text('Error kalkulasi: $err'),
            ),
          ),
          actions: [
            summaryAsync.maybeWhen(
              data: (summary) => TextButton.icon(
                onPressed: () async {
                  final double clampedRetained = _retainedCash.clamp(
                    0.0,
                    _actualCash,
                  );
                  final double resolvedDeposited =
                      (_actualCash - clampedRetained).clamp(0.0, _actualCash);
                  final String note = _closingNoteController.text.trim();
                  final hasActualCash =
                      _actualCashController.text.trim().isNotEmpty;
                  final result = await printShiftReportAction(
                    ref: ref,
                    summary: summary,
                    cashierUserId: shift.userId,
                    closingCash: hasActualCash ? _actualCash : null,
                    retainedCash: hasActualCash ? clampedRetained : null,
                    depositedCash: hasActualCash ? resolvedDeposited : null,
                    closingNote: note.isNotEmpty ? note : null,
                    hideExpected: blindCloseShift,
                  );

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(result.message),
                        backgroundColor: result.success
                            ? SolluColors.success
                            : SolluColors.danger,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.print, size: 18),
                label: const Text('Cetak Laporan'),
                style: TextButton.styleFrom(
                  foregroundColor: SolluColors.primary,
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Batal (Esc)',
                style: TextStyle(color: SolluColors.textMuted),
              ),
            ),
            summaryAsync.maybeWhen(
              data: (summary) => ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () => _submitCloseShift(shift, summary),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SolluColors.danger,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Akhiri Shift & Rekonsiliasi'),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        );
      },
      loading: () => const AlertDialog(
        content: SizedBox(
          height: 100,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (err, _) => AlertDialog(content: Text('Error: $err')),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _SummaryRow(
    this.label,
    this.value, {
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: isBold ? SolluColors.textDark : SolluColors.textMuted,
            fontSize: isBold ? 14 : 13,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: valueColor ??
                (isBold ? SolluColors.primary : SolluColors.textDark),
            fontSize: isBold ? 15 : 13,
          ),
        ),
      ],
    );
  }
}

class _CashMovementDetailDialog extends StatelessWidget {
  final List<ShiftCashLog> logs;

  const _CashMovementDetailDialog({required this.logs});

  static Future<void> show(BuildContext context, List<ShiftCashLog> logs) {
    return showDialog<void>(
      context: context,
      builder: (_) => _CashMovementDetailDialog(logs: logs),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: SolluColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.swap_vert_rounded,
                      color: SolluColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Rincian Kas Masuk & Keluar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: SolluColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: SolluColors.neutral),
              const SizedBox(height: 12),
              if (logs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 36,
                        color: SolluColors.textMuted,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Belum ada catatan kas masuk atau keluar pada shift ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: logs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      final isCashIn = log.type == 'cash_in';
                      final accentColor =
                          isCashIn ? SolluColors.success : SolluColors.danger;
                      final timeStr = DateFormat('dd/MM HH:mm')
                          .format(log.createdAt.toLocal());
                      final trimmedNote = log.note?.trim();

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: SolluColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SolluColors.neutral),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                isCashIn
                                    ? Icons.arrow_downward_rounded
                                    : Icons.arrow_upward_rounded,
                                size: 16,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        isCashIn ? 'Kas Masuk' : 'Kas Keluar',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: accentColor,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          timeStr,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: SolluColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    (trimmedNote != null &&
                                            trimmedNote.isNotEmpty)
                                        ? trimmedNote
                                        : 'Tanpa keterangan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: (trimmedNote != null &&
                                              trimmedNote.isNotEmpty)
                                          ? SolluColors.textDark
                                          : SolluColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${isCashIn ? '+' : '-'}${CurrencyFormatter.format(log.amount.toInt())}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
