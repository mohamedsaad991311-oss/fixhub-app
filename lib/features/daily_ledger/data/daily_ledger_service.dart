import 'package:supabase_flutter/supabase_flutter.dart';
import 'daily_ledger_models.dart';

typedef ItemRow = Map<String, dynamic>;

class DailyLedgerService {
  final _db = Supabase.instance.client;

  Future<String> _getTenantId() async {
    final uid = _db.auth.currentUser?.id;
    try {
      final inv = await _db
          .from('inventory')
          .select('tenant_id')
          .limit(1)
          .maybeSingle();
      if (inv != null && inv['tenant_id'] != null) {
        return inv['tenant_id'].toString();
      }
    } catch (_) {}
    try {
      final rec =
          await _db.from('receipts').select('tenant_id').limit(1).maybeSingle();
      if (rec != null && rec['tenant_id'] != null) {
        return rec['tenant_id'].toString();
      }
    } catch (_) {}
    return uid ?? '00000000-0000-0000-0000-000000000000';
  }

  Future<List<PaymentAccount>> getAccounts() async {
    final tid = await _getTenantId();
    var res = await _db
        .from('payment_accounts')
        .select()
        .eq('tenant_id', tid)
        .eq('is_active', true)
        .order('created_at');
    if ((res as List).isEmpty) {
      await _db.from('payment_accounts').insert([
        {
          'tenant_id': tid,
          'name': 'درج الكاش',
          'account_type': 'cash',
          'current_balance': 0,
          'monthly_limit': 0,
          'color_hex': '#2E7D32',
        },
        {
          'tenant_id': tid,
          'name': 'ماكينة فوري',
          'account_type': 'pos_machine',
          'current_balance': 0,
          'monthly_limit': 0,
          'color_hex': '#F9A825',
        },
        {
          'tenant_id': tid,
          'name': 'فودافون كاش',
          'account_type': 'wallet',
          'current_balance': 0,
          'monthly_limit': 200000,
          'color_hex': '#D32F2F',
        },
        {
          'tenant_id': tid,
          'name': 'إنستاباي',
          'account_type': 'instapay',
          'current_balance': 0,
          'monthly_limit': 0,
          'color_hex': '#6A1B9A',
        },
      ]);
      res = await _db
          .from('payment_accounts')
          .select()
          .eq('tenant_id', tid)
          .eq('is_active', true)
          .order('created_at');
    }
    return (res as List)
        .map((e) => PaymentAccount.fromJson(ItemRow.from(e as Map)))
        .toList();
  }

  Future<PaymentAccount> _getDefaultCashAccount(
      List<PaymentAccount> accounts) async {
    return accounts.firstWhere(
      (a) => a.accountType == 'cash',
      orElse: () => accounts.first,
    );
  }

  Future<void> addAccount({
    required String name,
    required String type,
    required double initialBalance,
    double monthlyLimit = 0,
    String colorHex = '#1E88E5',
  }) async {
    final tid = await _getTenantId();
    await _db.from('payment_accounts').insert({
      'tenant_id': tid,
      'name': name.trim(),
      'account_type': type,
      'current_balance': initialBalance,
      'monthly_limit': monthlyLimit,
      'used_limit': 0,
      'color_hex': colorHex,
      'is_active': true,
      'is_disabled': false,
    });
  }

  Future<void> updateAccountBalanceOrLimit(
    String id, {
    double? balance,
    double? monthlyLimit,
    String? colorHex,
    bool? resetUsedLimit,
  }) async {
    final data = ItemRow();
    if (balance != null) data['current_balance'] = balance;
    if (monthlyLimit != null) data['monthly_limit'] = monthlyLimit;
    if (colorHex != null) data['color_hex'] = colorHex;
    if (resetUsedLimit == true) data['used_limit'] = 0;
    if (data.isNotEmpty) {
      await _db.from('payment_accounts').update(data).eq('id', id);
    }
  }

  /// تعديل بيانات الماكينة أو المحفظة (البند 9)
  Future<void> updateAccountDetails({
    required String id,
    required String name,
    double? monthlyLimit,
    String? colorHex,
  }) async {
    final data = ItemRow()..['name'] = name.trim();
    if (monthlyLimit != null) data['monthly_limit'] = monthlyLimit;
    if (colorHex != null) data['color_hex'] = colorHex;
    await _db.from('payment_accounts').update(data).eq('id', id);
  }

