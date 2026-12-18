import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_checkout_dialog.dart';

import 'package:flutter/services.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/pos_extra_dialogs.dart';

import 'package:sollu_pos_client/features/pos/presentation/providers/promo_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/hold_cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_mode_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/visual_touch/visual_touch_checkout_drawer.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/pos_stock_supervisor_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/split_bill_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class CartPanel extends ConsumerStatefulWidget {
  final FocusNode? focusNode;

  const CartPanel({super.key, this.focusNode});

  @override
  ConsumerState<CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends ConsumerState<CartPanel> {
  int _selectedCartIndex = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToIndex(int index) {
    if (!_scrollController.hasClients) return;

    // Each cart item is roughly 80px height including separator
    const double estimatedItemHeight = 75.0;
    final targetTop =
        (index * estimatedItemHeight) - 30; // Buffer for top padding
    final targetBottom =
        targetTop + estimatedItemHeight + 60; // Buffer for bottom

    final currentOffset = _scrollController.offset;
    final viewportHeight = _scrollController.position.viewportDimension;

    if (targetTop < currentOffset) {
      _scrollController.animateTo(
        (targetTop < 0 ? 0 : targetTop),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
      );
    } else if (targetBottom > currentOffset + viewportHeight) {
      _scrollController.animateTo(
        targetBottom - viewportHeight,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
      );
    }
  }

  void _openEditItemDialog(CartItem item) {
    EditCartItemDialog.show(
      context: context,
      item: item,
      onSaved: (qty, discountType, discountValue, notes) {
        ref
            .read(cartProvider.notifier)
            .updateItemDetails(
              item.id,
              qty: qty,
              discountType: discountType,
              discountValue: discountValue,
              notes: notes,
            );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final appliedDiscount = ref.watch(appliedDiscountProvider);
    final taxRate = ref.watch(activeTaxRateProvider);
    final serviceChargeRate = ref.watch(activeServiceChargeRateProvider);
    final taxIncluded = ref.watch(taxIncludedInPriceProvider);

    final double subtotal = cart.fold(
      0,
      (sum, item) => sum + item.calculatedSubtotal,
    );
    final double discountAmount = appliedDiscount != null
        ? appliedDiscount.calculateDiscount(subtotal)
        : 0.0;
    final double taxableAmount = (subtotal - discountAmount).clamp(
      0.0,
      double.infinity,
    );
    final double tax = calculateTaxAmount(
      taxableAmount: taxableAmount,
      taxRate: taxRate,
      taxIncludedInPrice: taxIncluded,
    );
    final double serviceCharge = taxableAmount * (serviceChargeRate / 100.0);
    final double total = calculateGrandTotal(
      taxableAmount: taxableAmount,
      taxAmount: tax,
      serviceChargeAmount: serviceCharge,
      taxIncludedInPrice: taxIncluded,
    );

    final isCartFocused = widget.focusNode?.hasFocus ?? false;
    if (_selectedCartIndex >= cart.length && cart.isNotEmpty) {
      _selectedCartIndex = cart.length - 1;
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          left: BorderSide(color: SolluColors.neutral, width: 1.5),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool isCompact = constraints.maxHeight < 720;
          final bool isVeryCompact = constraints.maxHeight < 620;
          final double hPad = isCompact ? 16 : 24;

          return Column(
            children: [
              // Header
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: hPad,
                  vertical: isVeryCompact ? 10 : (isCompact ? 14 : 20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Icon(
                      Icons.shopping_cart_outlined,
                      color: SolluColors.textDark,
                    ),
                    Text(
                      'Keranjang (${cart.fold(0, (sum, item) => sum + item.qty)})',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: isCompact ? 16 : 18,
                        color: SolluColors.textDark,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),

              // Sub-header
              Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Daftar Item',
                          style: TextStyle(
                            color: SolluColors.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (cart.isNotEmpty)
                          InkWell(
                            onTap: () =>
                                ref.read(cartProvider.notifier).clearCart(),
                            child: const Text(
                              'Kosongkan',
                              style: TextStyle(
                                color: SolluColors.danger,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: isCompact ? 8 : 12),
                    const Divider(height: 1, color: SolluColors.neutral),
                  ],
                ),
              ),

          // Cart Items with Keyboard Listener
          Expanded(
            child: cart.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          size: 48,
                          color: SolluColors.textMuted.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Keranjang masih kosong',
                          style: TextStyle(
                            color: SolluColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Pilih item dari katalog produk di sebelah kiri',
                          style: TextStyle(
                            color: SolluColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                : Focus(
                    focusNode: widget.focusNode,
                    onKeyEvent: (node, event) {
                      if (event is KeyDownEvent || event is KeyRepeatEvent) {
                        final key = event.logicalKey;
                        if (key == LogicalKeyboardKey.arrowDown) {
                          setState(() {
                            _selectedCartIndex = (_selectedCartIndex + 1).clamp(
                              0,
                              cart.length - 1,
                            );
                            ref.read(selectedCartIndexProvider.notifier).state =
                                _selectedCartIndex;
                          });
                          _scrollToIndex(_selectedCartIndex);
                          return KeyEventResult.handled;
                        } else if (key == LogicalKeyboardKey.arrowUp) {
                          setState(() {
                            _selectedCartIndex = (_selectedCartIndex - 1).clamp(
                              0,
                              cart.length - 1,
                            );
                            ref.read(selectedCartIndexProvider.notifier).state =
                                _selectedCartIndex;
                          });
                          _scrollToIndex(_selectedCartIndex);
                          return KeyEventResult.handled;
                        } else if (key == LogicalKeyboardKey.enter ||
                            key == LogicalKeyboardKey.numpadEnter) {
                          if (_selectedCartIndex >= 0 &&
                              _selectedCartIndex < cart.length) {
                            _openEditItemDialog(cart[_selectedCartIndex]);
                            return KeyEventResult.handled;
                          }
                        } else if (key == LogicalKeyboardKey.equal ||
                            key == LogicalKeyboardKey.add) {
                          if (_selectedCartIndex >= 0 &&
                              _selectedCartIndex < cart.length) {
                            ref
                                .read(cartProvider.notifier)
                                .updateQty(cart[_selectedCartIndex].id, 1);
                            return KeyEventResult.handled;
                          }
                        } else if (key == LogicalKeyboardKey.minus) {
                          if (_selectedCartIndex >= 0 &&
                              _selectedCartIndex < cart.length) {
                            final item = cart[_selectedCartIndex];
                            if (item.qty > 1) {
                              ref
                                  .read(cartProvider.notifier)
                                  .updateQty(item.id, -1);
                            } else {
                              ref
                                  .read(cartProvider.notifier)
                                  .removeItem(item.id);
                            }
                            return KeyEventResult.handled;
                          }
                        }
                      }
                      return KeyEventResult.ignored;
                    },
                    child: ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      itemCount: cart.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = cart[index];
                        final isSelected =
                            isCartFocused && (_selectedCartIndex == index);

                        return Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? SolluColors.primary.withValues(alpha: 0.08)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected
                                  ? SolluColors.primary
                                  : const Color(0xFFE2E8F0),
                              width: isSelected ? 2.0 : 1.0,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _selectedCartIndex = index;
                                ref.read(selectedCartIndexProvider.notifier).state =
                                    index;
                              });
                              _openEditItemDialog(item);
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: SolluColors.textDark,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      if (item.calculatedDiscountAmount >
                                          0) ...[
                                        Row(
                                          children: [
                                            Text(
                                              CurrencyFormatter.format(
                                                item.price.toInt(),
                                              ),
                                              style: TextStyle(
                                                color: SolluColors.textMuted
                                                    .withValues(alpha: 0.6),
                                                fontSize: 12,
                                                decoration:
                                                    TextDecoration.lineThrough,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: SolluColors.danger
                                                    .withValues(alpha: 0.1),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                item.discountType ==
                                                        'percentage'
                                                    ? 'Disc ${item.discountValue?.toInt()}%'
                                                    : 'Disc ${CurrencyFormatter.format(item.calculatedDiscountAmount.toInt())}',
                                                style: const TextStyle(
                                                  color: SolluColors.danger,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                      ] else ...[
                                        Text(
                                          CurrencyFormatter.format(
                                            item.price.toInt(),
                                          ),
                                          style: const TextStyle(
                                            color: SolluColors.textMuted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Text(
                                        'Subtotal: ${CurrencyFormatter.format(item.calculatedSubtotal.toInt())}',
                                        style: const TextStyle(
                                          color: SolluColors.primary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (item.notes != null &&
                                          item.notes!.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.edit_note,
                                              size: 14,
                                              color: SolluColors.textMuted
                                                  .withValues(alpha: 0.6),
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                item.notes!,
                                                style: TextStyle(
                                                  color: SolluColors.textMuted
                                                      .withValues(alpha: 0.6),
                                                  fontSize: 11,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Square Qty Controls
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildQtyButton(Icons.remove, () {
                                      if (item.qty > 1) {
                                        ref
                                            .read(cartProvider.notifier)
                                            .updateQty(item.id, -1);
                                      } else {
                                        ref
                                            .read(cartProvider.notifier)
                                            .removeItem(item.id);
                                      }
                                    }),
                                    InkWell(
                                      onTap: () => _openEditItemDialog(item),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: SolluColors.background,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          border: Border.all(
                                            color: SolluColors.neutral,
                                          ),
                                        ),
                                        child: Text(
                                          '${item.qty}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: SolluColors.textDark,
                                          ),
                                        ),
                                      ),
                                    ),
                                    _buildQtyButton(Icons.add, () {
                                      ref
                                          .read(cartProvider.notifier)
                                          .updateQty(item.id, 1);
                                    }),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),

          // Order Summary & Checkout
          Container(
            padding: EdgeInsets.all(isVeryCompact ? 12 : (isCompact ? 16 : 24)),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  offset: const Offset(0, -5),
                  blurRadius: 15,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isVeryCompact) SizedBox(height: isCompact ? 4 : 16),
                _SummaryRow(
                  label: 'Subtotal',
                  value: CurrencyFormatter.format(subtotal.toInt()),
                ),
                SizedBox(height: isCompact ? 5 : 8),
                if (appliedDiscount != null && discountAmount > 0) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Diskon (${appliedDiscount.name})',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.success,
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => ref
                                .read(appliedDiscountProvider.notifier)
                                .clearDiscount(),
                            child: const Icon(
                              Icons.cancel,
                              size: 14,
                              color: SolluColors.danger,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '- ${CurrencyFormatter.format(discountAmount.toInt())}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.success,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isCompact ? 5 : 8),
                ],
                if (serviceCharge > 0) ...[
                  _SummaryRow(
                    label:
                        'Service (${serviceChargeRate % 1 == 0 ? serviceChargeRate.toInt() : serviceChargeRate}%)',
                    value: CurrencyFormatter.format(serviceCharge.toInt()),
                  ),
                  SizedBox(height: isCompact ? 5 : 8),
                ],
                if (tax > 0) ...[
                  _SummaryRow(
                    label: taxIncluded
                        ? 'Pajak Inklusif (${taxRate % 1 == 0 ? taxRate.toInt() : taxRate}%)'
                        : 'Pajak (${taxRate % 1 == 0 ? taxRate.toInt() : taxRate}%)',
                    value: CurrencyFormatter.format(tax.toInt()),
                  ),
                  SizedBox(height: isCompact ? 5 : 8),
                ],
                const Divider(color: SolluColors.neutral),
                SizedBox(height: isVeryCompact ? 6 : (isCompact ? 10 : 20)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: isCompact ? 16 : 18,
                        color: SolluColors.textDark,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(total.toInt()),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: isCompact ? 18 : 20,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isVeryCompact ? 10 : (isCompact ? 14 : 24)),
                // Action Buttons Row
                Row(
                  children: [
                    _buildActionButton(
                      Icons.pause_circle_outline,
                      'Hold',
                      size: isCompact ? 56 : 64,
                      onTap: () async {
                        if (cart.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Keranjang masih kosong'),
                            ),
                          );
                          return;
                        }

                        final labelController = TextEditingController(
                          text:
                              'Pesanan #${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}',
                        );

                        final label = await showDialog<String>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: SolluColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(
                                color: SolluColors.neutral,
                                width: 1.0,
                              ),
                            ),
                            title: const Text('Tahan Pesanan (Hold)'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Beri label atau catatan untuk pesanan ini:',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: labelController,
                                  autofocus: true,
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
                                onPressed: () => Navigator.of(ctx).pop(
                                  labelController.text.trim(),
                                ),
                                child: const Text('Tahan Pesanan'),
                              ),
                            ],
                          ),
                        );

                        if (label != null && label.isNotEmpty && context.mounted) {
                          await ref
                              .read(heldBillsServiceProvider)
                              .holdCurrentCart(items: cart, holdLabel: label);
                          if (!context.mounted) return;
                          ref
                              .read(appliedDiscountProvider.notifier)
                              .clearDiscount();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Pesanan '$label' berhasil disimpan ke daftar Hold.",
                              ),
                              backgroundColor: SolluColors.success,
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.percent_outlined,
                      appliedDiscount != null ? 'Promo Aktif' : 'Diskon',
                      isActive: appliedDiscount != null,
                      size: isCompact ? 56 : 64,
                      onTap: () => DiscountDialog.show(context),
                    ),
                    if (ref.watch(canUseSplitBillProvider)) ...[
                      const SizedBox(width: 8),
                      _buildActionButton(
                        Icons.receipt_long_outlined,
                        'Split Bill',
                        isDisabled: cart.isEmpty,
                        size: isCompact ? 56 : 64,
                        onTap: () async {
                          if (cart.isEmpty) {
                            EmptyCartDialog.show(context);
                            return;
                          }
                          final totalQty = cart.fold<int>(
                            0,
                            (sum, item) => sum + item.qty,
                          );
                          if (totalQty < 2) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Split Bill membutuhkan minimal 2 item/kuantitas. Gunakan Split Bayar di layar Checkout untuk membagi metode pembayaran.',
                                ),
                                backgroundColor: SolluColors.warning,
                              ),
                            );
                            return;
                          }

                          final selection = await SplitBillDialog.show(context);
                          if (selection == null || !context.mounted) return;

                          final stockPassed =
                              await PosStockSupervisorDialog.checkAndAuthorizeIfNeeded(
                            context,
                            ref: ref,
                            cart: selection.selectedItems,
                          );
                          if (!stockPassed || !context.mounted) return;

                          await VisualTouchCheckoutDrawer.show(
                            context,
                            splitBill: selection.hasRemainingItems
                                ? selection
                                : null,
                          );
                        },
                      ),
                    ],
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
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

                          if (context.mounted) {
                            final posMode = ref.read(posModeProvider);
                            if (posMode == PosMode.visualTouch) {
                              VisualTouchCheckoutDrawer.show(context);
                            } else {
                              FastRetailCheckoutDialog.show(context);
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.symmetric(
                            vertical: isCompact ? 16 : 20,
                          ),
                          backgroundColor: SolluColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'BAYAR',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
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

  Widget _buildQtyButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE2E8F0).withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(icon, size: 16, color: SolluColors.textMuted),
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    String label, {
    VoidCallback? onTap,
    bool isActive = false,
    bool isDisabled = false,
    double size = 64,
  }) {
    return InkWell(
      onTap: isDisabled ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isDisabled
              ? SolluColors.neutral.withValues(alpha: 0.3)
              : isActive
              ? SolluColors.primary.withValues(alpha: 0.12)
              : const Color(0xFFE2E8F0).withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: isActive
              ? Border.all(color: SolluColors.primary, width: 1.5)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 24,
              color: isDisabled
                  ? SolluColors.textMuted.withValues(alpha: 0.4)
                  : isActive
                  ? SolluColors.primary
                  : SolluColors.textDark.withValues(alpha: 0.8),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                color: isDisabled
                    ? SolluColors.textMuted.withValues(alpha: 0.4)
                    : isActive
                    ? SolluColors.primary
                    : SolluColors.textDark.withValues(alpha: 0.8),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: SolluColors.textDark,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: SolluColors.textDark,
          ),
        ),
      ],
    );
  }
}
