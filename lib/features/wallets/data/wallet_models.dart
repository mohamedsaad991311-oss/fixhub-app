class WalletAccount {
  final String id;
  final String tenantId;
  final String name;
  final String accountType;
  final String provider;
  final String? accountNumber;
  final String? ownerName;
  final double currentBalance;
  final double dailyInLimit;
  final double dailyOutLimit;
  final double dailyInUsed;
  final double dailyOutUsed;
  final double monthlyInLimit;
  final double monthlyOutLimit;
  final double monthlyInUsed;
  final double monthlyOutUsed;
  final int alertThresholdPct;
  final double defaultCommissionPct;
  final double minCommission;
  final String colorHex;
  final bool isActive;

  const WalletAccount({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.accountType,
    required this.provider,
    this.accountNumber,
    this.ownerName,
    required this.currentBalance,
    required this.dailyInLimit,
    required this.dailyOutLimit,
    required this.dailyInUsed,
    required this.dailyOutUsed,
    required this.monthlyInLimit,
    required this.monthlyOutLimit,
    required this.monthlyInUsed,
    required this.monthlyOutUsed,
    required this.alertThresholdPct,
    required this.defaultCommissionPct,
    required this.minCommission,
    required this.colorHex,
    required this.isActive,
  });

  factory WalletAccount.fromJson(Map<String, dynamic> json) {
    double numVal(String k, [double def = 0]) =>
        (json[k] as num?)?.toDouble() ?? def;
    return WalletAccount(
      id: json['id'] as String,
      tenantId: (json['tenant_id'] ?? '') as String,
      name: (json['name'] as String?) ?? '',
      accountType: (json['account_type'] as String?) ?? 'wallet',
      provider:
          (json['provider'] ?? json['account_type']) as String? ?? 'wallet',
      accountNumber: json['account_number'] as String?,
      ownerName: json['owner_name'] as String?,
      currentBalance: numVal('current_balance'),
      dailyInLimit: numVal('daily_in_limit', 60000),
      dailyOutLimit: numVal('daily_out_limit', 60000),
      dailyInUsed: numVal('daily_in_used'),
      dailyOutUsed: numVal('daily_out_used'),
      monthlyInLimit: numVal('monthly_in_limit', 200000),
      monthlyOutLimit:
          numVal('monthly_out_limit', numVal('monthly_limit', 200000)),
      monthlyInUsed: numVal('monthly_in_used'),
      monthlyOutUsed: numVal('monthly_out_used', numVal('used_limit')),
      alertThresholdPct: (json['alert_threshold_pct'] as num?)?.toInt() ?? 80,
      defaultCommissionPct: numVal('default_commission_pct', 1.0),
      minCommission: numVal('min_commission', 5.0),
      colorHex: (json['color_hex'] as String?) ?? '#D32F2F',
      isActive: (json['is_active'] as bool?) ?? true,
    );
  }

  bool get isCashDrawer => accountType == 'cash' || provider == 'cash_drawer';
  double get dailyOutRemaining =>
      (dailyOutLimit - dailyOutUsed).clamp(0, double.infinity);
  double get monthlyOutRemaining =>
      (monthlyOutLimit - monthlyOutUsed).clamp(0, double.infinity);
  double get dailyOutRatio =>
      dailyOutLimit <= 0 ? 0 : (dailyOutUsed / dailyOutLimit).clamp(0.0, 1.0);
  double get monthlyOutRatio => monthlyOutLimit <= 0
      ? 0
      : (monthlyOutUsed / monthlyOutLimit).clamp(0.0, 1.0);
  bool get isNearLimit =>
      !isCashDrawer &&
      ((dailyOutRatio * 100) >= alertThresholdPct ||
          (monthlyOutRatio * 100) >= alertThresholdPct);
}

class WalletTransactionItem {
  final String id;
  final String accountId;
  final String txType;
  final double amount;
  final double providerFee;
  final double shopCommission;
  final String feePayer;
  final double netWalletImpact;
  final double netCashImpact;
  final String? clientPhone;
  final String? referenceNo;
  final String? notes;
  final String status;
  final DateTime createdAt;

  const WalletTransactionItem({
    required this.id,
    required this.accountId,
    required this.txType,
    required this.amount,
    required this.providerFee,
    required this.shopCommission,
    required this.feePayer,
    required this.netWalletImpact,
    required this.netCashImpact,
    this.clientPhone,
    this.referenceNo,
    this.notes,
    required this.status,
    required this.createdAt,
  });

  factory WalletTransactionItem.fromJson(Map<String, dynamic> json) {
    double numVal(String k) => (json[k] as num?)?.toDouble() ?? 0;
    return WalletTransactionItem(
      id: json['id'] as String,
      accountId: (json['line_id'] ?? json['account_id'] ?? '') as String,
      txType: (json['tx_type'] as String?) ?? 'transfer_out',
      amount: numVal('amount'),
      providerFee: numVal('provider_fee'),
      shopCommission: numVal('commission') != 0
          ? numVal('commission')
          : numVal('shop_commission'),
      feePayer: (json['fee_payer'] as String?) ?? 'customer',
      netWalletImpact: numVal('net_wallet_impact'),
      netCashImpact: numVal('net_cash_impact'),
      clientPhone: json['client_phone'] as String?,
      referenceNo: json['reference_no'] as String?,
      notes: json['notes'] as String?,
      status: (json['status'] as String?) ?? 'success',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}