  /// حذف/إخفاء الماكينة أو المحفظة بدون مسح حركاتها القديمة (البند 9)
  Future<void> deleteAccount(String id) async {
    await _db
        .from('payment_accounts')
        .update({'is_active': false}).eq('id', id);
  }

  /// شحن/إضافة رصيد لماكينة مع دعم الشحن (فوري من الدرج/محفظة) أو (آجل مستحق للمندوب)
  Future<void> topUpAccountFromSource({
    required DailyShift shift,
    required PaymentAccount targetAccount,
    required double amount,
    PaymentAccount? sourceAccount,
    bool isDeferred = false,
    String? notes,
  }) async {
    if (amount <= 0) return;
    final tid = await _getTenantId();

    // 1) زيادة رصيد الماكينة المستهدفة دائماً
    final newTargetBal = targetAccount.currentBalance + amount;
    await _db
        .from('payment_accounts')
        .update({'current_balance': newTargetBal}).eq('id', targetAccount.id);

    // 2) لو الشحن آجل: نسجّله كمستحق للمندوب ولا نخصم من الدرج الآن
    if (isDeferred) {
      final accRow = await _db
          .from('payment_accounts')
          .select('pending_delegate_amount')
          .eq('id', targetAccount.id)
          .maybeSingle();
      final currentPending =
          ((accRow?['pending_delegate_amount'] as num?)?.toDouble() ?? 0.0);

      await _db.from('payment_accounts').update({
        'pending_delegate_amount': currentPending + amount,
      }).eq('id', targetAccount.id);

      await _db.from('delegate_dues').insert({
        'tenant_id': tid,
        'account_id': targetAccount.id,
        'shift_id': shift.id,
        'amount': amount,
        'status': 'pending',
        'notes': notes ?? 'شحن آجل - ${targetAccount.name}',
      });
      return;
    }

    // 3) لو الشحن فوري: خصم تلقائي من مصدر السداد مع منع السالب لدرج الكاش
    if (sourceAccount != null && sourceAccount.id != targetAccount.id) {
      final rawNewBal = sourceAccount.currentBalance - amount;
      if (sourceAccount.accountType == 'cash' && rawNewBal < 0) {
        throw Exception('لا يمكن السحب لأن رصيد درج الكاش غير كافٍ');
      }
      final newSourceBal = rawNewBal < 0 ? 0.0 : rawNewBal;

      await _db
          .from('payment_accounts')
          .update({'current_balance': newSourceBal}).eq('id', sourceAccount.id);

      await _db.from('daily_ledger_entries').insert({
        'tenant_id': tid,
        'shift_id': shift.id,
        'entry_type': 'expense',
        'title': 'تغذية رصيد ${targetAccount.name}',
        'quantity': 1,
        'unit_price': amount,
        'cost_price': 0,
        'total_amount': amount,
        'account_id': sourceAccount.id,
        'created_by': _db.auth.currentUser?.id,
        'notes': notes ?? 'سداد فوري للمندوب من ${sourceAccount.name}',
      });
    }
  }

