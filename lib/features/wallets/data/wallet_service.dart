import 'package:supabase_flutter/supabase_flutter.dart';
import 'wallet_models.dart';

class WalletService {
  final _db = Supabase.instance.client;

  Future<String> _tid() async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('المستخدم غير مسجل الدخول / User not authenticated');
    }

    final metaTid =
        user.userMetadata?['tenant_id'] ?? user.appMetadata['tenant_id'];
    if (metaTid != null && metaTid.toString().isNotEmpty) {
      return metaTid.toString();
    }

    for (final table in ['profiles', 'users']) {
      try {
        final row = await _db
            .from(table)
            .select('tenant_id')
            .eq('id', user.id)
            .maybeSingle();
        if (row != null && row['tenant_id'] != null) {
          return row['tenant_id'].toString();
        }
      } catch (_) {}
    }

    for (final table in ['inventory', 'receipts']) {
      try {
        final row =
            await _db.from(table).select('tenant_id').limit(1).maybeSingle();
        if (row != null && row['tenant_id'] != null) {
          return row['tenant_id'].toString();
        }
      } catch (_) {}
    }

    return user.id;
  }

  String _todayStr() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String _monthStartStr() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
  }

  Future<List<WalletAccount>> getAccounts() async {
    final tid = await _tid();
    final today = _todayStr();
    final monthStart = _monthStartStr();

    final res = await _db
        .from('payment_accounts')
        .select()
        .eq('tenant_id', tid)
        .order('created_at');

    final rows =
        (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final updatedRows = [];

    for (final r in rows) {
      final lastDaily = r['last_daily_reset']?.toString().split('T').first;
      final lastMonthly = r['last_monthly_reset']?.toString().split('T').first;
      final updates = <String, dynamic>{};

      if (lastDaily != null && lastDaily != today) {
        updates['daily_in_used'] = 0;
        updates['daily_out_used'] = 0;
        updates['last_daily_reset'] = today;
      }
      if (lastMonthly != null && lastMonthly != monthStart) {
        updates['monthly_in_used'] = 0;
        updates['monthly_out_used'] = 0;
        updates['last_monthly_reset'] = monthStart;
      }

      if (updates.isNotEmpty) {
        try {
          await _db.from('payment_accounts').update(updates).eq('id', r['id']);
          updatedRows.add({...r, ...updates});
        } catch (_) {
          updatedRows.add(r);
        }
      } else {
        updatedRows.add(r);
      }
    }

    return updatedRows.map((e) => WalletAccount.fromJson(e)).toList();
  }

  Future<List<WalletTransactionItem>> getRecentTransactions({
    int limit = 50,
  }) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) return [];

    final res = await _db
        .from('wallet_transactions')
        .select()
        .eq('owner_id', userId)
        .order('created_at', ascending: false)
        .limit(limit);
    return (res as List)
        .map((e) => WalletTransactionItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> createAccount({
    required String name,
    required String provider,
    String? accountNumber,
    String? ownerName,
    double initialBalance = 0,
    double dailyInLimit = 60000,
    double dailyOutLimit = 60000,
    double monthlyInLimit = 200000,
    double monthlyOutLimit = 200000,
    double defaultCommissionPct = 1.0,
    double minCommission = 5.0,
    String colorHex = '#D32F2F',
  }) async {
    final tid = await _tid();
    final isInsta = provider == 'instapay';
    final accType = isInsta
        ? 'instapay'
        : (provider == 'fawry_pos' ? 'pos_machine' : 'wallet');

    await _db.from('payment_accounts').insert({
      'tenant_id': tid,
      'name': name,
      'account_type': accType,
      'provider': provider,
      'account_number': accountNumber,
      'owner_name': ownerName,
      'current_balance': initialBalance,
      'daily_in_limit': isInsta ? 0 : dailyInLimit,
      'daily_out_limit': isInsta ? 0 : dailyOutLimit,
      'monthly_in_limit': isInsta ? 0 : monthlyInLimit,
      'monthly_out_limit': isInsta ? 0 : monthlyOutLimit,
      'daily_in_used': 0,
      'daily_out_used': 0,
      'monthly_in_used': 0,
      'monthly_out_used': 0,
      'default_commission_pct': defaultCommissionPct,
      'min_commission': minCommission,
      'color_hex': colorHex,
      'is_active': true,
      'last_daily_reset': _todayStr(),
      'last_monthly_reset': _monthStartStr(),
    });
  }

  Future<void> recordTransaction({
    required String accountId,
    String? cashAccountId,
    required String txType,
    required double amount,
    double providerFee = 0,
    double shopCommission = 0,
    String feePayer = 'customer',
    String? clientPhone,
    String? referenceNo,
    String? notes,
  }) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('المستخدم غير مسجل الدخول / User not authenticated');
    }

    final extraNotes = [
      if (notes != null && notes.trim().isNotEmpty) notes.trim(),
      if (clientPhone != null && clientPhone.trim().isNotEmpty)
        'رقم: ${clientPhone.trim()}',
      if (referenceNo != null && referenceNo.trim().isNotEmpty)
        'مرجع: ${referenceNo.trim()}',
    ].join(' | ');

    // 1. تسجيل العملية في جدول wallet_transactions
    await _db.from('wallet_transactions').insert({
      'line_id': accountId,
      'owner_id': userId,
      'tx_type': txType,
      'amount': amount,
      'commission': shopCommission,
      'notes': extraNotes.isEmpty ? null : extraNotes,
    });

    // 2. تحديث رصيد المحفظة والليميت اليومي والشهري أوتوماتيك
    final accRow = await _db
        .from('payment_accounts')
        .select(
            'provider, current_balance, daily_in_used, daily_out_used, monthly_in_used, monthly_out_used')
        .eq('id', accountId)
        .single();

    final isInsta = accRow['provider'] == 'instapay';
    double numVal(String k) => (accRow[k] as num?)?.toDouble() ?? 0;

    double newBalance = numVal('current_balance');
    double newDailyIn = numVal('daily_in_used');
    double newDailyOut = numVal('daily_out_used');
    double newMonthlyIn = numVal('monthly_in_used');
    double newMonthlyOut = numVal('monthly_out_used');

    if (txType == 'transfer_out') {
      // سحب (العميل يحوّلك وتديله كاش): الرصيد بيزيد + ويُستهلك من الليميت اليومي والشهري
      newBalance += amount;
      if (!isInsta) {
        newDailyOut += amount;
        newMonthlyOut += amount;
      }
    } else if (txType == 'cash_in') {
      // إيداع (العميل يديك كاش وتحوّله): الرصيد بيقل - ويُستهلك من الليميت اليومي والشهري
      newBalance -= (amount + providerFee);
      if (!isInsta) {
        newDailyOut += amount;
        newMonthlyOut += amount;
      }
    } else if (txType == 'topup') {
      // تغذية: الرصيد بيزيد فقط بدون المساس بالليميت
      newBalance += amount;
    }

    await _db.from('payment_accounts').update({
      'current_balance': newBalance,
      'daily_in_used': newDailyIn,
      'daily_out_used': newDailyOut,
      'monthly_in_used': newMonthlyIn,
      'monthly_out_used': newMonthlyOut,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', accountId);
  }

  Future<void> reconcileAccount({
    required String accountId,
    required double systemBalance,
    required double actualBalance,
    String? notes,
  }) async {
    final tid = await _tid();
    await _db.from('wallet_reconciliations').insert({
      'tenant_id': tid,
      'account_id': accountId,
      'system_balance': systemBalance,
      'actual_balance': actualBalance,
      'notes': notes,
      'created_by': _db.auth.currentUser?.id,
    });
    await _db.from('payment_accounts').update({
      'current_balance': actualBalance,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', accountId);
  }

  Future<void> updateAccount({
    required String id,
    required String name,
    String? accountNumber,
    String? ownerName,
  }) async {
    await _db.from('payment_accounts').update({
      'name': name,
      'account_number': accountNumber,
      'owner_name': ownerName,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> deleteAccount(String id) async {
    await _db.from('payment_accounts').delete().eq('id', id);
  }

  Future<void> deleteTransaction(String txId) async {
    await _db.from('wallet_transactions').delete().eq('id', txId);
  }
}
