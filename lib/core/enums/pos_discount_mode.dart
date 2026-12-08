/// Konfigurasi tipe diskon manual kasir yang diaktifkan per outlet dari Web Backoffice.
enum PosDiscountMode {
  both('both'),
  percentage('percentage'),
  fixed('fixed');

  final String value;

  const PosDiscountMode(this.value);

  bool get allowPercentage =>
      this == PosDiscountMode.both || this == PosDiscountMode.percentage;

  bool get allowFixed =>
      this == PosDiscountMode.both || this == PosDiscountMode.fixed;

  String get defaultDiscountType =>
      this == PosDiscountMode.fixed ? 'fixed' : 'percentage';

  String normalizeType(String? currentType) {
    if (this == PosDiscountMode.percentage) return 'percentage';
    if (this == PosDiscountMode.fixed) return 'fixed';
    if (currentType == 'percentage' || currentType == 'fixed') {
      return currentType!;
    }
    return 'percentage';
  }

  static PosDiscountMode fromValue(dynamic raw) {
    final normalized = raw?.toString().trim().toLowerCase();
    switch (normalized) {
      case 'percentage':
        return PosDiscountMode.percentage;
      case 'fixed':
        return PosDiscountMode.fixed;
      case 'both':
      default:
        return PosDiscountMode.both;
    }
  }
}
