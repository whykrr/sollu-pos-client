import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';

/// Helper UX preventif untuk warna & label eksplisit tombol pembayaran.
/// Mencegah kasir menekan bayar tanpa sadar pada metode pembayaran yang salah.
class PaymentMethodUxHelper {
  const PaymentMethodUxHelper._();

  static bool isCashMethod(PaymentMethod? method) {
    if (method == null) return false;
    return method.type.toLowerCase() == 'cash' ||
        method.name.toLowerCase().contains('tunai');
  }

  static Color colorForMethod(PaymentMethod? method) {
    if (method == null) return SolluColors.neutralDark;
    final type = method.type.toLowerCase();
    if (type == 'cash' || method.name.toLowerCase().contains('tunai')) {
      return const Color(0xFF059669); // Emerald 600
    }
    return switch (type) {
      'qris' => const Color(0xFF7C3AED), // Violet 600
      'edc' || 'debit' || 'credit' => const Color(0xFF2563EB), // Blue 600
      'bank_transfer' || 'transfer' || 'bank' => const Color(0xFF0D9488), // Teal 600
      'ewallet' => const Color(0xFFD97706), // Amber 600
      _ => SolluColors.primary,
    };
  }

  static String ctaLabel({
    required PaymentMethod? method,
    required double amount,
    required bool awaitingNonCashConfirm,
    String suffix = '',
  }) {
    if (method == null) {
      return 'Pilih Metode Pembayaran';
    }
    final formatted = CurrencyFormatter.format(amount.toInt());
    final methodLabel = method.name.trim().toUpperCase();
    if (awaitingNonCashConfirm) {
      return 'Ya, Dana $methodLabel Diterima — $formatted$suffix';
    }
    if (isCashMethod(method)) {
      return 'Bayar via TUNAI — $formatted$suffix';
    }
    return 'Konfirmasi $methodLabel — $formatted$suffix';
  }
}
