import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/enums/pos_shift_mode.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/cash_movement_dialog.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/hold_cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/promo_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/transaction_history_dialog.dart';
import 'fast_retail_keyboard_guide_dialog.dart';

/// Fast Retail Cockpit Standar Industri (Panel Kanan Kasir Cepat)
/// Memuat konfirmasi visual instan, ringkasan finansial, total raksasa 36sp, dan action deck.
class FastRetailCockpit extends ConsumerWidget {
  final VoidCallback? onPay;
  final VoidCallback? onHold;
  final VoidCallback? onRecall;
  final VoidCallback? onDiscount;
  final VoidCallback? onHistory;
  final VoidCallback? onCashMovement;
  final VoidCallback? onReprint;
  final VoidCallback? onDeleteRow;
  final VoidCallback? onCancelCart;
  final VoidCallback? onOpenGuide;
  final VoidCallback? onChangeCustomer;

  const FastRetailCockpit({
    super.key,
    this.onPay,
    this.onHold,
    this.onRecall,
    this.onDiscount,
    this.onHistory,
    this.onCashMovement,
    this.onReprint,
    this.onDeleteRow,
    this.onCancelCart,
    this.onOpenGuide,
    this.onChangeCustomer,
  });

  void _handleFallbackReprint(BuildContext context, WidgetRef ref) {
    final repo = ref.read(transactionRepositoryProvider);
    repo.getLastTransactionId().then((txId) {
      if (!context.mounted) return;
      if (txId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum ada transaksi untuk dicetak.')),
        );
        return;
      }
      printTransactionReceiptAction(ref: ref, transactionId: txId);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final lastScannedItem = ref.watch(lastScannedCartItemProvider) ?? cart.lastOrNull;
    final appliedDiscount = ref.watch(appliedDiscountProvider);
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final activeShift = ref.watch(activeShiftProvider).asData?.value;
    final shiftMode = ref.watch(shiftModeProvider);
    final featureGating = ref.watch(featureGatingProvider);
    final canUseShift = featureGating.canUseShiftCashier();
    final taxRate = ref.watch(activeTaxRateProvider);
    final serviceChargeRate = ref.watch(activeServiceChargeRateProvider);
    final taxIncluded = ref.watch(taxIncludedInPriceProvider);
    final heldBillsAsync = ref.watch(heldTransactionsStreamProvider);
    final heldCount = heldBillsAsync.asData?.value.length ?? 0;
    final shiftTxCount = ref.watch(currentShiftTransactionsProvider).value?.length ?? 0;

    // Financial calculations
    final double subtotal = cart.fold(0.0, (sum, it) => sum + it.calculatedSubtotal);
    final double discountAmount = appliedDiscount != null
        ? appliedDiscount.calculateDiscount(subtotal)
        : 0.0;
    final double taxableAmount = (subtotal - discountAmount).clamp(0.0, double.infinity);
    final double tax = calculateTaxAmount(
      taxableAmount: taxableAmount,
      taxRate: taxRate,
      taxIncludedInPrice: taxIncluded,
    );
    final double serviceCharge = taxableAmount * (serviceChargeRate / 100.0);
    final double grandTotal = calculateGrandTotal(
      taxableAmount: taxableAmount,
      taxAmount: tax,
      serviceChargeAmount: serviceCharge,
      taxIncludedInPrice: taxIncluded,
    );

    final int totalPcs = cart.fold(0, (sum, it) => sum + it.qty);

    final String cashierName = activeEmployee?['name']?.toString() ?? 'Kasir';
    final bool isDesktop = defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    final bool isMac = defaultTargetPlatform == TargetPlatform.macOS;
    final String modKey = isMac ? '⌘' : '^';
    final String modTooltip = isMac ? '⌘' : 'Ctrl+';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          left: BorderSide(color: SolluColors.neutral, width: 1.5),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double maxHeight = constraints.maxHeight;
          final bool isCompact = maxHeight < 760;
          final bool isVeryCompact = maxHeight < 640;
          final double hPad = isCompact ? 16 : 20;
          final double vGap = isVeryCompact ? 8 : (isCompact ? 10 : 16);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Shift & Session Header (Single Source of Truth untuk status & aksi Shift)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: hPad,
                  vertical: isVeryCompact ? 8 : (isCompact ? 10 : 12),
                ),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  border: Border(
                    bottom: BorderSide(color: SolluColors.neutral, width: 1.0),
                  ),
                ),
                child: canUseShift
                    ? _buildShiftHeader(
                        context,
                        activeShift: activeShift,
                        shiftMode: shiftMode,
                      )
                    : Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: SolluColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.person_outline_rounded,
                              size: 16,
                              color: SolluColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Kasir Aktif',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                                Text(
                                  cashierName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),

              // 2. Flexible Middle Detail Section (scrolls only on extremely short screens)
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: isVeryCompact ? 10 : (isCompact ? 12 : 16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildLastScannedHeroCard(
                        lastScannedItem,
                        compact: isCompact,
                        veryCompact: isVeryCompact,
                      ),
                      SizedBox(height: vGap),
                      if (featureGating.canUseCrm()) ...[
                        _buildCustomerCrmCard(
                          context,
                          true,
                          compact: isCompact,
                        ),
                        SizedBox(height: vGap),
                      ],
                      // Financial Breakdown
                      Container(
                        padding: EdgeInsets.all(isCompact ? 10 : 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: SolluColors.neutral,
                            width: 1.0,
                          ),
                        ),
                        child: Column(
                          children: [
                            _buildSummaryLine(
                              'Total Item (Kuantitas)',
                              '${cart.length} Item ($totalPcs Pcs)',
                              isMuted: true,
                              compact: isCompact,
                            ),
                            SizedBox(height: isCompact ? 5 : 8),
                            _buildSummaryLine(
                              'Subtotal',
                              CurrencyFormatter.format(subtotal.toInt()),
                              compact: isCompact,
                            ),
                            if (discountAmount > 0) ...[
                              SizedBox(height: isCompact ? 5 : 8),
                              _buildSummaryLine(
                                appliedDiscount?.name ?? 'Diskon Nota',
                                '- ${CurrencyFormatter.format(discountAmount.toInt())}',
                                valueColor: SolluColors.danger,
                                compact: isCompact,
                              ),
                            ],
                            if (tax > 0) ...[
                              SizedBox(height: isCompact ? 5 : 8),
                              _buildSummaryLine(
                                taxIncluded
                                    ? 'PPN (${taxRate.toInt()}%) Termasuk'
                                    : 'PPN (${taxRate.toInt()}%)',
                                CurrencyFormatter.format(tax.toInt()),
                                isMuted: taxIncluded,
                                compact: isCompact,
                              ),
                            ],
                            if (serviceCharge > 0) ...[
                              SizedBox(height: isCompact ? 5 : 8),
                              _buildSummaryLine(
                                'Service Charge (${serviceChargeRate.toInt()}%)',
                                CurrencyFormatter.format(serviceCharge.toInt()),
                                compact: isCompact,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 3. Pinned GRAND TOTAL (selalu terlihat, tidak pernah tertutup scroll)
              Container(
                key: const Key('fast_retail_grand_total_card'),
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  isVeryCompact ? 8 : (isCompact ? 10 : 12),
                  hPad,
                  isVeryCompact ? 8 : (isCompact ? 10 : 12),
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: SolluColors.neutral, width: 1.0),
                  ),
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 12 : 16,
                    vertical: isVeryCompact ? 8 : (isCompact ? 10 : 14),
                  ),
                  decoration: BoxDecoration(
                    color: SolluColors.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: SolluColors.primary.withValues(alpha: 0.25),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'TOTAL TAGIHAN',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: SolluColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          CurrencyFormatter.format(grandTotal.toInt()),
                          style: TextStyle(
                            fontSize: isVeryCompact
                                ? 28
                                : (isCompact ? 32 : 38),
                            fontWeight: FontWeight.w900,
                            color: SolluColors.primary,
                            letterSpacing: -0.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 4. Operational Action Deck (Pinned Bottom — 3x3 Vertical Tile Grid)
              Container(
                padding: EdgeInsets.fromLTRB(
                  isVeryCompact ? 12 : (isCompact ? 14 : 16),
                  isVeryCompact ? 8 : 10,
                  isVeryCompact ? 12 : (isCompact ? 14 : 16),
                  isVeryCompact ? 8 : (isCompact ? 12 : 14),
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: SolluColors.neutral, width: 1.0),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildDeckRow(
                      gap: isVeryCompact ? 6 : 8,
                      tiles: [
                        _buildDeckTile(
                          key: const Key('deck_tile_hold'),
                          label: 'Tahan',
                          tooltip: 'Tahan Pesanan (${modTooltip}S)',
                          icon: Icons.pause_circle_outline_rounded,
                          shortcut: isDesktop ? '${modKey}S' : null,
                          isDisabled: cart.isEmpty,
                          onTap: onHold,
                          height: isVeryCompact ? 46 : 52,
                        ),
                        _buildDeckTile(
                          key: const Key('deck_tile_recall'),
                          label: 'Recall',
                          tooltip: 'Panggil Pesanan Ditahan (${modTooltip}R)',
                          icon: Icons.restore_rounded,
                          shortcut: isDesktop ? '${modKey}R' : null,
                          badgeCount: heldCount,
                          badgeColor: SolluColors.warning,
                          accentColor: heldCount > 0 ? SolluColors.warning : null,
                          onTap: onRecall,
                          height: isVeryCompact ? 46 : 52,
                        ),
                        _buildDeckTile(
                          key: const Key('deck_tile_discount'),
                          label: appliedDiscount != null ? 'Promo' : 'Diskon',
                          tooltip: 'Diskon & Promo Nota',
                          icon: Icons.discount_outlined,
                          isActive: appliedDiscount != null,
                          onTap: onDiscount,
                          height: isVeryCompact ? 46 : 52,
                        ),
                      ],
                    ),
                    SizedBox(height: isVeryCompact ? 5 : 6),
                    _buildDeckRow(
                      gap: isVeryCompact ? 6 : 8,
                      tiles: [
                        _buildDeckTile(
                          key: const Key('deck_tile_history'),
                          label: 'Riwayat',
                          tooltip: 'Riwayat Transaksi Shift (${modTooltip}H)',
                          icon: Icons.receipt_long_outlined,
                          shortcut: isDesktop ? '${modKey}H' : null,
                          badgeCount: shiftTxCount,
                          badgeColor: SolluColors.primary,
                          isActive: shiftTxCount > 0,
                          onTap: onHistory ?? () => TransactionHistoryDialog.show(context),
                          height: isVeryCompact ? 46 : 52,
                        ),
                        if (canUseShift)
                          _buildDeckTile(
                            key: const Key('deck_tile_cash'),
                            label: 'Kas',
                            tooltip: 'Kas Masuk / Keluar (${modTooltip}M)',
                            icon: Icons.account_balance_wallet_outlined,
                            shortcut: isDesktop ? '${modKey}M' : null,
                            onTap: onCashMovement ?? () => CashMovementDialog.show(context),
                            height: isVeryCompact ? 46 : 52,
                          ),
                        _buildDeckTile(
                          key: const Key('deck_tile_reprint'),
                          label: 'Cetak',
                          tooltip: 'Cetak Ulang Struk Terakhir (${modTooltip}P)',
                          icon: Icons.print_outlined,
                          shortcut: isDesktop ? '${modKey}P' : null,
                          onTap: onReprint ?? () => _handleFallbackReprint(context, ref),
                          height: isVeryCompact ? 46 : 52,
                        ),
                      ],
                    ),
                    SizedBox(height: isVeryCompact ? 5 : 6),
                    _buildDeckRow(
                      gap: isVeryCompact ? 6 : 8,
                      tiles: [
                        _buildDeckTile(
                          key: const Key('deck_tile_delete'),
                          label: 'Hapus',
                          tooltip: 'Hapus Baris Item Terpilih (Delete)',
                          icon: Icons.delete_outline_rounded,
                          shortcut: isDesktop ? 'Del' : null,
                          textColor: SolluColors.danger,
                          isDisabled: cart.isEmpty,
                          onTap: onDeleteRow,
                          height: isVeryCompact ? 46 : 52,
                        ),
                        _buildDeckTile(
                          key: const Key('deck_tile_cancel'),
                          label: 'Batal',
                          tooltip: 'Batalkan Keranjang (Esc)',
                          icon: Icons.cancel_outlined,
                          shortcut: isDesktop ? 'Esc' : null,
                          isDisabled: cart.isEmpty,
                          onTap: onCancelCart,
                          height: isVeryCompact ? 46 : 52,
                        ),
                        _buildDeckTile(
                          key: const Key('deck_tile_guide'),
                          label: 'Panduan',
                          tooltip: 'Panduan Shortcut Keyboard (?)',
                          icon: Icons.keyboard_alt_outlined,
                          shortcut: isDesktop ? '?' : null,
                          onTap: onOpenGuide ??
                              () => FastRetailKeyboardGuideDialog.show(context),
                          height: isVeryCompact ? 46 : 52,
                        ),
                      ],
                    ),
                    SizedBox(height: isVeryCompact ? 8 : 10),
                    // GIANT PRIMARY CTA: [Enter] BAYAR (Rp ...)
                    SizedBox(
                      key: const Key('fast_retail_pay_button'),
                      width: double.infinity,
                      height: isVeryCompact ? 46 : 54,
                      child: ElevatedButton(
                        onPressed: cart.isEmpty ? null : onPay,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SolluColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: SolluColors.neutral,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Enter',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Flexible(
                              child: Text(
                                'BAYAR (${CurrencyFormatter.format(grandTotal.toInt())})',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isVeryCompact ? 14 : 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLastScannedHeroCard(
    dynamic item, {
    bool compact = false,
    bool veryCompact = false,
  }) {
    if (item == null) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: veryCompact ? 10 : (compact ? 12 : 18),
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: SolluColors.neutral, width: 1.0),
        ),
        child: Column(
          children: [
            Icon(
              Icons.barcode_reader,
              size: veryCompact ? 22 : 28,
              color: SolluColors.textMuted,
            ),
            SizedBox(height: veryCompact ? 4 : 8),
            const Text(
              'Item Terakhir Terpindai',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: SolluColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Pindai barcode hardware atau ketik nama/SKU di atas',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
            ),
          ],
        ),
      );
    }

    final double lineTotal = (item.price * item.qty).toDouble();

    return Container(
      padding: EdgeInsets.all(veryCompact ? 10 : (compact ? 12 : 14)),
      decoration: BoxDecoration(
        color: SolluColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SolluColors.success, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: SolluColors.success,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check, size: 12, color: Colors.white),
                    SizedBox(width: 4),
                    Text(
                      'BERHASIL TERPINDAI',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (item.barcode != null || item.sku != null)
                Expanded(
                  child: Text(
                    item.barcode ?? item.sku,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: SolluColors.textMuted,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: veryCompact ? 4 : 8),
          Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 14 : 16,
              fontWeight: FontWeight.bold,
              color: SolluColors.textDark,
            ),
          ),
          if (item.variantCombination != null && item.variantCombination.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              item.variantCombination,
              style: const TextStyle(fontSize: 12, color: SolluColors.textMuted),
            ),
          ],
          SizedBox(height: veryCompact ? 4 : 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${CurrencyFormatter.format(item.price.toInt())} × ${item.qty}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: SolluColors.textMuted),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                CurrencyFormatter.format(lineTotal.toInt()),
                style: TextStyle(
                  fontSize: compact ? 15 : 16,
                  fontWeight: FontWeight.bold,
                  color: SolluColors.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCrmCard(
    BuildContext context,
    bool isCrmActive, {
    bool compact = false,
  }) {
    if (!isCrmActive) return const SizedBox.shrink();

    return InkWell(
      onTap: onChangeCustomer,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 14,
          vertical: compact ? 8 : 10,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: SolluColors.neutral, width: 1.0),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: SolluColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.person_outline, size: 18, color: SolluColors.primary),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pelanggan',
                    style: TextStyle(fontSize: 11, color: SolluColors.textMuted),
                  ),
                  Text(
                    'Pelanggan Umum (Walk-in)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            if (isCrmActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: SolluColors.neutral),
                ),
                child: const Text(
                  'Ubah',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: SolluColors.primary),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryLine(
    String label,
    String value, {
    bool isMuted = false,
    Color? valueColor,
    bool compact = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 12 : 13,
              color: isMuted ? SolluColors.textMuted : SolluColors.textDark,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: compact ? 12 : 13,
            fontWeight: FontWeight.w600,
            color: valueColor ?? (isMuted ? SolluColors.textMuted : SolluColors.textDark),
          ),
        ),
      ],
    );
  }

  Widget _buildShiftHeader(
    BuildContext context, {
    required dynamic activeShift,
    required PosShiftMode shiftMode,
  }) {
    final bool isShiftOpen = activeShift != null;
    final Color statusColor = isShiftOpen ? SolluColors.primary : SolluColors.warning;

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            isShiftOpen ? Icons.storefront_rounded : Icons.warning_amber_rounded,
            size: 16,
            color: statusColor,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isShiftOpen ? 'Shift #${activeShift.shiftNumber}' : 'Shift Belum Dibuka',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: SolluColors.textDark,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                shiftMode.label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: SolluColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          descendantsAreFocusable: false,
          child: Material(
            color: isShiftOpen
                ? Colors.white
                : SolluColors.warning.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              key: const Key('fast_retail_shift_action_button'),
              onTap: () {
                if (isShiftOpen) {
                  CloseShiftDialog.show(context);
                } else {
                  OpenShiftDialog.show(context);
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isShiftOpen
                        ? SolluColors.borderHover
                        : SolluColors.warning,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isShiftOpen
                          ? Icons.lock_clock_outlined
                          : Icons.play_arrow_rounded,
                      size: 14,
                      color: isShiftOpen
                          ? SolluColors.textDark
                          : SolluColors.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isShiftOpen ? 'Tutup Shift' : 'Buka Shift',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDeckRow({
    required double gap,
    required List<Widget> tiles,
  }) {
    final children = <Widget>[];
    for (int i = 0; i < tiles.length; i++) {
      if (i > 0) children.add(SizedBox(width: gap));
      children.add(Expanded(child: tiles[i]));
    }
    return Row(children: children);
  }

  Widget _buildDeckTile({
    Key? key,
    required String label,
    required String tooltip,
    required IconData icon,
    String? shortcut,
    VoidCallback? onTap,
    int badgeCount = 0,
    Color? badgeColor,
    Color? accentColor,
    bool isActive = false,
    bool isDisabled = false,
    Color? textColor,
    double height = 52,
  }) {
    final Color effectiveAccent = accentColor ?? SolluColors.primary;
    final Color fg = isDisabled
        ? SolluColors.textMuted.withValues(alpha: 0.45)
        : (textColor ??
            (isActive || accentColor != null
                ? effectiveAccent
                : SolluColors.textDark));
    final Color bg = isDisabled
        ? SolluColors.background.withValues(alpha: 0.65)
        : (isActive || accentColor != null
            ? effectiveAccent.withValues(alpha: 0.08)
            : const Color(0xFFF8FAFC));
    final Color borderColor = isDisabled
        ? SolluColors.border.withValues(alpha: 0.7)
        : (isActive || accentColor != null
            ? effectiveAccent.withValues(alpha: 0.45)
            : SolluColors.neutral);

    final String badgeText = badgeCount > 99 ? '99+' : '$badgeCount';

    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 350),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        descendantsAreFocusable: false,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            key: key,
            onTap: isDisabled ? null : onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: borderColor,
                  width: (isActive || accentColor != null) && !isDisabled
                      ? 1.25
                      : 1.0,
                ),
              ),
              child: Stack(
                children: [
                  if (shortcut != null && shortcut.isNotEmpty)
                    Positioned(
                      top: 3,
                      left: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3.5,
                          vertical: 0.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(
                            alpha: isDisabled ? 0.5 : 0.9,
                          ),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: SolluColors.border.withValues(
                              alpha: isDisabled ? 0.5 : 0.9,
                            ),
                          ),
                        ),
                        child: Text(
                          shortcut,
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                            color: isDisabled
                                ? SolluColors.textMuted.withValues(alpha: 0.4)
                                : SolluColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  if (badgeCount > 0)
                    Positioned(
                      top: 3,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4.5,
                          vertical: 0.5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor ?? SolluColors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: height <= 46 ? 16 : 18, color: fg),
                          SizedBox(height: height <= 46 ? 1 : 2),
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: height <= 46 ? 10 : 10.5,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              color: fg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
