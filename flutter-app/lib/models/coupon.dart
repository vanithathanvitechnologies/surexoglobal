class CouponModel {
  final String id;
  final String code;
  final String discountType; // 'percentage' or 'fixed'
  final double discountValue;
  final double minOrderAmount;
  final String description;
  final int usageLimit;
  final int timesUsed;
  final String? expiryDate;
  final String status;

  const CouponModel({
    required this.id,
    required this.code,
    required this.discountType,
    required this.discountValue,
    required this.minOrderAmount,
    required this.description,
    this.usageLimit = 1000,
    this.timesUsed = 0,
    this.expiryDate,
    required this.status,
  });

  factory CouponModel.fromJson(Map<String, dynamic> json) {
    return CouponModel(
      id: json['id']?.toString() ?? '',
      code: (json['code']?.toString() ?? '').toUpperCase(),
      discountType: json['discountType']?.toString() ?? 'fixed',
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0.0,
      minOrderAmount: (json['minOrderAmount'] as num?)?.toDouble() ?? 0.0,
      description: json['description']?.toString() ?? '',
      usageLimit: (json['usageLimit'] as num?)?.toInt() ?? 1000,
      timesUsed: (json['timesUsed'] as num?)?.toInt() ?? 0,
      expiryDate: json['expiryDate']?.toString(),
      status: json['status']?.toString() ?? 'Active',
    );
  }

  double calculateDiscount(double subtotal) {
    if (subtotal < minOrderAmount) return 0.0;
    final raw = discountType.toLowerCase() == 'percentage'
        ? ((subtotal * discountValue) / 100.0).roundToDouble()
        : discountValue;
    if (subtotal > 0 && raw > subtotal) return subtotal;
    return raw;
  }
}
