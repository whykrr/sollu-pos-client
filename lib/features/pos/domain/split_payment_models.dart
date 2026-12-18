import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../cart/domain/cart_item.dart';
import '../presentation/providers/promo_provider.dart';

/// Satu baris metode pembayaran (tender) pada transaksi Split Tender.
class SplitTenderLine {
  final String id;
  final PaymentMethod method;
  final double amount; // Nominal gross yang diterima
  final double changeAmount; // Kembalian (hanya > 0 untuk Tunai)
  final String? reference;

  const SplitTenderLine({
    required this.id,
    required this.method,
    required this.amount,
    this.changeAmount = 0.0,
    this.reference,
  });

  bool get isCash => SplitTenderCalculator.isCashMethod(method);

  /// Nilai bersih yang melunasi tagihan (amount - changeAmount).
  double get netAmount => (amount - changeAmount).clamp(0.0, amount);
}

/// Hasil validasi penambahan satu tender pada Split Tender.
class SplitTenderValidationResult {
  final SplitTenderLine? line;
  final String? errorMessage;
  final bool requiresReferenceFocus;

  const SplitTenderValidationResult._({
    this.line,
    this.errorMessage,
    this.requiresReferenceFocus = false,
  });

  factory SplitTenderValidationResult.ok(SplitTenderLine line) =>
      SplitTenderValidationResult._(line: line);

  factory SplitTenderValidationResult.error(
    String message, {
    bool requiresReferenceFocus = false,
  }) => SplitTenderValidationResult._(
    errorMessage: message,
    requiresReferenceFocus: requiresReferenceFocus,
  );

  bool get isValid => line != null && errorMessage == null;
}

/// Kalkulator & validator murni (SSOT) aturan finansial Split Tender standar ERP/POS.
class SplitTenderCalculator {
  static const Uuid _uuid = Uuid();
  static const double _epsilon = 0.01;

  static bool isCashMethod(PaymentMethod method) {
    final type = method.type.toLowerCase();
    final name = method.name.toLowerCase();
    return type == 'cash' || name.contains('tunai');
  }

  static double totalPaidNet(List<SplitTenderLine> lines) {
    return lines.fold(0.0, (sum, l) => sum + l.netAmount);
  }

  static double totalReceivedGross(List<SplitTenderLine> lines) {
    return lines.fold(0.0, (sum, l) => sum + l.amount);
  }

  static double totalChange(List<SplitTenderLine> lines) {
    return lines.fold(0.0, (sum, l) => sum + l.changeAmount);
  }

  static double remainingBalance(
    double grandTotal,
    List<SplitTenderLine> lines,
  ) {
    final rem = grandTotal - totalPaidNet(lines);
    return rem <= _epsilon ? 0.0 : rem;
  }

  static bool isFullyPaid(double grandTotal, List<SplitTenderLine> lines) {
    return remainingBalance(grandTotal, lines) <= _epsilon;
  }

  static bool hasCashTender(List<SplitTenderLine> lines) {
    return lines.any((l) => l.isCash);
  }

  static bool shouldOpenCashDrawer(List<SplitTenderLine> lines) {
    return lines.any((l) => l.method.openCashDrawer);
  }

  /// Validasi & bentuk satu baris `SplitTenderLine` baru berdasarkan aturan bisnis:
  /// - Non-tunai tidak boleh melebihi sisa tagihan.
  /// - Hanya Tunai yang boleh menghasilkan kembalian (`changeAmount`).
  /// - Tunai maksimal 1 baris; metode non-tunai boleh dipakai >1x (mis. 2 kartu EDC).
  /// - Hormati batas `maxPayments` dari konfigurasi outlet.
  /// - Hormati `referencePolicy == 'mandatory'`.
  static SplitTenderValidationResult validateAddTender({
    required PaymentMethod method,
    required double amount,
    required String? reference,
    required double grandTotal,
    required List<SplitTenderLine> existingLines,
    required int? maxPayments,
  }) {
    final remaining = remainingBalance(grandTotal, existingLines);
    if (remaining <= _epsilon) {
      return SplitTenderValidationResult.error(
        'Tagihan sudah lunas. Silakan selesaikan pembayaran.',
      );
    }

    if (maxPayments != null && existingLines.length >= maxPayments) {
      return SplitTenderValidationResult.error(
        'Maksimal $maxPayments metode pembayaran per transaksi sesuai pengaturan outlet.',
      );
    }

    if (amount <= 0) {
      return SplitTenderValidationResult.error(
        'Masukkan nominal pembayaran yang valid (lebih dari Rp 0).',
      );
    }

    final isCash = isCashMethod(method);
    if (isCash && hasCashTender(existingLines)) {
      return SplitTenderValidationResult.error(
        'Pembayaran Tunai sudah ditambahkan. Hapus baris Tunai sebelumnya untuk mengubah nominal.',
      );
    }

    if (!isCash && amount > remaining + _epsilon) {
      return SplitTenderValidationResult.error(
        'Nominal ${method.name} tidak boleh melebihi sisa tagihan.',
      );
    }

    final trimmedRef = reference?.trim();
    if (method.referencePolicy == 'mandatory' &&
        (trimmedRef == null || trimmedRef.isEmpty)) {
      return SplitTenderValidationResult.error(
        'Nomor referensi / approval code wajib diisi untuk ${method.name}.',
        requiresReferenceFocus: true,
      );
    }

    final double change = isCash && amount > remaining ? amount - remaining : 0.0;

    return SplitTenderValidationResult.ok(
      SplitTenderLine(
        id: _uuid.v4(),
        method: method,
        amount: amount,
        changeAmount: change,
        reference: (trimmedRef != null && trimmedRef.isNotEmpty)
            ? trimmedRef
            : null,
      ),
    );
  }

