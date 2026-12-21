import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Direction of initiation for inter-outlet stock documents — 1:1 with Laravel `StockInitiationType`.
enum StockInitiationType {
  push('push', 'Kirim Stok (Push)', 'Kirim'),
  pull('pull', 'Minta Stok (Request)', 'Request');

  final String value;
  final String label;
  final String shortLabel;

  const StockInitiationType(this.value, this.label, this.shortLabel);

  static StockInitiationType fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final type in StockInitiationType.values) {
      if (type.value == normalized) return type;
    }
    return StockInitiationType.push;
  }

  bool get isPull => this == StockInitiationType.pull;
  bool get isPush => this == StockInitiationType.push;

  Color get textColor =>
      isPull ? const Color(0xFF0369A1) : SolluColors.neutralDarker;

  Color get backgroundColor =>
      isPull ? const Color(0xFFE0F2FE) : const Color(0xFFF1F5F9);

  Color get borderColor =>
      isPull ? const Color(0xFF7DD3FC) : SolluColors.border;
}
