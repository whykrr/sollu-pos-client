import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/core/utils/currency_input_formatter.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/pos_idle_lock_provider.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/edit_payment_method_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/pos/domain/split_payment_models.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/promo_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/utils/payment_method_ux_helper.dart';

/// Modal dialog checkout khusus mode Kasir Cepat (Fast Retail)
/// Desain standar industri ritel modern:
/// - Zero virtual numpad sentuh (100% keyboard & physical numpad)
/// - Kategori metode pembayaran dinamis dari metode aktif
/// - Navigasi sub-jenis QRIS via keyboard
/// - Input nominal tunai default kosong (Uang Pas via Space)
/// - Shortcut non-conflicting (Alt+1..N / Tab vs pengetikan angka nominal)
/// - Dialog post-tender ringkas dengan tombol "Cetak Ulang Struk" (P/Ctrl+P) & "Selesai" (Enter/Esc)
class FastRetailCheckoutDialog extends ConsumerStatefulWidget {
  final String? initialMethodType;

  const FastRetailCheckoutDialog({
    super.key,
    this.initialMethodType,
  });

  static Future<bool?> show(
    BuildContext context, {
    String? initialMethodType,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => FastRetailCheckoutDialog(
        initialMethodType: initialMethodType,
      ),
    );
  }

  @override
  ConsumerState<FastRetailCheckoutDialog> createState() =>
      _FastRetailCheckoutDialogState();
}

class _PaymentCategory {
  final String title;
  final String typeKey;
  final IconData icon;
  final List<PaymentMethod> methods;

  _PaymentCategory({
    required this.title,
    required this.typeKey,
    required this.icon,
    required this.methods,
  });
}