  /// جلب مستحقات المندوبين المعلقة (للإشعارات وشاشة التقفيل)
  Future<List<ItemRow>> getPendingDelegateDues() async {
    final tid = await _getTenantId();
    try {
      final res = await _db
          .from('delegate_dues')
          .select()
          .eq('tenant_id', tid)
          .eq('status', 'pending')
          .order('created_at', ascending: false);
      return (res as List).map((e) => ItemRow.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  /// تأكيد سداد مبلغ آجل للمندوب وخصمه من درج الكاش كبند رسمي
  Future<void> payDelegateDue({
    required DailyShift shift,
    required PaymentAccount cashAccount,
    required String dueId,
    required String machineAccountId,
    required double amount,
    String? notes,
  }) async {
    if (amount <= 0) return;
    final tid = await _getTenantId();

    if (cashAccount.currentBalance < amount) {
      throw Exception('رصيد درج الكاش غير كافٍ لسداد المندوب');
    }

    // خصم من درج الكاش
    await _db.from('payment_accounts').update({
      'current_balance': cashAccount.currentBalance - amount,
    }).eq('id', cashAccount.id);

    // إنقاص المستحقات من المكنة
    final accRow = await _db
        .from('payment_accounts')
        .select('pending_delegate_amount')
        .eq('id', machineAccountId)
        .maybeSingle();
    final currentPending =
        ((accRow?['pending_delegate_amount'] as num?)?.toDouble() ?? 0.0);
    final newPending =
        (currentPending - amount) < 0 ? 0.0 : (currentPending - amount);
    await _db.from('payment_accounts').update({
      'pending_delegate_amount': newPending,
    }).eq('id', machineAccountId);

    // تحديث حالة المستحق إلى مدفوع
    await _db.from('delegate_dues').update({
      'status': 'paid',
      'paid_at': DateTime.now().toIso8601String(),
      'paid_shift_id': shift.id,
    }).eq('id', dueId);

    // تسجيل الحركة في اليومية كـ سداد مندوب
    await _db.from('daily_ledger_entries').insert({
      'tenant_id': tid,
      'shift_id': shift.id,
      'entry_type': 'expense',
      'title': 'سداد مندوب (شحن آجل)',
      'quantity': 1,
      'unit_price': amount,
      'cost_price': 0,
      'total_amount': amount,
      'account_id': cashAccount.id,
      'created_by': _db.auth.currentUser?.id,
      'notes': notes ?? 'تم تسليم المبلغ للمندوب من درج الكاش',
    });
  }

  /// إضافة أو سحب مباشر من درج الكاش مع منع السالب
  Future<void> adjustCashDrawer({
    required DailyShift shift,
    required PaymentAccount cashAccount,
    required double amount,
    required bool isDeposit,
    String? notes,
  }) async {
    if (amount <= 0) return;
    final tid = await _getTenantId();
    final newBal = isDeposit
        ? cashAccount.currentBalance + amount
        : cashAccount.currentBalance - amount;
    if (!isDeposit && newBal < 0) {
      throw Exception('درج الكاش لا يمكن أن يكون بالسالب');
    }

    await _db.from('payment_accounts').update({
      'current_balance': newBal,
    }).eq('id', cashAccount.id);

    await _db.from('daily_ledger_entries').insert({
      'tenant_id': tid,
      'shift_id': shift.id,
      'entry_type': isDeposit ? 'income' : 'expense',
      'title': isDeposit ? 'إيداع في درج الكاش' : 'سحب من درج الكاش',
      'quantity': 1,
      'unit_price': amount,
      'cost_price': 0,
      'total_amount': amount,
      'account_id': cashAccount.id,
      'created_by': _db.auth.currentUser?.id,
      'notes': notes,
    });
  }

  /// مرتجع / سحب رصيد من المكنة للمندوب (إما استلمت كاش في الدرج أو خصم من حسابه الآجل)
  Future<void> returnToDelegate({
    required DailyShift shift,
    required PaymentAccount machineAccount,
    required PaymentAccount cashAccount,
    required double amount,
    required bool
        receivedCash, // true = استلمت كاش في الدرج | false = خصم من الآجل (مقاصة)
    String? notes,
  }) async {
    if (amount <= 0) return;
    final tid = await _getTenantId();

    if (machineAccount.currentBalance < amount) {
      throw Exception('رصيد الماكينة غير كافٍ لعمل مرتجع بهذا المبلغ');
    }

    // 1) خصم المبلغ من رصيد الماكينة دائماً
    await _db.from('payment_accounts').update({
      'current_balance': machineAccount.currentBalance - amount,
    }).eq('id', machineAccount.id);

    if (receivedCash) {
      // 2-أ) لو استلمت كاش: يزيد درج الكاش تلقائياً
      await _db.from('payment_accounts').update({
        'current_balance': cashAccount.currentBalance + amount,
      }).eq('id', cashAccount.id);

      await _db.from('daily_ledger_entries').insert({
        'tenant_id': tid,
        'shift_id': shift.id,
        'entry_type': 'income',
        'title': 'مرتجع من ${machineAccount.name} للمندوب (استلام كاش)',
        'quantity': 1,
        'unit_price': amount,
        'cost_price': 0,
        'total_amount': amount,
        'account_id': cashAccount.id,
        'created_by': _db.auth.currentUser?.id,
        'notes': notes ?? 'تم سحب الرصيد من الماكينة واستلامه كاش في الدرج',
      });
    } else {
      // 2-ب) لو مقاصة من الحساب الآجل: ينقص pending_delegate_amount بدون لمس الدرج
      final accRow = await _db
          .from('payment_accounts')
          .select('pending_delegate_amount')
          .eq('id', machineAccount.id)
          .maybeSingle();
      final curPending =
          ((accRow?['pending_delegate_amount'] as num?)?.toDouble() ?? 0.0);
      final newPending =
          (curPending - amount) < 0 ? 0.0 : (curPending - amount);

      await _db.from('payment_accounts').update({
        'pending_delegate_amount': newPending,
      }).eq('id', machineAccount.id);

      await _db.from('daily_ledger_entries').insert({
        'tenant_id': tid,
        'shift_id': shift.id,
        'entry_type': 'expense',
        'title': 'مرتجع من ${machineAccount.name} للمندوب (خصم من الآجل)',
        'quantity': 1,
        'unit_price': amount,
        'cost_price': 0,
        'total_amount': amount,
        'account_id': machineAccount.id,
        'created_by': _db.auth.currentUser?.id,
        'notes': notes ?? 'مقاصة: تم خصم المرتجع من مستحقات المندوب الآجلة',
      });
    }
  }

  /// تعطيل أو إعادة تفعيل ماكينة مؤقتاً مع بقاء رصيدها مُرحّلاً في اليوميات
  Future<void> toggleAccountDisabled({
    required String accountId,
    required bool isDisabled,
  }) async {
    await _db.from('payment_accounts').update({
      'is_disabled': isDisabled,
    }).eq('id', accountId);
  }

  /// تصفية رصيد ماكينة معطلة بالكامل وتحويله إلى درج الكاش
  Future<void> liquidateDisabledAccountToCash({
    required DailyShift shift,
    required PaymentAccount disabledAccount,
    required PaymentAccount cashAccount,
    String? notes,
  }) async {
    final amt = disabledAccount.currentBalance;
    if (amt <= 0) return;
    final tid = await _getTenantId();

    await _db.from('payment_accounts').update({
      'current_balance': 0.0,
    }).eq('id', disabledAccount.id);

    await _db.from('payment_accounts').update({
      'current_balance': cashAccount.currentBalance + amt,
    }).eq('id', cashAccount.id);

    await _db.from('daily_ledger_entries').insert({
      'tenant_id': tid,
      'shift_id': shift.id,
      'entry_type': 'income',
      'title': 'تصفية رصيد ${disabledAccount.name} إلى درج الكاش',
      'quantity': 1,
      'unit_price': amt,
      'cost_price': 0,
      'total_amount': amt,
      'account_id': cashAccount.id,
      'created_by': _db.auth.currentUser?.id,
      'notes': notes ?? 'تحويل رصيد ماكينة معطلة إلى درج الكاش',
    });
  }

  Future<DailyShift> getOrOpenCurrentShift(
      List<PaymentAccount> accounts) async {
    final tid = await _getTenantId();
    final today = DateTime.now().toIso8601String().split('T').first;

    // 1) الإبقاء على أي شفت مفتوح حتى لو تغيّر التاريخ (التقفيل يدوي وليس بالوقت)
    final openList = await _db
        .from('daily_shifts')
        .select()
        .eq('tenant_id', tid)
        .eq('status', 'open')
        .order('opened_at', ascending: false)
        .limit(1);
    if ((openList as List).isNotEmpty) {
      return DailyShift.fromJson(ItemRow.from(openList.first as Map));
    }

    // 2) لو مفيش أي شفت مفتوح، نفتح يومية جديدة بتاريخ النهارده وبالأرصدة الحالية
    final opening = {for (final a in accounts) a.id: a.currentBalance};
    final inserted = await _db
        .from('daily_shifts')
        .insert({
          'tenant_id': tid,
          'shift_date': today,
          'shift_type': 'morning',
          'status': 'open',
          'opened_by': _db.auth.currentUser?.id,
          'opening_balances': opening,
        })
        .select()
        .single();
    return DailyShift.fromJson(ItemRow.from(inserted));
  }

  /// متوافقة مع الاستدعاء الديناميكي في daily_ledger_page.dart
  Future<DailyShift> openOrGetShiftByDate(
    String dateStr,
    List<PaymentAccount> accounts,
  ) async {
    final dt = DateTime.tryParse(dateStr) ?? DateTime.now();
    return openOrCreateShiftByDate(dt, accounts);
  }

  /// فتح يومية بتاريخ سابق لتسجيل الدفتر القديم دون التأثير على يومية اليوم (البند 10)
  Future<DailyShift> openOrCreateShiftByDate(
    DateTime date,
    List<PaymentAccount> accounts,
  ) async {
    final tid = await _getTenantId();
    final dateStr = '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
    final existing = await _db
        .from('daily_shifts')
        .select()
        .eq('tenant_id', tid)
        .eq('shift_date', dateStr)
        .order('opened_at', ascending: false)
        .limit(1);
    if ((existing as List).isNotEmpty) {
      return DailyShift.fromJson(ItemRow.from(existing.first as Map));
    }
    final opening = {for (final a in accounts) a.id: 0.0};
    final inserted = await _db
        .from('daily_shifts')
        .insert({
          'tenant_id': tid,
          'shift_date': dateStr,
          'shift_type': 'morning',
          'status': 'closed',
          'opened_by': _db.auth.currentUser?.id,
          'opening_balances': opening,
          'notes': 'يومية بتاريخ سابق (دفتر قديم)',
        })
        .select()
        .single();
    return DailyShift.fromJson(ItemRow.from(inserted));
  }

  Future<List<DailyShift>> getClosedShifts() async {
    final tid = await _getTenantId();
    final res = await _db
        .from('daily_shifts')
        .select()
        .eq('tenant_id', tid)
        .eq('status', 'closed')
        .order('closed_at', ascending: false)
        .limit(30);
    return (res as List)
        .map((e) => DailyShift.fromJson(ItemRow.from(e as Map)))
        .toList();
  }

  Future<List<LedgerEntry>> getShiftEntries(String shiftId) async {
    final res = await _db
        .from('daily_ledger_entries')
        .select()
        .eq('shift_id', shiftId)
        .order('created_at', ascending: false);
    return (res as List)
        .map((e) => LedgerEntry.fromJson(ItemRow.from(e as Map)))
        .toList();
  }

  Future<List<LedgerEntry>> getAccountStatement(String accountId) async {
    final res = await _db
        .from('daily_ledger_entries')
        .select()
        .eq('account_id', accountId)
        .order('created_at', ascending: false)
        .limit(50);
    return (res as List)
        .map((e) => LedgerEntry.fromJson(ItemRow.from(e as Map)))
        .toList();
  }

  Future<List<ItemRow>> searchShopItems(String query) async {
    final q = query.trim();
    if (q.length < 2) return [];
    final res = await _db
        .from('inventory')
        .select('id, name, name_ar, quantity, selling_price, cost_price')
        .isFilter('deleted_at', null)
        .eq('is_shop_item', true)
        .or('name.ilike.%$q%,name_ar.ilike.%$q%')
        .limit(15);
    return (res as List).map((e) => ItemRow.from(e as Map)).toList();
  }

  Future<List<ItemRow>> getActiveTechnicians() async {
    final tid = await _getTenantId();
    try {
      final res = await _db
          .from('staff')
          .select('id, name, daily_wage, role')
          .eq('tenant_id', tid)
          .eq('is_active', true);
      return (res as List).map((e) => ItemRow.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> recordCashExpense({
    required String title,
    required double amount,
    String? notes,
  }) async {
    if (amount <= 0) return;
    final accounts = await getAccounts();
    final shift = await getOrOpenCurrentShift(accounts);
    final cashAcc = await _getDefaultCashAccount(accounts);
    await addEntry(
      shift: shift,
      account: cashAcc,
      entryType: 'expense',
      title: title,
      quantity: 1,
      unitPrice: amount,
      notes: notes,
    );
  }

  Future<void> payTechnicianDailyWage({
    required String technicianName,
    required double dailyWage,
    String? notes,
  }) async {
    await recordCashExpense(
      title: 'يومية فني: $technicianName',
      amount: dailyWage,
      notes: notes ?? 'صرف يومية ثابتة',
    );
  }

  Future<LedgerEntry> addEntry({
    required DailyShift shift,
    required PaymentAccount account,
    required String entryType,
    required String title,
    String? inventoryItemId,
    int quantity = 1,
    required double unitPrice,
    double costPrice = 0,
    String? notes,
  }) async {
    final tid = await _getTenantId();
    final total = unitPrice * quantity;
    final isOut = entryType == 'expense';
    final rawNewBalance = isOut
        ? (account.currentBalance - total)
        : (account.currentBalance + total);

    // منع درج الكاش من السالب
    if (isOut && account.accountType == 'cash' && rawNewBalance < 0) {
      throw Exception('رصيد درج الكاش غير كافٍ لهذه العملية');
    }

    final newBalance = rawNewBalance;
    final newUsedLimit = (account.monthlyLimit > 0 && !isOut)
        ? (account.usedLimit + total)
        : account.usedLimit;

    final inserted = await _db
        .from('daily_ledger_entries')
        .insert({
          'tenant_id': tid,
          'shift_id': shift.id,
          'entry_type': entryType,
          'title': title,
          'inventory_item_id': inventoryItemId,
          'quantity': quantity,
          'unit_price': unitPrice,
          'cost_price': costPrice,
          'total_amount': total,
          'account_id': account.id,
          'created_by': _db.auth.currentUser?.id,
          'notes': notes,
        })
        .select()
        .single();

    await _db.from('payment_accounts').update({
      'current_balance': newBalance,
      'used_limit': newUsedLimit,
    }).eq('id', account.id);

    if (inventoryItemId != null && inventoryItemId.isNotEmpty) {
      await _adjustInventoryQty(inventoryItemId, -quantity);
    }

    return LedgerEntry.fromJson(ItemRow.from(inserted));
  }

  Future<void> deleteEntry(LedgerEntry entry) async {
    await _revertEntryEffects(entry);
    await _db.from('daily_ledger_entries').delete().eq('id', entry.id);
  }

  Future<void> updateEntry({
    required LedgerEntry oldEntry,
    required PaymentAccount newAccount,
    required String newEntryType,
    required String newTitle,
    required int newQuantity,
    required double newUnitPrice,
    String? newNotes,
  }) async {
    await _revertEntryEffects(oldEntry);

    final freshAccRow = await _db
        .from('payment_accounts')
        .select()
        .eq('id', newAccount.id)
        .single();
    final freshAcc = PaymentAccount.fromJson(ItemRow.from(freshAccRow));

    final newTotal = newUnitPrice * newQuantity;
    final isOut = newEntryType == 'expense';
    final updatedBal = isOut
        ? (freshAcc.currentBalance - newTotal)
        : (freshAcc.currentBalance + newTotal);
    final updatedLimit = (freshAcc.monthlyLimit > 0 && !isOut)
        ? (freshAcc.usedLimit + newTotal)
        : freshAcc.usedLimit;

    await _db.from('daily_ledger_entries').update({
      'entry_type': newEntryType,
      'title': newTitle.trim(),
      'quantity': newQuantity,
      'unit_price': newUnitPrice,
      'total_amount': newTotal,
      'account_id': freshAcc.id,
      'notes': newNotes,
    }).eq('id', oldEntry.id);

    await _db.from('payment_accounts').update({
      'current_balance': updatedBal,
      'used_limit': updatedLimit,
    }).eq('id', freshAcc.id);

    if (oldEntry.inventoryItemId != null &&
        oldEntry.inventoryItemId!.isNotEmpty) {
      await _adjustInventoryQty(oldEntry.inventoryItemId!, -newQuantity);
    }
  }

  Future<void> _revertEntryEffects(LedgerEntry entry) async {
    final accRow = await _db
        .from('payment_accounts')
        .select()
        .eq('id', entry.accountId)
        .maybeSingle();
    if (accRow != null) {
      final acc = PaymentAccount.fromJson(ItemRow.from(accRow));
      final isOut = entry.entryType == 'expense';
      final revertedBal = isOut
          ? (acc.currentBalance + entry.totalAmount)
          : (acc.currentBalance - entry.totalAmount);
      final revertedLimit = (acc.monthlyLimit > 0 && !isOut)
          ? ((acc.usedLimit - entry.totalAmount) < 0
              ? 0.0
              : (acc.usedLimit - entry.totalAmount))
          : acc.usedLimit;

      await _db.from('payment_accounts').update({
        'current_balance': revertedBal,
        'used_limit': revertedLimit,
      }).eq('id', acc.id);
    }

    if (entry.inventoryItemId != null && entry.inventoryItemId!.isNotEmpty) {
      await _adjustInventoryQty(entry.inventoryItemId!, entry.quantity);
    }
  }

  Future<void> _adjustInventoryQty(String itemId, int delta) async {
    final item = await _db
        .from('inventory')
        .select('quantity')
        .eq('id', itemId)
        .maybeSingle();
    if (item != null) {
      final curQty = (item['quantity'] as num?)?.toInt() ?? 0;
      final nextQty = (curQty + delta) < 0 ? 0 : (curQty + delta);
      await _db.from('inventory').update({
        'quantity': nextQty,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', itemId);
    }
  }

  Future<void> closeShiftAndOpenNext({
    required DailyShift shift,
    required List<PaymentAccount> accounts,
    required Map<String, double> actualBalances,
    String? notes,
  }) async {
    final tid = await _getTenantId();
    final expected = {for (final a in accounts) a.id: a.currentBalance};
    double diffTotal = 0;
    for (final a in accounts) {
      final act = actualBalances[a.id] ?? a.currentBalance;
      diffTotal += (act - a.currentBalance);
      await _db
          .from('payment_accounts')
          .update({'current_balance': act}).eq('id', a.id);
    }
    final hasDiff = diffTotal.abs() > 0.01;
    final nextType = shift.shiftType == 'morning' ? 'evening' : 'morning';
    await _db.from('daily_shifts').update({
      'status': 'closed',
      'closed_at': DateTime.now().toIso8601String(),
      'closed_by': _db.auth.currentUser?.id,
      'expected_balances': expected,
      'actual_balances': actualBalances,
      'discrepancy_total': diffTotal,
      'has_discrepancy': hasDiff,
      'notes': notes,
    }).eq('id', shift.id);

    final today = DateTime.now().toIso8601String().split('T').first;
    await _db.from('daily_shifts').insert({
      'tenant_id': tid,
      'shift_date': today,
      'shift_type': nextType,
      'status': 'open',
      'opened_by': _db.auth.currentUser?.id,
      'opening_balances': actualBalances,
    });
  }

  Future<List<dynamic>> searchRepairParts(String query) async {
    final tid = await _getTenantId();
    final q = query.trim();
    if (q.isEmpty) return [];
    final rows = await _db
        .from('inventory')
        .select('id, name, name_ar, quantity, cost_price')
        .eq('tenant_id', tid)
        .gt('quantity', 0)
        .or('name.ilike.%$q%,name_ar.ilike.%$q%')
        .limit(8);
    return rows as List;
  }

  Future<void> recordRepairDelivery({
    required String receiptNumber,
    required String customerName,
    required String deviceName,
    required double collectedAmount,
    required String accountId,
    String? partInventoryId,
    String? partName,
    double partCostPrice = 0,
  }) async {
    final tid = await _getTenantId();
    final today = DateTime.now().toIso8601String().split('T').first;

    if (collectedAmount > 0) {
      await _db.from('daily_ledger').insert({
        'tenant_id': tid,
        'entry_date': today,
        'entry_type': 'repair_income',
        'title': 'تسليم صيانة #$receiptNumber ($deviceName)',
        'customer_name': customerName,
        'amount': collectedAmount,
        'cost_amount': partCostPrice,
        'account_id': accountId,
        'inventory_item_id': partInventoryId,
        'quantity': 1,
        'notes': partName != null ? 'قطعة غيار: $partName' : null,
      });

      final acc = await _db
          .from('payment_accounts')
          .select('current_balance')
          .eq('id', accountId)
          .maybeSingle();
      if (acc != null) {
        final cur = (acc['current_balance'] as num?)?.toDouble() ?? 0;
        await _db.from('payment_accounts').update(
            {'current_balance': cur + collectedAmount}).eq('id', accountId);
      }
    }

    if (partInventoryId != null && partInventoryId.isNotEmpty) {
      await _adjustInventoryQty(partInventoryId, -1);
    }
  }
}
