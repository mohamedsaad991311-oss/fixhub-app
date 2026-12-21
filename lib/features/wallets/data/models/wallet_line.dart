class WalletLine {
  final String id;
  final String phoneNumber;
  final String providerName;
  final String? displayName;
  final double commissionRate;
  final double providerFeePercent;
  final double providerFeeFixed;
  final double currentBalance;
  final bool initialSetupDone;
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
    required this.commissionRate,
    this.providerFeePercent = 0.5,
    this.providerFeeFixed = 0,
    this.currentBalance = 0,
    this.initialSetupDone = false,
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
      commissionRate: (map['commission_rate'] as num?)?.toDouble() ?? 0.0,
      providerFeePercent:
          (map['provider_fee_percent'] as num?)?.toDouble() ?? 0.5,
      providerFeeFixed: (map['provider_fee_fixed'] as num?)?.toDouble() ?? 0.0,
      currentBalance: (map['current_balance'] as num?)?.toDouble() ?? 0.0,
      initialSetupDone: map['initial_setup_done'] as bool? ?? false,
      dailyLimitMax: (map['daily_limit_max'] as num?)?.toDouble() ?? 0.0,
      dailyLimitRemaining:
          (map['daily_limit_remaining'] as num?)?.toDouble() ?? 0.0,
      monthlyLimitMax: (map['monthly_limit_max'] as num?)?.toDouble() ?? 0.0,
      monthlyLimitRemaining:
          (map['monthly_limit_remaining'] as num?)?.toDouble() ?? 0.0,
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