class _FastRetailCheckoutDialogState
    extends ConsumerState<FastRetailCheckoutDialog> {
  final TextEditingController _cashReceivedController =
      TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final FocusNode _dialogFocusNode = FocusNode();
  late final FocusNode _cashReceivedFocusNode;
  final FocusNode _referenceFocusNode = FocusNode();

  int _selectedCategoryIndex = 0;
  int _selectedQrisIndex = 0;
  int _selectedQuickCashIndex = -1;
  double _lastCalculatedGrandTotal = 0.0;
  double _lastTargetAmount = 0.0;
  PaymentMethod? _selectedMethod;
  double _cashReceived = 0.0;
  bool _isProcessing = false;
  bool _autoPrintReceipt = true;
  bool _awaitingNonCashConfirm = false;

  // State Split Tender (100% Keyboard-First)
  bool _isSplitMode = false;
  final List<SplitTenderLine> _splitTenders = [];

  @override
  void initState() {
    super.initState();
    final autoPrint =
        ref.read(outletSettingsServiceProvider).getAutoPrint();
    _autoPrintReceipt = autoPrint;

    _cashReceivedFocusNode = FocusNode(
      debugLabel: 'CashReceivedField',
      onKeyEvent: _handleCashFieldKeyEvent,
    );

    // Nilai awal uang tunai kosong (bukan uang pas, uang pas muncul via Space)
    _cashReceivedController.text = '';
    _cashReceived = 0.0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _cashReceivedFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _cashReceivedController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    _dialogFocusNode.dispose();
    _cashReceivedFocusNode.dispose();
    _referenceFocusNode.dispose();
    super.dispose();
  }

  List<_PaymentCategory> _buildDynamicCategories(List<PaymentMethod> methods) {
    final categories = <_PaymentCategory>[];

    // 1. Tunai
    final cashMethods = methods.where((m) {
      final t = m.type.toLowerCase();
      final n = m.name.toLowerCase();
      return t == 'cash' || n.contains('tunai');
    }).toList();
    if (cashMethods.isNotEmpty) {
      categories.add(
        _PaymentCategory(
          title: 'Tunai',
          typeKey: 'cash',
          icon: Icons.payments_outlined,
          methods: cashMethods,
        ),
      );
    }

    // 2. QRIS
    final qrisMethods = methods.where((m) {
      return m.type.toLowerCase() == 'qris' || m.name.toLowerCase().contains('qris');
    }).toList();
    if (qrisMethods.isNotEmpty) {
      categories.add(
        _PaymentCategory(
          title: 'QRIS',
          typeKey: 'qris',
          icon: Icons.qr_code_scanner,
          methods: qrisMethods,
        ),
      );
    }

    // 3. Kartu / EDC
    final cardMethods = methods.where((m) {
      final t = m.type.toLowerCase();
      final n = m.name.toLowerCase();
      return ['edc', 'debit', 'credit'].contains(t) ||
          n.contains('edc') ||
          n.contains('debit') ||
          n.contains('kartu');
    }).toList();
    if (cardMethods.isNotEmpty) {
      categories.add(
        _PaymentCategory(
          title: 'Kartu EDC',
          typeKey: 'edc',
          icon: Icons.credit_card,
          methods: cardMethods,
        ),
      );
    }

    // 4. Transfer Bank
    final transferMethods = methods.where((m) {
      final t = m.type.toLowerCase();
      final n = m.name.toLowerCase();
      return ['bank_transfer', 'transfer'].contains(t) ||
          n.contains('transfer') ||
          n.contains('bank');
    }).toList();
    if (transferMethods.isNotEmpty) {
      categories.add(
        _PaymentCategory(
          title: 'Transfer',
          typeKey: 'transfer',
          icon: Icons.account_balance,
          methods: transferMethods,
        ),
      );
    }

    // 5. Metode Lainnya jika ada yang belum tercover
    final coveredIds = categories
        .expand((c) => c.methods)
        .map((m) => m.id)
        .toSet();
    final otherMethods =
        methods.where((m) => !coveredIds.contains(m.id)).toList();
    if (otherMethods.isNotEmpty) {
      categories.add(
        _PaymentCategory(
          title: 'Lainnya',
          typeKey: 'other',
          icon: Icons.payment,
          methods: otherMethods,
        ),
      );
    }

    return categories;
  }

  void _selectCategory(
    int index,
    List<_PaymentCategory> categories,
    double grandTotal,
  ) {
    if (index < 0 || index >= categories.length) return;
    final cat = categories[index];

    setState(() {
      _selectedCategoryIndex = index;
      _selectedQrisIndex = 0;
      _selectedMethod = cat.methods.first;
      _awaitingNonCashConfirm = false;

      if (_isSplitMode) {
        _cashReceived = 0.0;
        _cashReceivedController.clear();
        _referenceController.clear();
        _cashReceivedFocusNode.requestFocus();
      } else if (cat.typeKey == 'cash') {
        _cashReceivedFocusNode.requestFocus();
      } else {
        _cashReceivedFocusNode.unfocus();
        _cashReceived = grandTotal;
        final policy = _selectedMethod?.referencePolicy ?? 'optional';
        if (policy == 'mandatory') {
          _referenceFocusNode.requestFocus();
        } else {
          _referenceFocusNode.unfocus();
          _dialogFocusNode.requestFocus();
        }
      }
    });
  }

  void _selectQuickCash(double amount, [int? index]) {
    setState(() {
      _selectedQuickCashIndex = index ?? -1;
      _cashReceived = amount;
      _cashReceivedController.text =
          CurrencyInputFormatter.format(amount.toInt());
      _cashReceivedController.selection = TextSelection.collapsed(
        offset: _cashReceivedController.text.length,
      );
    });
    _cashReceivedFocusNode.requestFocus();
  }

  void _selectExactCash(double grandTotal) {
    setState(() {
      _selectedQuickCashIndex = -1;
      _cashReceived = grandTotal;
      _cashReceivedController.text =
          CurrencyInputFormatter.format(grandTotal.toInt());
      _cashReceivedController.selection = TextSelection.collapsed(
        offset: _cashReceivedController.text.length,
      );
    });
    _cashReceivedFocusNode.requestFocus();
  }

  KeyEventResult _handleCashFieldKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;
    final isCtrl = HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;

    // Space: Uang Pas / Sisa Pas
    if (key == LogicalKeyboardKey.space) {
      final target = _isSplitMode ? _lastTargetAmount : _lastCalculatedGrandTotal;
      if (target > 0) {
        _selectExactCash(target);
        return KeyEventResult.handled;
      }
    }

    // Ctrl + 1..4: Shortcut Template Nominal Cepat
    if (isCtrl) {
      final target = _isSplitMode ? _lastTargetAmount : _lastCalculatedGrandTotal;
      final quickOptions = _getQuickCashOptions(target);
      for (int i = 0; i < quickOptions.length && i < 4; i++) {
        final digitKey = LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i);
        final numpadKey = LogicalKeyboardKey(LogicalKeyboardKey.numpad1.keyId + i);
        if (key == digitKey || key == numpadKey) {
          _selectQuickCash(quickOptions[i], i);
          return KeyEventResult.handled;
        }
      }
    }

    // F1..F4: Shortcut Template Nominal Cepat
    final fKeys = [
      LogicalKeyboardKey.f1,
      LogicalKeyboardKey.f2,
      LogicalKeyboardKey.f3,
      LogicalKeyboardKey.f4,
    ];
    final target = _isSplitMode ? _lastTargetAmount : _lastCalculatedGrandTotal;
    final quickOptions = _getQuickCashOptions(target);
    for (int i = 0; i < quickOptions.length && i < fKeys.length; i++) {
      if (key == fKeys[i]) {
        _selectQuickCash(quickOptions[i], i);
        return KeyEventResult.handled;
      }
    }

    // Arrow Down / Up: Navigasi Template Nominal
    if (key == LogicalKeyboardKey.arrowDown) {
      if (quickOptions.isNotEmpty) {
        final nextIdx = (_selectedQuickCashIndex + 1) % quickOptions.length;
        _selectQuickCash(quickOptions[nextIdx], nextIdx);
        return KeyEventResult.handled;
      }
    } else if (key == LogicalKeyboardKey.arrowUp) {
      if (quickOptions.isNotEmpty) {
        final prevIdx = (_selectedQuickCashIndex - 1 + quickOptions.length) % quickOptions.length;
        _selectQuickCash(quickOptions[prevIdx], prevIdx);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  List<double> _getQuickCashOptions(double total) {
    if (total <= 0) return [10000.0, 20000.0, 50000.0, 100000.0];

    final Set<double> options = {};

    // 1. Nominal pecahan standar >= total
    final denominations = [10000.0, 20000.0, 50000.0, 100000.0];
    for (final denom in denominations) {
      if (denom >= total) {
        options.add(denom);
      }
    }

    // 2. Kelipatan bulat berikutnya (+50rb, +100rb, +200rb)
    final nextRound50k = ((total / 50000.0).floor() + 1) * 50000.0;
    options.add(nextRound50k);

    final nextRound100k = ((total / 100000.0).floor() + 1) * 100000.0;
    options.add(nextRound100k);

    final nextRound200k = ((total / 100000.0).floor() + 2) * 100000.0;
    options.add(nextRound200k);

    final list = options.where((o) => o >= total).toList()..sort();
    return list.take(4).toList();
  }

  void _toggleSplitMode(double grandTotal) {
    if (_isSplitMode && _splitTenders.isNotEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hapus daftar pembayaran terlebih dahulu (Alt+Backspace) untuk keluar dari mode Bayar Split.',
          ),
          backgroundColor: SolluColors.warning,
          duration: Duration(milliseconds: 1800),
        ),
      );
      return;
    }

    setState(() {
      _isSplitMode = !_isSplitMode;
      _splitTenders.clear();
      _selectedQuickCashIndex = -1;
      _cashReceived = 0.0;
      _cashReceivedController.clear();
      _referenceController.clear();
    });
    _cashReceivedFocusNode.requestFocus();
  }

  void _removeLastSplitTender() {
    if (_splitTenders.isEmpty) return;
    setState(() {
      _splitTenders.removeLast();
      _cashReceived = 0.0;
      _cashReceivedController.clear();
    });
    _cashReceivedFocusNode.requestFocus();
  }

  void _removeSplitTenderById(String id) {
    setState(() {
      _splitTenders.removeWhere((l) => l.id == id);
      _cashReceived = 0.0;
      _cashReceivedController.clear();
    });
    _cashReceivedFocusNode.requestFocus();
  }

  Future<void> _handlePaymentSubmit(double grandTotal) async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) return;

    final splitSettings = ref.read(splitPaymentSettingsProvider);
    List<SplitTenderLine>? resolvedTenders;

    if (_isSplitMode) {
      final workingTenders = List<SplitTenderLine>.from(_splitTenders);
      final remaining = SplitTenderCalculator.remainingBalance(
        grandTotal,
        workingTenders,
      );

      if (remaining > 0.01) {
        if (_selectedMethod == null) return;
        final bool isSelectedCash =
            SplitTenderCalculator.isCashMethod(_selectedMethod!);
        // Di mode split, jika non-tunai dan kolom nominal kosong -> otomatis isi Sisa Tagihan
        final double effectiveAmount =
            (!isSelectedCash && _cashReceived <= 0) ? remaining : _cashReceived;

        final validation = SplitTenderCalculator.validateAddTender(
          method: _selectedMethod!,
          amount: effectiveAmount,
          reference: _referenceController.text,
          grandTotal: grandTotal,
          existingLines: workingTenders,
          maxPayments: splitSettings.maxPayments,
        );

        if (!validation.isValid) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(validation.errorMessage!),
              backgroundColor: SolluColors.danger,
              duration: const Duration(milliseconds: 1800),
            ),
          );
          if (validation.requiresReferenceFocus) {
            _referenceFocusNode.requestFocus();
          } else {
            _cashReceivedFocusNode.requestFocus();
          }
          return;
        }

        workingTenders.add(validation.line!);
      }

      if (!SplitTenderCalculator.isFullyPaid(grandTotal, workingTenders)) {
        // Masih ada sisa tagihan -> masukkan tender ke daftar dan siapkan untuk metode berikutnya
        setState(() {
          _splitTenders
            ..clear()
            ..addAll(workingTenders);
          _selectedQuickCashIndex = -1;
          _cashReceived = 0.0;
          _cashReceivedController.clear();
          _referenceController.clear();
        });
        _cashReceivedFocusNode.requestFocus();
        return;
      }

      resolvedTenders = workingTenders;
    } else {
      if (_selectedMethod == null) return;

      final isCash = SplitTenderCalculator.isCashMethod(_selectedMethod!);

      if (isCash && _cashReceived < grandTotal) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Uang yang diterima kurang dari total tagihan!'),
            backgroundColor: SolluColors.danger,
            duration: Duration(milliseconds: 1500),
          ),
        );
        _cashReceivedFocusNode.requestFocus();
        return;
      }

      final policy = _selectedMethod!.referencePolicy;
      if (policy == 'mandatory' && _referenceController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Nomor referensi / approval code wajib diisi untuk ${_selectedMethod!.name}!',
            ),
            backgroundColor: SolluColors.danger,
            duration: const Duration(milliseconds: 1500),
          ),
        );
        _referenceFocusNode.requestFocus();
        return;
      }

      // Layered UX Guard: Konfirmasi eksplisit kedua khusus Non-Tunai
      if (!isCash && !_awaitingNonCashConfirm) {
        setState(() => _awaitingNonCashConfirm = true);
        _dialogFocusNode.requestFocus();
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pastikan dana ${CurrencyFormatter.format(grandTotal.toInt())} sudah diterima di ${_selectedMethod!.name}. Tekan Enter / klik sekali lagi untuk menyelesaikan.',
            ),
            backgroundColor: SolluColors.warning,
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }
      _awaitingNonCashConfirm = false;
    }

    setState(() => _isProcessing = true);

    try {
      final appliedDiscount = ref.read(appliedDiscountProvider);
      final activeShift = ref.read(activeShiftProvider).asData?.value;
      final activeEmployee = ref.read(activeEmployeeProvider);
      final taxRate = ref.read(activeTaxRateProvider);
      final serviceChargeRate = ref.read(activeServiceChargeRateProvider);
      final taxIncluded = ref.read(taxIncludedInPriceProvider);

      final double subtotal = cart.fold(
        0.0,
        (sum, item) => sum + item.calculatedSubtotal,
      );
      final double discountAmount = appliedDiscount != null
          ? appliedDiscount.calculateDiscount(subtotal)
          : 0.0;
      final double taxableAmount =
          (subtotal - discountAmount).clamp(0.0, double.infinity);
      final double tax = calculateTaxAmount(
        taxableAmount: taxableAmount,
        taxRate: taxRate,
        taxIncludedInPrice: taxIncluded,
      );
      final double serviceCharge = serviceChargeRate > 0
          ? (taxableAmount * (serviceChargeRate / 100.0))
          : 0.0;

      final bool isSingleCash = resolvedTenders == null &&
          SplitTenderCalculator.isCashMethod(_selectedMethod!);
      final double changeAmount = resolvedTenders != null
          ? SplitTenderCalculator.totalChange(resolvedTenders)
          : (isSingleCash ? (_cashReceived - grandTotal) : 0.0);
      final String? singleRef = _referenceController.text.trim().isNotEmpty
          ? _referenceController.text.trim()
          : null;

      final repository = ref.read(transactionRepositoryProvider);
      final customer = ref.read(selectedCustomerProvider);
      final txResult = await repository.createTransaction(
        shiftId: activeShift?.id,
        cashierId: activeEmployee?['id']?.toString(),
        cashierName: activeEmployee?['name']?.toString(),
        customerId: customer?.id,
        items: cart,
        subtotal: subtotal,
        discountAmount: discountAmount,
        discountType: appliedDiscount?.type,
        discountValue: appliedDiscount?.value,
        promoName: appliedDiscount?.name,
        promoId: appliedDiscount?.promoId,
        taxAmount: tax,
        serviceChargeAmount: serviceCharge,
        total: grandTotal,
        paymentMethod: resolvedTenders != null
            ? resolvedTenders.first.method
            : _selectedMethod!,
        cashReceived: resolvedTenders != null
            ? null
            : (isSingleCash ? _cashReceived : grandTotal),
        changeAmount: resolvedTenders != null ? null : changeAmount,
        paymentReference: resolvedTenders != null ? null : singleRef,
        multiPayments: resolvedTenders != null
            ? SplitTenderCalculator.toRepositoryMultiPayments(resolvedTenders)
            : null,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
        type: 'walk_in',
      );

      if (mounted) {
        final printerConfig = ref.read(selectedPrinterProvider);
        final bool anyTenderOpensDrawer = resolvedTenders != null
            ? SplitTenderCalculator.shouldOpenCashDrawer(resolvedTenders)
            : (_selectedMethod?.openCashDrawer ?? false);
        final bool shouldOpenDrawer =
            anyTenderOpensDrawer && (printerConfig?.openCashDrawer ?? false);

        if (shouldOpenDrawer && !_autoPrintReceipt) {
          openCashDrawerAction(ref: ref);
        }

        if (_autoPrintReceipt) {
          printTransactionReceiptAction(
            ref: ref,
            transactionId: txResult.transaction.id,
          );
        }

        _showSuccessDialog(
          txResult.transaction,
          resolvedTenders != null ? resolvedTenders.first.method : _selectedMethod!,
          changeAmount,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memproses transaksi: $e'),
            backgroundColor: SolluColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showSuccessDialog(
    Transaction tx,
    PaymentMethod method,
    double changeAmount,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        void finishAndReturn() {
          Navigator.of(dialogCtx).pop(); // Tutup success dialog
          Navigator.of(context).pop(true); // Tutup checkout dialog
          // Bersihkan cart dan diskon
          ref.read(cartProvider.notifier).clearCart();
          ref.read(appliedDiscountProvider.notifier).clearDiscount();
          ref.read(selectedCustomerProvider.notifier).clearCustomer();
          ref.read(posSelectedCategoryProvider.notifier).setCategory(null);
          ref.read(posSearchQueryProvider.notifier).setQuery('');
          ref.read(posLockProvider.notifier).lockAfterTransactionIfNeeded();
        }

        void reprintReceipt() {
          printTransactionReceiptAction(
            ref: ref,
            transactionId: tx.id,
          );
          ScaffoldMessenger.of(dialogCtx).hideCurrentSnackBar();
          ScaffoldMessenger.of(dialogCtx).showSnackBar(
            const SnackBar(
              content: Text('Mencetak ulang struk...'),
              duration: Duration(milliseconds: 1000),
            ),
          );
        }

        return Focus(
          autofocus: true,
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            final key = event.logicalKey;

            // P atau Ctrl+P: Cetak ulang struk
            if (key == LogicalKeyboardKey.keyP) {
              reprintReceipt();
              return KeyEventResult.handled;
            }

            // Enter, Space, atau Esc: Selesai & Kembali ke kasir
            if (key == LogicalKeyboardKey.enter ||
                key == LogicalKeyboardKey.numpadEnter ||
                key == LogicalKeyboardKey.space ||
                key == LogicalKeyboardKey.escape) {
              finishAndReturn();
              return KeyEventResult.handled;
            }

            return KeyEventResult.ignored;
          },
          child: AlertDialog(
            backgroundColor: SolluColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: SolluColors.neutral, width: 1.0),
            ),
            contentPadding: const EdgeInsets.all(24),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD1FAE5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: SolluColors.success,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pembayaran Berhasil!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'No. Transaksi: ${tx.transactionNumber}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: SolluColors.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                if (changeAmount > 0) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: SolluColors.success.withValues(alpha: 0.3),
                        width: 1.0,
                      ),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Kembalian',
                          style: TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          CurrencyFormatter.format(changeAmount.toInt()),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          side: const BorderSide(
                            color: SolluColors.neutral,
                            width: 1.0,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: reprintReceipt,
                        icon: const Icon(Icons.print, size: 18),
                        label: const Text('Cetak Ulang (P)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SolluColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: finishAndReturn,
                        child: const Text('Selesai (Enter)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () {
                    EditPaymentMethodDialog.show(
                      dialogCtx,
                      transactionId: tx.id,
                    );
                  },
                  icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                  label: const Text(
                    'Salah Metode Bayar?',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: SolluColors.warning,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  KeyEventResult _handleDialogKeyEvents({
    required KeyEvent event,
    required List<_PaymentCategory> categories,
    required double grandTotal,
    required bool isUnderpaid,
  }) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;
    final isAlt = HardwareKeyboard.instance.isAltPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;

    // 1. Esc: Batal & Kembali ke kasir
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop(false);
      return KeyEventResult.handled;
    }

    // 2a. Alt+S: Toggle Mode Pembayaran Split (jika diizinkan oleh feature gating & outlet)
    if (isAlt && key == LogicalKeyboardKey.keyS) {
      if (ref.read(canUseSplitTenderProvider)) {
        _toggleSplitMode(grandTotal);
        return KeyEventResult.handled;
      }
    }

    // 2b. Alt+Backspace: Hapus baris tender split terakhir tanpa mouse
    if (isAlt && key == LogicalKeyboardKey.backspace) {
      if (_isSplitMode && _splitTenders.isNotEmpty) {
        _removeLastSplitTender();
        return KeyEventResult.handled;
      }
    }

    // 2c. Alt + 1..N: Akses cepat metode pembayaran tanpa bertabrakan dengan pengetikan angka
    if (isAlt) {
      for (int i = 0; i < categories.length && i < 9; i++) {
        final digitKey = LogicalKeyboardKey(
          LogicalKeyboardKey.digit1.keyId + i,
        );
        final numpadKey = LogicalKeyboardKey(
          LogicalKeyboardKey.numpad1.keyId + i,
        );
        if (key == digitKey || key == numpadKey) {
          _selectCategory(i, categories, grandTotal);
          return KeyEventResult.handled;
        }
      }
    }

    // 3. Tab / Shift+Tab saat fokus BUKAN di field input: Navigasi kategori
    final isEditingText = _cashReceivedFocusNode.hasFocus ||
        _referenceFocusNode.hasFocus;

    if (!isEditingText) {
      if (key == LogicalKeyboardKey.tab) {
        final nextIdx = isShift
            ? (_selectedCategoryIndex - 1 + categories.length) % categories.length
            : (_selectedCategoryIndex + 1) % categories.length;
        _selectCategory(nextIdx, categories, grandTotal);
        return KeyEventResult.handled;
      }

      if (key == LogicalKeyboardKey.arrowRight) {
        final nextIdx = (_selectedCategoryIndex + 1) % categories.length;
        _selectCategory(nextIdx, categories, grandTotal);
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.arrowLeft) {
        final prevIdx = (_selectedCategoryIndex - 1 + categories.length) % categories.length;
        _selectCategory(prevIdx, categories, grandTotal);
        return KeyEventResult.handled;
      }
    }

    // 4. Space: Uang Pas / Sisa Pas instan
    if (categories.isNotEmpty &&
        (_isSplitMode || categories[_selectedCategoryIndex].typeKey == 'cash')) {
      final targetAmount = _isSplitMode ? _lastTargetAmount : grandTotal;
      if (key == LogicalKeyboardKey.space) {
        _selectExactCash(targetAmount);
        return KeyEventResult.handled;
      }

      if (categories[_selectedCategoryIndex].typeKey == 'cash') {
        // 4b. Ctrl+1..4 & F1..F4: Shortcut Template Nominal Cepat
        final isCtrl = HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed;
        final quickOptions = _getQuickCashOptions(targetAmount);

        if (isCtrl) {
          for (int i = 0; i < quickOptions.length && i < 4; i++) {
            final digitKey = LogicalKeyboardKey(
              LogicalKeyboardKey.digit1.keyId + i,
            );
            final numpadKey = LogicalKeyboardKey(
              LogicalKeyboardKey.numpad1.keyId + i,
            );
            if (key == digitKey || key == numpadKey) {
              _selectQuickCash(quickOptions[i], i);
              return KeyEventResult.handled;
            }
          }
        }

        final fKeys = [
          LogicalKeyboardKey.f1,
          LogicalKeyboardKey.f2,
          LogicalKeyboardKey.f3,
          LogicalKeyboardKey.f4,
        ];
        for (int i = 0; i < quickOptions.length && i < fKeys.length; i++) {
          if (key == fKeys[i]) {
            _selectQuickCash(quickOptions[i], i);
            return KeyEventResult.handled;
          }
        }

        // 4c. Arrow Down / Up: Navigasi Template Nominal
        if (key == LogicalKeyboardKey.arrowDown) {
          if (quickOptions.isNotEmpty) {
            final nextIdx = (_selectedQuickCashIndex + 1) % quickOptions.length;
            _selectQuickCash(quickOptions[nextIdx], nextIdx);
            return KeyEventResult.handled;
          }
        } else if (key == LogicalKeyboardKey.arrowUp) {
          if (quickOptions.isNotEmpty) {
            final prevIdx = (_selectedQuickCashIndex - 1 + quickOptions.length) % quickOptions.length;
            _selectQuickCash(quickOptions[prevIdx], prevIdx);
            return KeyEventResult.handled;
          }
        }
      }
    }

    // 5. Arrow Up / Down: Navigasi Sub-Jenis QRIS (saat kategori QRIS aktif)
    if (categories.isNotEmpty &&
        categories[_selectedCategoryIndex].typeKey == 'qris') {
      final qrisMethods = categories[_selectedCategoryIndex].methods;
      if (qrisMethods.length > 1) {
        if (key == LogicalKeyboardKey.arrowDown) {
          setState(() {
            _selectedQrisIndex = (_selectedQrisIndex + 1) % qrisMethods.length;
            _selectedMethod = qrisMethods[_selectedQrisIndex];
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            _selectedQrisIndex = (_selectedQrisIndex - 1 + qrisMethods.length) % qrisMethods.length;
            _selectedMethod = qrisMethods[_selectedQrisIndex];
          });
          return KeyEventResult.handled;
        }
      }
    }

    // 6. Enter / NumpadEnter: Tender / Tambah Split / Bayar
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (!_isProcessing && (_isSplitMode || !isUnderpaid) && _selectedMethod != null) {
        _handlePaymentSubmit(grandTotal);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final activeShift = ref.watch(activeShiftProvider).asData?.value;
    final paymentMethodsAsync = ref.watch(activePaymentMethodsProvider);
    final cart = ref.watch(cartProvider);
    final appliedDiscount = ref.watch(appliedDiscountProvider);
    final taxRate = ref.watch(activeTaxRateProvider);
    final serviceChargeRate = ref.watch(activeServiceChargeRateProvider);
    final taxIncluded = ref.watch(taxIncludedInPriceProvider);
    final roundingEnabled = ref.watch(roundingEnabledProvider);
    final roundingMode = ref.watch(roundingModeProvider);
    final splitSettings = ref.watch(splitPaymentSettingsProvider);
    final canSplitTender = splitSettings.canUseSplitTender;
    if (!canSplitTender && _isSplitMode) {
      _isSplitMode = false;
      _splitTenders.clear();
    }

    final double subtotal = cart.fold(
      0.0,
      (sum, item) => sum + item.calculatedSubtotal,
    );
    final double discountAmount = appliedDiscount != null
        ? appliedDiscount.calculateDiscount(subtotal)
        : 0.0;
    final double taxableAmount =
        (subtotal - discountAmount).clamp(0.0, double.infinity);
    final double tax = calculateTaxAmount(
      taxableAmount: taxableAmount,
      taxRate: taxRate,
      taxIncludedInPrice: taxIncluded,
    );
    final double serviceCharge = serviceChargeRate > 0
        ? (taxableAmount * (serviceChargeRate / 100.0))
        : 0.0;
    final double baseGrandTotal = calculateGrandTotal(
      taxableAmount: taxableAmount,
      taxAmount: tax,
      serviceChargeAmount: serviceCharge,
      taxIncludedInPrice: taxIncluded,
    );

    return paymentMethodsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text('Gagal memuat metode pembayaran: $e'),
      ),
      data: (methods) {
        final categories = _buildDynamicCategories(methods);
        if (categories.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada metode pembayaran aktif.',
              style: TextStyle(color: SolluColors.textMuted),
            ),
          );
        }

        // Inisialisasi selected method (patuhi toggle require_explicit_payment_method)
        final requireExplicit = ref.watch(requireExplicitPaymentMethodProvider);
        if (_selectedMethod == null) {
          if (widget.initialMethodType != null) {
            final matchIdx = categories.indexWhere(
              (c) => c.typeKey == widget.initialMethodType!.toLowerCase(),
            );
            if (matchIdx != -1) {
              _selectedCategoryIndex = matchIdx;
            }
            _selectedCategoryIndex =
                _selectedCategoryIndex.clamp(0, categories.length - 1);
            _selectedMethod = categories[_selectedCategoryIndex].methods.first;
          } else if (!requireExplicit) {
            _selectedCategoryIndex =
                _selectedCategoryIndex.clamp(0, categories.length - 1);
            _selectedMethod = categories[_selectedCategoryIndex].methods.first;
          }
        }

        final isCash = _selectedMethod?.type == 'cash' ||
            (_selectedMethod?.name.toLowerCase().contains('tunai') ?? false);
        final double grandTotal = !_isSplitMode && isCash && roundingEnabled
            ? applyCashRounding(
                amount: baseGrandTotal,
                roundingEnabled: true,
                roundingMode: roundingMode,
              )
            : baseGrandTotal;

        final double splitRemaining = _isSplitMode
            ? SplitTenderCalculator.remainingBalance(grandTotal, _splitTenders)
            : grandTotal;
        final double splitPaid = _isSplitMode
            ? SplitTenderCalculator.totalPaidNet(_splitTenders)
            : 0.0;
        final double activeTargetAmount = _isSplitMode ? splitRemaining : grandTotal;
        final double change = isCash ? (_cashReceived - activeTargetAmount) : 0.0;
        final bool isUnderpaid = !_isSplitMode && isCash && _cashReceived < grandTotal;
        _lastCalculatedGrandTotal = grandTotal;
        _lastTargetAmount = activeTargetAmount;

        return Focus(
          focusNode: _dialogFocusNode,
          autofocus: true,
          onKeyEvent: (node, event) => _handleDialogKeyEvents(
            event: event,
            categories: categories,
            grandTotal: grandTotal,
            isUnderpaid: isUnderpaid,
          ),
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: _isSplitMode
                  ? const BorderSide(color: SolluColors.primary, width: 2.0)
                  : const BorderSide(color: SolluColors.neutral, width: 1.0),
            ),
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 24,
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 720,
                maxHeight: _isSplitMode ? 720 : 620,
              ),
              child: Scaffold(
                backgroundColor: SolluColors.background,
                appBar: AppBar(
                  backgroundColor: Colors.white,
                  elevation: 0,
                  automaticallyImplyLeading: false,
                  titleSpacing: 16,
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: SolluColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.point_of_sale,
                          size: 20,
                          color: SolluColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Pembayaran',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (activeEmployee != null) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: SolluColors.background,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: SolluColors.neutral,
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              activeEmployee['name']?.toString().trim().isNotEmpty == true
                                  ? activeEmployee['name'].toString().trim()
                                  : 'Kasir',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: SolluColors.textDark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      if (activeShift != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: SolluColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Shift #${activeShift.shiftNumber}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: SolluColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: SolluColors.textMuted,
                        size: 20,
                      ),
                      tooltip: 'Batal (Esc)',
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(width: 8),
                  ],
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(1.0),
                    child: Container(color: SolluColors.neutral, height: 1.0),
                  ),
                ),
                body: Column(
                  children: [
                    // Strip Indikator Mode Bayar Split (Sangat Jelas saat Alt+S Ditekan)
                    if (_isSplitMode)
                      Container(
                        key: const Key('fast_retail_split_active_banner'),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        color: SolluColors.primary,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.call_split_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              splitSettings.maxPayments != null
                                  ? 'MODE BAYAR SPLIT AKTIF • ${_splitTenders.length}/${splitSettings.maxPayments} metode'
                                  : 'MODE BAYAR SPLIT AKTIF',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                                color: Colors.white,
                              ),
                            ),
                            const Spacer(),
                            const Text(
                              'Ketik nominal sebagian lalu Enter • Alt+S batal',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white70,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Total Tagihan Banner (High Contrast)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          bottom: BorderSide(
                            color: SolluColors.neutral,
                            width: 1.0,
                          ),
                        ),
                      ),
                      child: _isSplitMode
                          ? _buildFastRetailSplitBanner(
                              grandTotal: grandTotal,
                              paidAmount: splitPaid,
                              remainingAmount: splitRemaining,
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'TOTAL TAGIHAN',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                        color: SolluColors.textMuted,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Termasuk Pajak & Diskon',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: SolluColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (canSplitTender) ...[
                                      InkWell(
                                        key: const Key('fast_retail_split_toggle'),
                                        onTap: () => _toggleSplitMode(grandTotal),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: SolluColors.primary
                                                .withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(
                                              color: SolluColors.primary
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.call_split_rounded,
                                                size: 14,
                                                color: SolluColors.primary,
                                              ),
                                              const SizedBox(width: 5),
                                              const Text(
                                                'Bayar Split',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: SolluColors.primary,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 5,
                                                  vertical: 1.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                  border: Border.all(
                                                    color: SolluColors.primary
                                                        .withValues(alpha: 0.25),
                                                  ),
                                                ),
                                                child: const Text(
                                                  'Alt+S',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: SolluColors.primary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                    ],
                                    Text(
                                      CurrencyFormatter.format(grandTotal.toInt()),
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        color: SolluColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),

                    // Dynamic Payment Method Tabs (No Hardcoding, Alt+1..N)
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        children: categories.mapIndexed((idx, cat) {
                          final isSelected = idx == _selectedCategoryIndex;
                          final shortcutNumber = idx + 1;

                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: InkWell(
                                onTap: () => _selectCategory(
                                  idx,
                                  categories,
                                  grandTotal,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? SolluColors.primary
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isSelected
                                          ? SolluColors.primary
                                          : SolluColors.neutral,
                                      width: isSelected ? 1.5 : 1.0,
                                    ),
                                    boxShadow: isSelected
                                        ? [
                                            BoxShadow(
                                              color: SolluColors.primary
                                                  .withValues(alpha: 0.2),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            cat.icon,
                                            size: 16,
                                            color: isSelected
                                                ? Colors.white
                                                : SolluColors.textDark,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              cat.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: isSelected
                                                    ? Colors.white
                                                    : SolluColors.textDark,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '[Alt+$shortcutNumber]',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? Colors.white70
                                              : SolluColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    // Content Area (Zero-numpad, Retail layout)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _buildCategoryContent(
                          category: categories[_selectedCategoryIndex],
                          grandTotal: activeTargetAmount,
                          change: change,
                          isUnderpaid: isUnderpaid,
                        ),
                      ),
                    ),

                    // Action Deck & Shortcut Legend
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(
                            color: SolluColors.neutral,
                            width: 1.0,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              children: [
                                _KeyHint(
                                  'Space',
                                  _isSplitMode ? 'Sisa Pas' : 'Uang Pas',
                                ),
                                const _KeyHint('Ctrl+1..4', 'Nominal'),
                                _KeyHint('Alt+1..${categories.length}', 'Metode'),
                                if (canSplitTender)
                                  const _KeyHint('Alt+S', 'Split'),
                                if (_isSplitMode && _splitTenders.isNotEmpty)
                                  const _KeyHint('Alt+⌫', 'Hapus'),
                                _KeyHint(
                                  'Enter',
                                  _isSplitMode ? 'Tambah/Bayar' : 'Bayar',
                                ),
                                const _KeyHint('Esc', 'Batal'),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(90, 44),
                              side: const BorderSide(
                                color: SolluColors.neutral,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => Navigator.of(context).pop(false),
                            child: const Text('Batal (Esc)'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(160, 44),
                              backgroundColor: (_isProcessing ||
                                      _selectedMethod == null ||
                                      isUnderpaid)
                                  ? SolluColors.neutralDark
                                  : PaymentMethodUxHelper.colorForMethod(
                                      _selectedMethod,
                                    ),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: (_isProcessing ||
                                    _selectedMethod == null ||
                                    isUnderpaid)
                                ? null
                                : () => _handlePaymentSubmit(grandTotal),
                            icon: _isProcessing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    _awaitingNonCashConfirm
                                        ? Icons.verified_user_outlined
                                        : Icons.check,
                                    size: 18,
                                  ),
                            label: Text(
                              _isSplitMode
                                  ? ((splitRemaining <= 0.01 ||
                                          (!isCash && _cashReceived <= 0) ||
                                          _cashReceived >= splitRemaining)
                                      ? 'Lunasi & Bayar (Enter)'
                                      : 'Tambah Pembayaran (Enter)')
                                  : PaymentMethodUxHelper.ctaLabel(
                                      method: _selectedMethod,
                                      amount: grandTotal,
                                      awaitingNonCashConfirm:
                                          _awaitingNonCashConfirm,
                                      suffix: ' (Enter)',
                                    ),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFastRetailSplitBanner({
    required double grandTotal,
    required double paidAmount,
    required double remainingAmount,
  }) {
    final isSettled = remainingAmount <= 0.01;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL TAGIHAN',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: SolluColors.textMuted,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(grandTotal.toInt()),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: SolluColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'SUDAH DIBAYAR',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: SolluColors.textMuted,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(paidAmount.toInt()),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: SolluColors.success,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'SISA TAGIHAN',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: SolluColors.textMuted,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(remainingAmount.toInt()),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: isSettled
                          ? SolluColors.success
                          : SolluColors.warning,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_splitTenders.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _splitTenders.mapIndexed((idx, line) {
              final refTxt =
                  line.reference != null ? ' • ${line.reference}' : '';
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: SolluColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: SolluColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${idx + 1}. ${line.method.name}: ${CurrencyFormatter.format(line.amount.toInt())}$refTxt',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: SolluColors.textDark,
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => _removeSplitTenderById(line.id),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: SolluColors.danger,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildNonCashSplitAmountInput(double remainingAmount) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Nominal Split Non-Tunai',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: SolluColors.textDark,
                ),
              ),
              Text(
                'Kosong / Space = Sisa Pas (${CurrencyFormatter.format(remainingAmount.toInt())})',
                style: const TextStyle(
                  fontSize: 11,
                  color: SolluColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _cashReceivedController,
            focusNode: _cashReceivedFocusNode,
            keyboardType: TextInputType.number,
            inputFormatters: [CurrencyInputFormatter()],
            onChanged: (val) {
              final clean = val.replaceAll(RegExp(r'[^0-9]'), '');
              setState(() {
                _cashReceived = double.tryParse(clean) ?? 0.0;
              });
            },
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: SolluColors.primary,
            ),
            decoration: InputDecoration(
              prefixText: 'Rp ',
              prefixStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: SolluColors.textDark,
              ),
              hintText: CurrencyInputFormatter.format(remainingAmount.toInt()),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: SolluColors.neutral),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: SolluColors.primary,
                  width: 2.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryContent({
    required _PaymentCategory category,
    required double grandTotal,
    required double change,
    required bool isUnderpaid,
  }) {
    if (category.typeKey == 'cash') {
      return _buildCashContent(grandTotal, change, isUnderpaid);
    }

    final nonCashWidget = category.typeKey == 'qris'
        ? _buildQrisContent(category.methods)
        : _buildReferenceContent(category);

    if (!_isSplitMode) {
      return nonCashWidget;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildNonCashSplitAmountInput(grandTotal),
        Expanded(child: nonCashWidget),
      ],
    );
  }

  Widget _buildCashContent(
    double grandTotal,
    double change,
    bool isUnderpaid,
  ) {
    final quickOptions = _getQuickCashOptions(grandTotal);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          const Text(
            'Uang Diterima',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: SolluColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _cashReceivedController,
          focusNode: _cashReceivedFocusNode,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [CurrencyInputFormatter()],
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: SolluColors.primary,
          ),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            prefixStyle: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: SolluColors.textDark,
            ),
            hintText: '0',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: SolluColors.neutral),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: SolluColors.primary,
                width: 2.0,
              ),
            ),
          ),
          onChanged: (val) {
            setState(() {
              _cashReceived = CurrencyInputFormatter.parse(val);
            });
          },
          onSubmitted: (_) {
            if (!_isProcessing && !isUnderpaid) {
              _handlePaymentSubmit(grandTotal);
            }
          },
        ),

        const SizedBox(height: 10),

        // Non-focus-stealing Quick Cash Chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildQuickCashChip(
              isSelected: _cashReceived == grandTotal && grandTotal > 0,
              onTap: () => _selectExactCash(grandTotal),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.flash_on, size: 15, color: SolluColors.primary),
                  const SizedBox(width: 4),
                  const Text(
                    'Uang Pas',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: SolluColors.textDark,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: (_cashReceived == grandTotal && grandTotal > 0)
                          ? SolluColors.primary.withValues(alpha: 0.2)
                          : SolluColors.background,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Space',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: (_cashReceived == grandTotal && grandTotal > 0)
                            ? SolluColors.primary
                            : SolluColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ...quickOptions.asMap().entries.map((entry) {
              final idx = entry.key;
              final opt = entry.value;
              final isSelected = _cashReceived == opt;
              final shortcutNum = idx + 1;

              return _buildQuickCashChip(
                isSelected: isSelected,
                onTap: () => _selectQuickCash(opt, idx),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      CurrencyFormatter.format(opt.toInt()),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? SolluColors.primary : SolluColors.textDark,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? SolluColors.primary.withValues(alpha: 0.2)
                            : SolluColors.background,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Ctrl+$shortcutNum',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? SolluColors.primary : SolluColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),

        const SizedBox(height: 14),

        // Live Status Card: Kurang Bayar / Sisa Split / Kembalian Pelanggan (tidak pernah minus)
        Builder(
          builder: (context) {
            final bool isSplitPartial =
                _isSplitMode && _cashReceived < grandTotal;
            final Color bgColor = isUnderpaid
                ? const Color(0xFFFEF2F2)
                : (isSplitPartial
                    ? const Color(0xFFFFFBEB)
                    : const Color(0xFFECFDF5));
            final Color borderColor = isUnderpaid
                ? SolluColors.danger.withValues(alpha: 0.3)
                : (isSplitPartial
                    ? SolluColors.warning.withValues(alpha: 0.4)
                    : SolluColors.success.withValues(alpha: 0.3));
            final Color textColor = isUnderpaid
                ? SolluColors.danger
                : (isSplitPartial ? SolluColors.warning : SolluColors.success);
            final String statusLabel = isUnderpaid
                ? 'Kurang Pembayaran'
                : (isSplitPartial
                    ? 'Sisa Tagihan Setelah Ini'
                    : 'Kembalian Pelanggan');
            final double displayAmount = (isUnderpaid || isSplitPartial)
                ? (grandTotal - _cashReceived).clamp(0.0, grandTotal)
                : change.clamp(0.0, double.infinity);

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(displayAmount.toInt()),
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
      ],
    ),
  );
  }

  Widget _buildQrisContent(List<PaymentMethod> qrisMethods) {
    final method = _selectedMethod ?? qrisMethods.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),

        // Jika terdapat lebih dari 1 penyedia QRIS: Tampilkan sub-opsi navigasi keyboard
        if (qrisMethods.length > 1) ...[
          const Row(
            children: [
              Text(
                'Pilih Penyedia QRIS:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SolluColors.textMuted,
                ),
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  '[Gunakan tombol ↑ / ↓ untuk memilih]',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: SolluColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: qrisMethods.mapIndexed((idx, m) {
              final isQrisSelected = idx == _selectedQrisIndex;
              return ChoiceChip(
                label: Text(m.name),
                selected: isQrisSelected,
                selectedColor: SolluColors.primary.withValues(alpha: 0.15),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: isQrisSelected ? FontWeight.bold : FontWeight.w500,
                  color: isQrisSelected ? SolluColors.primary : SolluColors.textDark,
                ),
                side: BorderSide(
                  color: isQrisSelected ? SolluColors.primary : SolluColors.neutral,
                ),
                onSelected: (val) {
                  if (val) {
                    setState(() {
                      _selectedQrisIndex = idx;
                      _selectedMethod = m;
                    });
                  }
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
        ],

        // QRIS Display Box
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SolluColors.neutral),
            ),
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (method.qrImageUrl != null && method.qrImageUrl!.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          method.qrImageUrl!,
                          width: 140,
                          height: 140,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.qr_code_2,
                            size: 100,
                            color: SolluColors.primary,
                          ),
                        ),
                      ),
                    ] else ...[
                      const Icon(
                        Icons.qr_code_2,
                        size: 100,
                        color: SolluColors.primary,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      method.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                    if (method.instructions != null && method.instructions!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        method.instructions!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildReferenceContent(_PaymentCategory category) {
    final method = _selectedMethod ?? category.methods.first;
    final policy = method.referencePolicy;
    final isMandatory = policy == 'mandatory';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),

        // Sub-selector jika dalam kategori ada lebih dari 1 bank/EDC
        if (category.methods.length > 1) ...[
          const Text(
            'Pilih Metode:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SolluColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: category.methods.map((m) {
              final isSel = m.id == method.id;
              return ChoiceChip(
                label: Text(m.name),
                selected: isSel,
                selectedColor: SolluColors.primary.withValues(alpha: 0.15),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                  color: isSel ? SolluColors.primary : SolluColors.textDark,
                ),
                side: BorderSide(
                  color: isSel ? SolluColors.primary : SolluColors.neutral,
                ),
                onSelected: (val) {
                  if (val) {
                    setState(() => _selectedMethod = m);
                  }
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
        ],

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: SolluColors.neutral),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(category.icon, color: SolluColors.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    method.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                  if (method.accountNumber != null) ...[
                    const Spacer(),
                    Text(
                      'No. Rek: ${method.accountNumber}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.primary,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Text(
                isMandatory
                    ? 'Nomor Referensi / Approval Code (Wajib)'
                    : 'Nomor Referensi (Opsional)',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SolluColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _referenceController,
                focusNode: _referenceFocusNode,
                autofocus: isMandatory,
                decoration: InputDecoration(
                  hintText: 'Contoh: 009283120',
                  filled: true,
                  fillColor: SolluColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: SolluColors.neutral),
                  ),
                ),
                onSubmitted: (_) {
                  final grandTotal = ref.read(cartProvider).fold(
                    0.0,
                    (sum, item) => sum + item.calculatedSubtotal,
                  );
                  _handlePaymentSubmit(grandTotal);
                },
              ),
            ],
          ),
        ),
        const Spacer(),
      ],
    );
  }

  Widget _buildQuickCashChip({
    required Widget child,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      descendantsAreFocusable: false,
      child: Material(
        color: isSelected ? SolluColors.primary.withValues(alpha: 0.1) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          focusNode: FocusNode(canRequestFocus: false, skipTraversal: true),
          canRequestFocus: false,
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected ? SolluColors.primary : SolluColors.neutral,
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _KeyHint extends StatelessWidget {
  final String keyLabel;
  final String actionLabel;

  const _KeyHint(this.keyLabel, this.actionLabel);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: SolluColors.neutral),
          ),
          child: Text(
            keyLabel,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: SolluColors.textDark,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            actionLabel,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: SolluColors.textMuted),
          ),
        ),
      ],
    );
  }
}
