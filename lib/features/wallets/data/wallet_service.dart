import 'package:supabase_flutter/supabase_flutter.dart';
import 'wallet_models.dart';

class WalletService {
  final _db = Supabase.instance.client;

  Future<String> _tid() async {
    final uid = _db.auth.currentUser?.id;
    try { final acc = await _db.from('payment_accounts').select('tenant_id').order('created_at', ascending: false).limit(1).maybeSingle(); if (acc != null && acc['tenant_id'] != null) return acc['tenant_id'].toString(); } catch (_) {}
    try {
      final inv = await _db
          .from('inventory')
          .select('tenant_id')
          .limit(1)
          .maybeSingle();
      if (inv != null && inv['tenant_id'] != null)
        return inv['tenant_id'].toString();
    } catch (_) {}
    try {
      final rec =
          await _db.from('receipts').select('tenant_id').limit(1).maybeSingle();
      if (rec != null && rec['tenant_id'] != null)
        return rec['tenant_id'].toString();
    } catch (_) {}
    return uid ?? '00000000-0000-0000-0000-000000000000';
  }

  Future<List<WalletAccount>> getAccounts() async {
    final tid = await _tid();
    final res = await _db
        .from('payment_accounts')
        .select()
        .eq('tenant_id', tid)
        .order('created_at');
    return (res as List)
        .map((e) => WalletAccount.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<WalletTransactionItem>> getRecentTransactions(
      {int limit = 50}) async {
    final tid = await _tid();
    final res = await _db
        .from('wallet_transactions')
        .select()
        .eq('tenant_id', tid)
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
    final accType = provider == 'instapay'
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
      'daily_in_limit': dailyInLimit,
      'daily_out_limit': dailyOutLimit,
      'monthly_in_limit': monthlyInLimit,
      'monthly_out_limit': monthlyOutLimit,
      'monthly_limit': monthlyOutLimit,
      'default_commission_pct': defaultCommissionPct,
      'min_commission': minCommission,
      'color_hex': colorHex,
      'is_active': true,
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
    final tid = await _tid();
    double nw = 0, nc = 0;
    if (txType == 'transfer_out') {
      nw = -(amount + providerFee);
      nc = feePayer == 'customer' ? (amount + shopCommission) : amount;
    } else if (txType == 'cash_in') {
      nw = amount;
      nc = -(amount - shopCommission);
    } else if (txType == 'topup') {
      nw = amount;
      nc = -amount;
    } else {
      nw = amount;
      nc = 0;
    }
    await _db.from('wallet_transactions').insert({
      'tenant_id': tid,
      'account_id': accountId,
      'cash_account_id': cashAccountId,
      'tx_type': txType,
      'amount': amount,
      'provider_fee': providerFee,
      'shop_commission': shopCommission,
      'fee_payer': feePayer,
      'net_wallet_impact': nw,
      'net_cash_impact': nc,
      'client_phone': clientPhone,
      'reference_no': referenceNo,
      'notes': notes,
      'status': 'success',
      'created_by': _db.auth.currentUser?.id,
    });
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
