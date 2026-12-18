import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/hold_cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/promo_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/shortcut_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/hardware_scanner_listener.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/held_bills_drawer.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/pos_stock_supervisor_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/pos_extra_dialogs.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/supervisor_challenge_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/transaction_history_dialog.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/cash_movement_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/services/pos_keyboard_manager.dart';
import 'fast_retail_cancel_cart_dialog.dart';
import 'fast_retail_checkout_dialog.dart';
import 'fast_retail_cockpit.dart';
import 'fast_retail_header.dart';
import 'fast_retail_keyboard_guide_dialog.dart';
import 'fast_retail_table_pane.dart';

/// Ekosistem Tampilan Kasir Cepat (Fast Retail View)
/// Dirancang untuk minimarket, toko kelontong & retail bervolume tinggi berbasis keyboard dan barcode hardware.
class FastRetailView extends ConsumerStatefulWidget {
  const FastRetailView({super.key});

  @override
  ConsumerState<FastRetailView> createState() => _FastRetailViewState();
}

class _FastRetailViewState extends ConsumerState<FastRetailView> {
  final FocusNode _keyboardFocusNode = FocusNode();
  final FocusNode _omniSearchFocusNode = FocusNode();
  final FocusNode _tableFocusNode = FocusNode();
  final TextEditingController _omniSearchController = TextEditingController();
  final ValueNotifier<int> _dismissDropdownNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> _revealDropdownNotifier = ValueNotifier<int>(0);

  DateTime? _lastBarcodeTimestamp;
  PosKeyboardManager? _keyboardManager;

