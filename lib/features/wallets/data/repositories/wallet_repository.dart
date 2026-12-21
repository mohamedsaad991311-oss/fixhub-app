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

  Future<WalletLine> addLine({
    required String phoneNumber,
    required String providerName,
    String? displayName,
    required double commissionRate,
    required double dailyLimitMax,
    required double monthlyLimitMax,
  }) async {
    final inserted = await _client
        .from('wallet_lines')
        .insert({
          'phone_number': phoneNumber,
          'provider_name': providerName,
          'display_name': displayName,
          'commission_rate': commissionRate,
          'daily_limit_max': dailyLimitMax,
          'daily_limit_remaining': dailyLimitMax,
          'monthly_limit_max': monthlyLimitMax,
          'monthly_limit_remaining': monthlyLimitMax,
          'is_active': true,
        })
        .select()
        .single();

    return WalletLine.fromMap(inserted);
  }

  Future<void> updateLineSettings({
    required String lineId,
    String? displayName,
    required double commissionRate,
    required double dailyLimitMax,
    required double monthlyLimitMax,
  }) async {
    await _client.from('wallet_lines').update({
      'display_name': displayName,
      'commission_rate': commissionRate,
      'daily_limit_max': dailyLimitMax,
      'monthly_limit_max': monthlyLimitMax,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', lineId);
  }
Future recordTransaction({
required String lineId,
    required String txType,
    required double amount,
    String? notes,
  }) async {
    final result = await _client.rpc(
      'record_wallet_tx',
      params: {
        'p_line_id': lineId,
        'p_tx_type': txType,
        'p_amount': amount,
        'p_notes': notes,
      },
    );

    return Map<String, dynamic>.from(result as Map);
  }
}
