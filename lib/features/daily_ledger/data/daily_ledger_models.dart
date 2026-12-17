class PaymentAccount {
  final String id;
  final String name;
  final String accountType;
  final double currentBalance;
  final double monthlyLimit;
  final double usedLimit;
  final String colorHex;
  final bool isActive;

  PaymentAccount({
    required this.id,
    required this.name,
    required this.accountType,
    required this.currentBalance,
    required this.monthlyLimit,
    required this.usedLimit,
    required this.colorHex,
    required this.isActive,
  });

  double get remainingLimit =>
      monthlyLimit <= 0 ? 0 : (monthlyLimit - usedLimit).clamp(0, monthlyLimit);

  double get limitUsageRatio =>
      monthlyLimit <= 0 ? 0 : (usedLimit / monthlyLimit).clamp(0.0, 1.0);

  bool get isNearLimit => monthlyLimit > 0 && limitUsageRatio >= 0.85;

  factory PaymentAccount.fromJson(Map<String, dynamic> j) => PaymentAccount(
        id: j['id'].toString(),
        name: (j['name'] ?? '').toString(),
        accountType: (j['account_type'] ?? 'cash').toString(),
        currentBalance: (j['current_balance'] as num?)?.toDouble() ?? 0,
        monthlyLimit: (j['monthly_limit'] as num?)?.toDouble() ?? 0,
        usedLimit: (j['used_limit'] as num?)?.toDouble() ?? 0,
        colorHex: (j['color_hex'] ?? '#1E88E5').toString(),
        isActive: j['is_active'] != false,
      );
}

class DailyShift {
  final String id;
  final String shiftDate;
  final String status; final String shiftType; final String? openedByName; final String? closedByName;
  final double discrepancyTotal;
  final bool hasDiscrepancy;
  final String? notes;

  DailyShift({
    required this.id,
    required this.shiftDate,
    required this.status, this.shiftType = 'morning', this.openedByName, this.closedByName,
    required this.discrepancyTotal,
    required this.hasDiscrepancy,
    this.notes,
  });

  factory DailyShift.fromJson(Map<String, dynamic> j) => DailyShift(
        id: j['id'].toString(),
        shiftDate: (j['shift_date'] ?? '').toString(),
        status: (j['status'] ?? 'open').toString(), shiftType: (j['shift_type'] ?? 'morning').toString(), openedByName: j['opened_by_name']?.toString(), closedByName: j['closed_by_name']?.toString(),
        discrepancyTotal: (j['discrepancy_total'] as num?)?.toDouble() ?? 0,
        hasDiscrepancy: j['has_discrepancy'] == true,
        notes: j['notes']?.toString(),
      );
}

class LedgerEntry {
  final String id;
  final String shiftId;
  final String entryType;
  final String title;
  final String? inventoryItemId;
  final int quantity;
  final double unitPrice;
  final double costPrice;
  final double totalAmount;
  final String accountId;
  final DateTime createdAt;
  final String? notes;

  LedgerEntry({
    required this.id,
    required this.shiftId,
    required this.entryType,
    required this.title,
    this.inventoryItemId,
    required this.quantity,
    required this.unitPrice,
    required this.costPrice,
    required this.totalAmount,
    required this.accountId,
    required this.createdAt,
    this.notes,
  });

  double get profit =>
      entryType == 'expense' ? 0 : (totalAmount - (costPrice * quantity));

  factory LedgerEntry.fromJson(Map<String, dynamic> j) => LedgerEntry(
        id: j['id'].toString(),
        shiftId: (j['shift_id'] ?? '').toString(),
        entryType: (j['entry_type'] ?? 'sale').toString(),
        title: (j['title'] ?? '').toString(),
        inventoryItemId: j['inventory_item_id']?.toString(),
        quantity: (j['quantity'] as num?)?.toInt() ?? 1,
        unitPrice: (j['unit_price'] as num?)?.toDouble() ?? 0,
        costPrice: (j['cost_price'] as num?)?.toDouble() ?? 0,
        totalAmount: (j['total_amount'] as num?)?.toDouble() ?? 0,
        accountId: (j['account_id'] ?? '').toString(),
        createdAt: DateTime.tryParse((j['created_at'] ?? '').toString()) ??
            DateTime.now(),
        notes: j['notes']?.toString(),
      );
}
