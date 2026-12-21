import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/wallet_line.dart';

class WalletRepository {
  final SupabaseClient _client;

  WalletRepository(this._client);

  Future<List<WalletLine>> getLines() async {
    final data = await _client
        .from('wallet_lines')
        .select()
        .eq('is_active', true)
        .order('provider_name');

    return (data as List)
        .map((e) => WalletLine.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Ø¥Ø¶Ø§ÙØ© Ø®Ø· Ø¬Ø¯ÙŠØ¯ Ù…Ø¹ Ø¥Ø¯Ø®Ø§Ù„ Ø§Ù„Ø±ØµÙŠØ¯ Ø§Ù„Ø§ÙØªØªØ§Ø­ÙŠ ÙˆØ§Ù„Ù…ØªØ¨Ù‚ÙŠ Ù…Ù† Ø§Ù„Ù„ÙŠÙ…Øª Ù„Ø£ÙˆÙ„ Ù…Ø±Ø© ÙÙ‚Ø·
  Future<WalletLine> addLine({
    required String phoneNumber,
    required String providerName,
    String? displayName,
    required double commissionRate,
    double providerFeePercent = 0.5,
    double providerFeeFixed = 0,
    double initialBalance = 0,
    required double dailyLimitMax,
    double? initialDailyRemaining,
    required double monthlyLimitMax,
    double? initialMonthlyRemaining,
  }) async {
    final inserted = await _client
        .from('wallet_lines')
        .insert({
          'phone_number': phoneNumber,
          'provider_name': providerName,
          'display_name': displayName,
          'commission_rate': commissionRate,
          'provider_fee_percent': providerFeePercent,
          'provider_fee_fixed': providerFeeFixed,
          'current_balance': initialBalance,
          'daily_limit_max': dailyLimitMax,
          'daily_limit_remaining': initialDailyRemaining ?? dailyLimitMax,
          'monthly_limit_max': monthlyLimitMax,
          'monthly_limit_remaining': initialMonthlyRemaining ?? monthlyLimitMax,
          'initial_setup_done': true, // ÙŠÙÙ‚ÙÙ„ ÙÙˆØ± Ø£ÙˆÙ„ Ø­ÙØ¸
          'is_active': true,
        })
        .select()
        .single();

    return WalletLine.fromMap(inserted);
  }

  /// ØªØ¹Ø¯ÙŠÙ„ Ø§Ù„Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª Ø§Ù„Ø¹Ø§Ù…Ø© ÙÙ‚Ø· (Ø§Ù„Ø±ØµÙŠØ¯ ÙˆØ§Ù„Ù„ÙŠÙ…Øª Ø§Ù„Ù…ØªØ¨Ù‚ÙŠ Ù„Ø§ ÙŠÙØ¹Ø¯Ù‘Ù„Ø§Ù† Ù‡Ù†Ø§ Ø¥Ø·Ù„Ø§Ù‚Ø§Ù‹)
  Future<void> updateLineSettings({
    required String lineId,
    String? displayName,
    required double commissionRate,
    required double providerFeePercent,
    required double providerFeeFixed,
    required double dailyLimitMax,
    required double monthlyLimitMax,
  }) async {
    await _client.from('wallet_lines').update({
      'display_name': displayName,
      'commission_rate': commissionRate,
      'provider_fee_percent': providerFeePercent,
      'provider_fee_fixed': providerFeeFixed,
      'daily_limit_max': dailyLimitMax,
      'monthly_limit_max': monthlyLimitMax,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', lineId);
  }

  /// Ø­Ø°Ù Ù…Ø­ÙØ¸Ø© Ù†Ù‡Ø§Ø¦ÙŠØ§Ù‹ (ÙŠØ­Ø°Ù Ø¹Ù…Ù„ÙŠØ§ØªÙ‡Ø§ Ø£ÙˆÙ„Ø§Ù‹ Ø«Ù… Ø§Ù„Ø®Ø· Ù†ÙØ³Ù‡)
  Future<void> deleteLine(String lineId) async {
    await _client
        .from('wallet_transactions')
        .delete()
        .eq('line_id', lineId);

    await _client
        .from('wallet_lines')
        .delete()
        .eq('id', lineId);
  }

  /// ØªØ³Ø¬ÙŠÙ„ Ø¹Ù…Ù„ÙŠØ© Ø³Ø­Ø¨ Ø£Ùˆ Ø¥ÙŠØ¯Ø§Ø¹ Ø¹Ø¨Ø± Ø¯Ø§Ù„Ø© record_wallet_tx Ø§Ù„ØµØ§Ø±Ù…Ø©
  Future<Map<String, dynamic>> recordTransaction({
    required String lineId,
    required String txType,
    required double amount,
    double shopCommission = 0,
    double? providerFee,
    String? note,
  }) async {
    final result = await _client.rpc(
      'record_wallet_tx',
      params: {
        'p_line_id': lineId,
        'p_tx_type': txType,
        'p_amount': amount,
        'p_shop_commission': shopCommission,
        'p_provider_fee': providerFee,
        'p_note': note,
      },
    );

    return Map<String, dynamic>.from(result as Map);
  }
}