  /// Konversi daftar `SplitTenderLine` menjadi parameter `multiPayments` untuk `TransactionRepository`.
  static List<
    ({
      String? paymentMethodId,
      double amount,
      double changeAmount,
      String? paymentReference,
    })
  >
  toRepositoryMultiPayments(List<SplitTenderLine> lines) {
    return lines
        .map(
          (l) => (
            paymentMethodId: l.method.id,
            amount: l.amount,
            changeAmount: l.changeAmount,
            paymentReference: l.reference,
          ),
        )
        .toList();
  }
}

/// Hasil pemisahan keranjang untuk **Split Bill by Item** (mode Visual Touch).
class SplitBillSelection {
  final List<CartItem> selectedItems;
  final Map<String, int> paidQtyByCartItemId;
  final int totalSelectedQty;
  final int totalCartQty;
  final AppliedDiscount? subDiscount;
  final AppliedDiscount? remainingDiscount;

  const SplitBillSelection({
    required this.selectedItems,
    required this.paidQtyByCartItemId,
    required this.totalSelectedQty,
    required this.totalCartQty,
    this.subDiscount,
    this.remainingDiscount,
  });

  int get remainingQty => (totalCartQty - totalSelectedQty).clamp(0, totalCartQty);
  bool get hasRemainingItems => remainingQty > 0;
}

/// Kalkulator murni untuk **Split Bill by Item** termasuk pembagian diskon nota proporsional.
class SplitBillCalculator {
  static SplitBillSelection buildSelection({
    required List<CartItem> fullCart,
    required Map<String, int> selectedQtyByCartItemId,
    required AppliedDiscount? cartDiscount,
  }) {
    final selectedItems = <CartItem>[];
    final normalizedPaidQty = <String, int>{};
    int totalSelectedQty = 0;
    int totalCartQty = 0;
    double fullSubtotal = 0.0;
    double selectedSubtotal = 0.0;

    for (final item in fullCart) {
      totalCartQty += item.qty;
      fullSubtotal += item.calculatedSubtotal;

      final requested = (selectedQtyByCartItemId[item.id] ?? 0).clamp(0, item.qty);
      if (requested > 0) {
        normalizedPaidQty[item.id] = requested;
        totalSelectedQty += requested;
        final subItem = item.copyWith(qty: requested);
        selectedItems.add(subItem);
        selectedSubtotal += subItem.calculatedSubtotal;
      }
    }

    AppliedDiscount? subDiscount;
    AppliedDiscount? remainingDiscount;

    if (cartDiscount != null && fullSubtotal > 0 && selectedSubtotal > 0) {
      if (cartDiscount.type == 'percentage') {
        // Diskon persen tetap persentase sama pada sub-struk & sisa keranjang.
        // Jika ada maxDiscount, bagi proporsional agar total cap tidak terlampaui.
        double? subMax;
        double? remMax;
        if (cartDiscount.maxDiscount != null && cartDiscount.maxDiscount! > 0) {
          final ratio = (selectedSubtotal / fullSubtotal).clamp(0.0, 1.0);
          subMax = (cartDiscount.maxDiscount! * ratio).roundToDouble();
          remMax = (cartDiscount.maxDiscount! - subMax).clamp(0.0, double.infinity);
        }
        subDiscount = AppliedDiscount(
          promoId: cartDiscount.promoId,
          name: cartDiscount.name,
          type: cartDiscount.type,
          value: cartDiscount.value,
          maxDiscount: subMax,
          isManual: cartDiscount.isManual,
        );
        remainingDiscount = totalSelectedQty < totalCartQty
            ? AppliedDiscount(
                promoId: cartDiscount.promoId,
                name: cartDiscount.name,
                type: cartDiscount.type,
                value: cartDiscount.value,
                maxDiscount: remMax,
                isManual: cartDiscount.isManual,
              )
            : null;
      } else {
        // Diskon nominal tetap dibagi proporsional rasio subtotal tanpa selisih pembulatan.
        final ratio = (selectedSubtotal / fullSubtotal).clamp(0.0, 1.0);
        final subValue = (cartDiscount.value * ratio).roundToDouble();
        final remValue = (cartDiscount.value - subValue).clamp(0.0, double.infinity);

        if (subValue > 0) {
          subDiscount = AppliedDiscount(
            promoId: cartDiscount.promoId,
            name: cartDiscount.name,
            type: 'fixed',
            value: subValue,
            isManual: cartDiscount.isManual,
          );
        }
        if (totalSelectedQty < totalCartQty && remValue > 0) {
          remainingDiscount = AppliedDiscount(
            promoId: cartDiscount.promoId,
            name: cartDiscount.name,
            type: 'fixed',
            value: remValue,
            isManual: cartDiscount.isManual,
          );
        }
      }
    }

    return SplitBillSelection(
      selectedItems: selectedItems,
      paidQtyByCartItemId: normalizedPaidQty,
      totalSelectedQty: totalSelectedQty,
      totalCartQty: totalCartQty,
      subDiscount: subDiscount,
      remainingDiscount: remainingDiscount,
    );
  }
}