  @override
  void initState() {
    super.initState();
    _keyboardManager = ref.read(posKeyboardManagerProvider.notifier);
    _keyboardManager?.registerOmniFocusCallback(_ensureOmniFocused);
    _omniSearchFocusNode.addListener(_onOmniFocusChanged);
    _tableFocusNode.addListener(_onTableFocusChanged);
    HardwareKeyboard.instance.addHandler(_handleGlobalHardwareKey);
    _ensureOmniFocused();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleGlobalHardwareKey);
    _omniSearchFocusNode.removeListener(_onOmniFocusChanged);
    _tableFocusNode.removeListener(_onTableFocusChanged);
    _keyboardManager?.registerOmniFocusCallback(null);
    _dismissDropdownNotifier.dispose();
    _revealDropdownNotifier.dispose();
    _keyboardFocusNode.dispose();
    _omniSearchFocusNode.dispose();
    _tableFocusNode.dispose();
    _omniSearchController.dispose();
    super.dispose();
  }

  bool _handleGlobalHardwareKey(KeyEvent event) {
    if (!mounted || event is! KeyDownEvent) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    if (ref.read(posKeyboardManagerProvider).isModalActive) return false;

    final logicalKey = event.logicalKey;

    // End: Trigger checkout dari fokus/state mana saja (selama tidak ada popup/modal aktif)
    if (logicalKey == LogicalKeyboardKey.end) {
      _dismissDropdownNotifier.value++;
      _handleCheckout(initialMethodType: 'cash');
      return true;
    }

    // Insert: Kembalikan fokus ke omni-bar jika ditekan di luar fokus omni-bar
    if (logicalKey == LogicalKeyboardKey.insert) {
      if (!_omniSearchFocusNode.hasFocus && _omniSearchFocusNode.canRequestFocus) {
        _omniSearchFocusNode.requestFocus();
        ref
            .read(posKeyboardManagerProvider.notifier)
            .setBaseScope(PosKeyboardScope.omniSearch);
        return true;
      }
      return false;
    }

    return false;
  }

  void _onOmniFocusChanged() {
    if (_omniSearchFocusNode.hasFocus) {
      ref.read(posKeyboardManagerProvider.notifier).setBaseScope(PosKeyboardScope.omniSearch);
    }
  }

  void _onTableFocusChanged() {
    if (_tableFocusNode.hasFocus) {
      ref.read(posKeyboardManagerProvider.notifier).setBaseScope(PosKeyboardScope.cartTable);
    }
  }

  void _ensureOmniFocused() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _omniSearchFocusNode.canRequestFocus) {
        _omniSearchFocusNode.requestFocus();
        ref.read(posKeyboardManagerProvider.notifier).setBaseScope(PosKeyboardScope.omniSearch);
      }
    });
  }

  Future<bool> _ensureAuthorized(
    String requiredPermission,
    String actionTitle,
  ) async {
    final activeEmployee = ref.read(activeEmployeeProvider);
    final hasPerm = activeEmployee != null &&
        (activeEmployee.hasPermission(requiredPermission) ||
            activeEmployee.isSupervisor());
    if (hasPerm) return true;

    final enableSupervisorPin = ref.read(enableSupervisorPinProvider);
    if (!enableSupervisorPin) {
      return true;
    }

    final result = await SupervisorChallengeDialog.authorize(
      context,
      actionTitle: actionTitle,
      requiredPermission: requiredPermission,
    );
    return result.authorized;
  }

  void _handleReprintLastReceipt() {
    final repo = ref.read(transactionRepositoryProvider);
    repo.getLastTransactionId().then((txId) {
      if (!mounted) return;
      if (txId != null) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Mencetak ulang struk transaksi terakhir...'),
            duration: Duration(seconds: 1),
          ),
        );
        printTransactionReceiptAction(ref: ref, transactionId: txId).then((res) {
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  res.success ? 'Struk berhasil dicetak' : 'Gagal: ${res.message}',
                ),
                backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
              ),
            );
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum ada transaksi untuk dicetak.')),
        );
      }
    });
  }

  void _addMatchedItemToCart(PosItem item, int multiplier) {
    // Kasir Cepat selalu menambahkan item diskrit langsung ke keranjang tanpa VariantDialog
    final cartItem = CartItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      productId: item.product?.id ??
          (item.isProductMode
              ? item.id
              : (item.inventory?.productId ?? item.id)),
      productItemId: item.productItemId ?? item.id,
      inventoryItemId: item.inventory?.id ??
          (item.isProductMode ? '' : item.id),
      name: item.name,
      variantCombination: item.variantCombination,
      trackInventory: item.trackInventory,
      price: item.price,
      qty: multiplier > 0 ? multiplier : 1,
      barcode: item.barcode,
      sku: item.sku,
    );

    ref.read(cartProvider.notifier).addItem(cartItem);
  }

  Future<void> _handleBarcodeOrSearchSubmit(String input, int multiplier) async {
    final query = input.trim();
    if (query.isEmpty) {
      _ensureOmniFocused();
      return;
    }

    final now = clock.now();
    _lastBarcodeTimestamp = now;
    if (mounted) setState(() {});

    final canUseCrm = ref.read(featureGatingProvider).canUseCrm();
    if (canUseCrm) {
      final isPhoneNumber = RegExp(r'^08\d{8,11}$').hasMatch(query);
      if (isPhoneNumber || query.toUpperCase().startsWith('MBR')) {
        final txRepo = ref.read(transactionRepositoryProvider);
        final customer = await txRepo.findCustomerByPhoneOrCode(query);
        if (!mounted) return;
        if (customer != null) {
          ref.read(selectedCustomerProvider.notifier).selectCustomer(customer);
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Pelanggan "${customer.name}" berhasil dihubungkan'),
              backgroundColor: SolluColors.success,
              duration: const Duration(seconds: 2),
            ),
          );
          _omniSearchController.clear();
          _ensureOmniFocused();
          return;
        } else if (isPhoneNumber) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Pelanggan dengan nomor "$query" tidak terdaftar.'),
              backgroundColor: SolluColors.warning,
              duration: const Duration(milliseconds: 1500),
            ),
          );
          _omniSearchController.clear();
          _ensureOmniFocused();
          return;
        }
      }
    }

    final repository = ref.read(posRepositoryProvider);
    final exactItem = await repository.findExactItemByBarcodeOrSku(query);
    if (!mounted) return;

    PosItem? directItem = exactItem;
    if (directItem == null) {
      final page = await repository.searchItemsPaginated(
        query,
        limit: 2,
        offset: 0,
      );
      if (!mounted) return;

      if (page.totalCount > 1 || page.items.length > 1) {
        _ensureOmniFocused();
        _revealDropdownNotifier.value++;
        return;
      }

      if (page.items.length == 1) {
        directItem = page.items.first;
      }
    }

    if (directItem == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Produk atau Barcode "$query" tidak ditemukan dalam katalog'),
          backgroundColor: SolluColors.danger,
          duration: const Duration(milliseconds: 1500),
        ),
      );
      _omniSearchController.clear();
      _ensureOmniFocused();
      return;
    }

    if (!directItem.isActive) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${directItem.name} sedang dinonaktifkan dari kasir.'),
          backgroundColor: SolluColors.danger,
          duration: const Duration(milliseconds: 1500),
        ),
      );
      _omniSearchController.clear();
      _ensureOmniFocused();
      return;
    }

    _addMatchedItemToCart(directItem, multiplier);

    // Sukses scan: mengandalkan feedback visual di tabel keranjang & cockpit pole display tanpa SnackBar
    _omniSearchController.clear();
    _ensureOmniFocused();
  }

  void _handleItemPickedFromDropdown(PosItem item, [int multiplier = 1]) {
    _addMatchedItemToCart(item, multiplier);
    _omniSearchController.clear();
    _ensureOmniFocused();
  }

  void _handleBarcodeScanned(String barcode) {
    if (ref.read(posKeyboardManagerProvider).isModalActive) return;

    final now = clock.now();
    _lastBarcodeTimestamp = now;
    // Extract multiplier from omni-bar if typed prior to scan (e.g. '3*')
    final currentText = _omniSearchController.text.trim();
    int multiplier = 1;
    final match = RegExp(r'^(\d+)\*').firstMatch(currentText);
    if (match != null) {
      multiplier = int.tryParse(match.group(1) ?? '1') ?? 1;
    }

    _handleBarcodeOrSearchSubmit(barcode, multiplier);
    _omniSearchController.clear();
  }

  void _handleEmptyEnterCheckout() {
    final now = clock.now();
    if (_lastBarcodeTimestamp != null &&
        now.difference(_lastBarcodeTimestamp!) < const Duration(milliseconds: 150)) {
      // Cooldown mikro dari scan barcode untuk mencegah false checkout dari suffix Enter scanner
      return;
    }
    _handleCheckout(initialMethodType: 'cash');
  }

  Future<void> _handleCheckout({String? initialMethodType}) async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) {
      EmptyCartDialog.show(context);
      return;
    }

    final stockPassed = await PosStockSupervisorDialog.checkAndAuthorizeIfNeeded(
      context,
      ref: ref,
      cart: cart,
    );
    if (!stockPassed) {
      return;
    }

    if (mounted) {
      await FastRetailCheckoutDialog.show(
        context,
        initialMethodType: initialMethodType,
      );
      _ensureOmniFocused();
    }
  }

  Future<void> _handleHoldOrder() async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keranjang masih kosong, tidak ada pesanan untuk ditahan.'),
          backgroundColor: SolluColors.warning,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final labelController = TextEditingController(
      text: 'Pesanan #${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}',
    );

    final label = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SolluColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: SolluColors.neutral, width: 1.0),
        ),
        title: const Text('Tahan Pesanan (Hold)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Beri label atau catatan untuk pesanan ini:',
              style: TextStyle(fontSize: 13, color: SolluColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: labelController,
              autofocus: true,
              onSubmitted: (val) => Navigator.of(ctx).pop(val.trim()),
              decoration: const InputDecoration(
                hintText: 'Contoh: Meja 5 / Budi',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            onPressed: () => Navigator.of(ctx).pop(labelController.text.trim()),
            child: const Text('Tahan Pesanan'),
          ),
        ],
      ),
    );

    if (label != null && label.isNotEmpty && mounted) {
      final heldOrder = await ref.read(heldBillsServiceProvider).holdCurrentCart(
            items: cart,
            holdLabel: label,
          );
      if (heldOrder != null && mounted) {
        ref.read(appliedDiscountProvider.notifier).clearDiscount();
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Pesanan '$label' berhasil disimpan ke daftar Hold."),
            backgroundColor: SolluColors.success,
            duration: const Duration(seconds: 2),
          ),
        );
        _ensureOmniFocused();
      }
    }
  }

  Future<void> _handleClearCartConfirmation() async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) return;

    // 1. Tampilkan dialog konfirmasi kasir ramah keyboard terlebih dahulu
    final confirm = await FastRetailCancelCartDialog.show(context);
    if (confirm != true || !mounted) return;

    // 2. Jika kasir memilih Ya, baru minta otorisasi supervisor jika diproteksi
    final authorized = await _ensureAuthorized(
      'transaction.void',
      'Void Seluruh Transaksi',
    );
    if (!authorized || !mounted) return;

    // 3. Otorisasi disetujui -> kosongkan keranjang dan diskon
    ref.read(cartProvider.notifier).clearCart();
    ref.read(appliedDiscountProvider.notifier).clearDiscount();
    _ensureOmniFocused();
  }

  Future<void> _handleBackToDashboard() async {
    final cart = ref.read(cartProvider);
    if (cart.isNotEmpty) {
      final shouldLeave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: SolluColors.warning),
              SizedBox(width: 10),
              Text(
                'Tinggalkan Layar Kasir?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          content: Text(
            'Terdapat ${cart.length} jenis item di keranjang belanja. Pesanan akan tetap tersimpan sementara.',
            style: const TextStyle(fontSize: 14, color: SolluColors.textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal', style: TextStyle(color: SolluColors.textMuted)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: SolluColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Ya, ke Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

      if (shouldLeave != true) return;
    }

    if (mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/dashboard');
      }
    }
  }

  Future<void> _handleDeleteActiveRow() async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) return;

    final selectedIndex = ref.read(selectedCartIndexProvider).clamp(0, cart.length - 1);
    final item = cart[selectedIndex];

    final authorized = await _ensureAuthorized(
      'transaction.void',
      'Void Item "${item.name}"',
    );
    if (authorized && mounted) {
      ref.read(cartProvider.notifier).removeItem(item.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Item "${item.name}" berhasil dihapus/void'),
          backgroundColor: SolluColors.warning,
          duration: const Duration(seconds: 1),
        ),
      );
      _ensureOmniFocused();
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardManager = ref.watch(posKeyboardManagerProvider);
    final isModalActive = keyboardManager.isModalActive;

    // Listen for shortcutProvider triggers
    ref.listen<String?>(shortcutProvider, (prev, next) {
      if (ref.read(posKeyboardManagerProvider).isModalActive) return;
      if (next == '?') {
        FastRetailKeyboardGuideDialog.show(context);
      } else if (next == 'Space') {
        openCashDrawerAction(ref: ref);
      }
    });

    return HardwareScannerListener(
      enabled: !isModalActive,
      onBarcodeScanned: _handleBarcodeScanned,
      child: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          if (ref.read(posKeyboardManagerProvider).isModalActive) {
            return KeyEventResult.ignored;
          }

          final logicalKey = event.logicalKey;
          final isCtrl = HardwareKeyboard.instance.isControlPressed ||
              HardwareKeyboard.instance.isMetaPressed;
          final isAlt = HardwareKeyboard.instance.isAltPressed;

          // Ctrl + P: Cetak ulang struk terakhir
          if (isCtrl && logicalKey == LogicalKeyboardKey.keyP) {
            _handleReprintLastReceipt();
            return KeyEventResult.handled;
          }

          // Ctrl + S: Tahan / Simpan Pesanan (Hold Bill)
          if (isCtrl && logicalKey == LogicalKeyboardKey.keyS) {
            _handleHoldOrder();
            return KeyEventResult.handled;
          }

          // Ctrl + R: Panggil Pesanan Ditahan (Recall Bill)
          if (isCtrl && logicalKey == LogicalKeyboardKey.keyR) {
            HeldBillsDrawer.showAsDialog(context);
            return KeyEventResult.handled;
          }

          // Ctrl + H: Riwayat Transaksi Shift Berjalan
          if (isCtrl && logicalKey == LogicalKeyboardKey.keyH) {
            TransactionHistoryDialog.show(context);
            return KeyEventResult.handled;
          }

          // Ctrl + M: Kas Masuk / Kas Keluar (Mutasi Kas)
          if (isCtrl && logicalKey == LogicalKeyboardKey.keyM) {
            CashMovementDialog.show(context);
            return KeyEventResult.handled;
          }

          // Alt + C: Buka Dialog Pelanggan / Member CRM
          if (isAlt && logicalKey == LogicalKeyboardKey.keyC) {
            if (ref.read(featureGatingProvider).canUseCrm()) {
              CustomerDialog.show(context);
            }
            return KeyEventResult.handled;
          }

          // '?' Key (when omni search is not typing)
          if ((event.character == '?' ||
                  (logicalKey == LogicalKeyboardKey.slash &&
                      HardwareKeyboard.instance.isShiftPressed)) &&
              !_omniSearchFocusNode.hasFocus) {
            FastRetailKeyboardGuideDialog.show(context);
            return KeyEventResult.handled;
          }

          // Space: Cash drawer kick (if enabled and not focused in omni)
          if (logicalKey == LogicalKeyboardKey.space && !_omniSearchFocusNode.hasFocus) {
            if (ref.read(featureGatingProvider).canUseCashDrawer()) {
              openCashDrawerAction(ref: ref);
              return KeyEventResult.handled;
            }
          }

          return KeyEventResult.ignored;
        },
        child: Scaffold(
          backgroundColor: SolluColors.background,
          appBar: FastRetailHeader(
            searchController: _omniSearchController,
            searchFocusNode: _omniSearchFocusNode,
            onFocusTable: () => _tableFocusNode.requestFocus(),
            onBarcodeOrSearchSubmit: _handleBarcodeOrSearchSubmit,
            onItemPickedFromDropdown: _handleItemPickedFromDropdown,
            onItemPickedWithMultiplier: (item, mult) =>
                _handleItemPickedFromDropdown(item, mult),
            onEmptyEnterCheckout: _handleEmptyEnterCheckout,
            onClearCartRequested: _handleClearCartConfirmation,
            onBackToDashboard: _handleBackToDashboard,
            onReprintLastReceipt: _handleReprintLastReceipt,
            onOpenCashDrawer: () => openCashDrawerAction(ref: ref),
            onOpenGuide: () => FastRetailKeyboardGuideDialog.show(context),
            lastBarcodeProcessedAt: _lastBarcodeTimestamp,
            dismissDropdownListenable: _dismissDropdownNotifier,
            revealDropdownListenable: _revealDropdownNotifier,
          ),
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Table Pane (Flex 7)
              Expanded(
                flex: 7,
                child: FastRetailTablePane(
                  focusNode: _tableFocusNode,
                  omniFocusNode: _omniSearchFocusNode,
                  onFocusOmni: _ensureOmniFocused,
                  onCharacterHandoff: (char) {
                    _omniSearchController.text += char;
                    _omniSearchController.selection = TextSelection.collapsed(
                      offset: _omniSearchController.text.length,
                    );
                  },
                  onOpenDiscount: () => DiscountDialog.show(context),
                  onHoldBill: _handleHoldOrder,
                  onRecallBills: () => HeldBillsDrawer.showAsDialog(context),
                  ensureAuthorized: _ensureAuthorized,
                ),
              ),

              // Right Industry Cockpit (Flex 3)
              Expanded(
                flex: 3,
                child: FastRetailCockpit(
                  onPay: () => _handleCheckout(initialMethodType: 'cash'),
                  onHold: _handleHoldOrder,
                  onRecall: () => HeldBillsDrawer.showAsDialog(context),
                  onDiscount: () => DiscountDialog.show(context),
                  onHistory: () => TransactionHistoryDialog.show(context),
                  onCashMovement: () => CashMovementDialog.show(context),
                  onReprint: _handleReprintLastReceipt,
                  onDeleteRow: _handleDeleteActiveRow,
                  onCancelCart: _handleClearCartConfirmation,
                  onOpenGuide: () => FastRetailKeyboardGuideDialog.show(context),
                  onChangeCustomer: () => CustomerDialog.show(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
