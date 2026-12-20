class WalletLine {
  final String id;
  final String phoneNumber;
  final String providerName;
  final String? displayName;
  final double currentBalance;
  final double commissionRate;
  final double dailyLimitMax;
  final double dailyLimitRemaining;
  final double monthlyLimitMax;
  final double monthlyLimitRemaining;
  final bool isActive;
  final DateTime updatedAt;

  const WalletLine({
    required this.id,
    required this.phoneNumber,
    required this.providerName,
    this.displayName,
    this.currentBalance = 0,
    required this.commissionRate,
    required this.dailyLimitMax,
    required this.dailyLimitRemaining,
    required this.monthlyLimitMax,
    required this.monthlyLimitRemaining,
    required this.isActive,
    required this.updatedAt,
  });

  factory WalletLine.fromMap(Map<String, dynamic> map) {
    return WalletLine(
      id: map['id'] as String,
      phoneNumber: map['phone_number'] as String,
      providerName: map['provider_name'] as String,
      displayName: map['display_name'] as String?,
      currentBalance: (map['current_balance'] as num?)?.toDouble() ?? 0,
      commissionRate: (map['commission_rate'] as num).toDouble(),
      dailyLimitMax: (map['daily_limit_max'] as num).toDouble(),
      dailyLimitRemaining: (map['daily_limit_remaining'] as num).toDouble(),
      monthlyLimitMax: (map['monthly_limit_max'] as num).toDouble(),
      monthlyLimitRemaining: (map['monthly_limit_remaining'] as num).toDouble(),
      isActive: map['is_active'] as bool? ?? true,
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  double get dailyUsed =>
      (dailyLimitMax - dailyLimitRemaining).clamp(0, dailyLimitMax);
  double get monthlyUsed =>
      (monthlyLimitMax - monthlyLimitRemaining).clamp(0, monthlyLimitMax);
  double get dailyProgress =>
      dailyLimitMax > 0 ? (dailyLimitRemaining / dailyLimitMax).clamp(0, 1) : 0;
  double get monthlyProgress => monthlyLimitMax > 0
      ? (monthlyLimitRemaining / monthlyLimitMax).clamp(0, 1)
      : 0;
}