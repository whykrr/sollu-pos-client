import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/sollu_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../settings/presentation/providers/outlet_settings_provider.dart';
import '../../domain/split_payment_models.dart';
import '../providers/cart_provider.dart';
import '../providers/promo_provider.dart';

/// Dialog Split Bill by Item (Visual Touch) — memilih item & kuantitas
/// untuk dibayar menjadi struk tersendiri, sementara sisa item tetap di keranjang.
class SplitBillDialog extends ConsumerStatefulWidget {
  const SplitBillDialog({super.key});

  static Future<SplitBillSelection?> show(BuildContext context) {
    return showDialog<SplitBillSelection>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const SplitBillDialog(),
    );
  }

  @override
  ConsumerState<SplitBillDialog> createState() => _SplitBillDialogState();
}

class _SplitBillDialogState extends ConsumerState<SplitBillDialog> {
  final Map<String, int> _selectedQty = {};

  void _increment(CartItem item) {
    final current = _selectedQty[item.id] ?? 0;
    if (current < item.qty) {
      setState(() {
        _selectedQty[item.id] = current + 1;
      });
    }
  }

  void _decrement(CartItem item) {
    final current = _selectedQty[item.id] ?? 0;
    if (current > 0) {
      setState(() {
        if (current == 1) {
          _selectedQty.remove(item.id);
        } else {
          _selectedQty[item.id] = current - 1;
        }
      });
    }
  }

  void _selectHalf(List<CartItem> cart) {
    setState(() {
      _selectedQty.clear();
      int totalSelected = 0;
      for (final item in cart) {
        final half = (item.qty / 2).floor();
        if (half > 0) {
          _selectedQty[item.id] = half;
          totalSelected += half;
        }
      }
      // Jika semua item qty = 1, pilih separuh jumlah baris item pertama
      if (totalSelected == 0 && cart.length > 1) {
        final count = (cart.length / 2).ceil();
        for (int i = 0; i < count; i++) {
          _selectedQty[cart[i].id] = 1;
        }
      }
    });
  }

  void _clearAll() {
    setState(() {
      _selectedQty.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final appliedDiscount = ref.watch(appliedDiscountProvider);
    final taxRate = ref.watch(activeTaxRateProvider);
    final serviceChargeRate = ref.watch(activeServiceChargeRateProvider);
    final taxIncluded = ref.watch(taxIncludedInPriceProvider);

    final selection = SplitBillCalculator.buildSelection(
      fullCart: cart,
      selectedQtyByCartItemId: _selectedQty,
      cartDiscount: appliedDiscount,
    );

    final double subSubtotal = selection.selectedItems.fold(
      0.0,
      (sum, item) => sum + item.calculatedSubtotal,
    );
    final double subDiscountAmt = selection.subDiscount != null
        ? selection.subDiscount!.calculateDiscount(subSubtotal)
        : 0.0;
    final double subTaxable =
        (subSubtotal - subDiscountAmt).clamp(0.0, double.infinity);
    final double subTax = calculateTaxAmount(
      taxableAmount: subTaxable,
      taxRate: taxRate,
      taxIncludedInPrice: taxIncluded,
    );
    final double subService = serviceChargeRate > 0
        ? (subTaxable * (serviceChargeRate / 100.0))
        : 0.0;
    final double subGrandTotal = calculateGrandTotal(
      taxableAmount: subTaxable,
      taxAmount: subTax,
      serviceChargeAmount: subService,
      taxIncludedInPrice: taxIncluded,
    );

    final bool hasSelection = selection.totalSelectedQty > 0;
    final bool isAllSelected =
        hasSelection && selection.totalSelectedQty >= selection.totalCartQty;

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: SolluColors.neutral, width: 1.0),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: SolluColors.neutral, width: 1.0),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: SolluColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      color: SolluColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Split Bill (Pisah Struk per Item)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: SolluColors.textDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pilih item & kuantitas yang akan dibayar sekarang. Sisa item tetap di keranjang.',
                          style: TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: SolluColors.textMuted),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Quick Actions Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              color: SolluColors.background,
              child: Row(
                children: [
                  Text(
                    'Terpilih: ${selection.totalSelectedQty} dari ${selection.totalCartQty} qty',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.textDark,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _selectHalf(cart),
                    style: TextButton.styleFrom(
                      foregroundColor: SolluColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    child: const Text(
                      'Pilih Separuh',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    onPressed: hasSelection ? _clearAll : null,
                    style: TextButton.styleFrom(
                      foregroundColor: SolluColors.textMuted,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    child: const Text(
                      'Reset',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),

            // Daftar Item Keranjang
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: cart.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = cart[index];
                  final picked = _selectedQty[item.id] ?? 0;
                  final isPicked = picked > 0;
                  final unitPrice = item.qty > 0
                      ? item.calculatedSubtotal / item.qty
                      : item.price;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isPicked
                          ? SolluColors.primary.withValues(alpha: 0.05)
                          : SolluColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isPicked
                            ? SolluColors.primary
                            : SolluColors.neutral,
                        width: isPicked ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              if (picked == 0) {
                                _increment(item);
                              } else if (picked < item.qty) {
                                _increment(item);
                              } else {
                                setState(() => _selectedQty.remove(item.id));
                              }
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${CurrencyFormatter.format(unitPrice.toInt())} × ${item.qty} di keranjang',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                                if (picked > 0) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Subtotal struk ini: ${CurrencyFormatter.format((unitPrice * picked).toInt())}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: SolluColors.primary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Stepper ramah sentuhan (>= 44x44)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _StepperButton(
                              icon: Icons.remove,
                              enabled: picked > 0,
                              onTap: () => _decrement(item),
                            ),
                            Container(
                              width: 44,
                              alignment: Alignment.center,
                              child: Text(
                                '$picked',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: picked > 0
                                      ? SolluColors.primary
                                      : SolluColors.textMuted,
                                ),
                              ),
                            ),
                            _StepperButton(
                              icon: Icons.add,
                              enabled: picked < item.qty,
                              onTap: () => _increment(item),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Footer Ringkasan & CTA
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: SolluColors.background,
                border: Border(
                  top: BorderSide(color: SolluColors.neutral, width: 1.0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (appliedDiscount != null && subDiscountAmt > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Diskon Proporsional (${appliedDiscount.name})',
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.success,
                          ),
                        ),
                        Text(
                          '-${CurrencyFormatter.format(subDiscountAmt.toInt())}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SolluColors.success,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Struk Ini',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: SolluColors.textDark,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(subGrandTotal.toInt()),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: SolluColors.primary,
                        ),
                      ),
                    ],
                  ),
                  if (isAllSelected) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Seluruh item dipilih — transaksi akan diproses sebagai pembayaran penuh.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: SolluColors.warning,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            side: const BorderSide(color: SolluColors.neutral),
                            foregroundColor: SolluColors.textDark,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: !hasSelection
                              ? null
                              : () => Navigator.of(context).pop(selection),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: SolluColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            hasSelection
                                ? 'Bayar Struk Ini (${selection.totalSelectedQty} Qty)'
                                : 'Pilih Item Terlebih Dahulu',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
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
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StepperButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: enabled ? SolluColors.surface : SolluColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled ? SolluColors.primary : SolluColors.neutral,
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled ? SolluColors.primary : SolluColors.textMuted,
        ),
      ),
    );
  }
}
