import 'package:supabase_flutter/supabase_flutter.dart';

class SalesService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<Map<String, dynamic>> createSaleInvoice({
    required String tenantId,
    required List<Map<String, dynamic>> items,
    required double paidAmount,
    String? customerName,
    String? paymentMethod,
    String? address,
    double? totalAmount,
  }) async {
    final calcTotal = items.fold<double>(0.0, (sum, i) => sum + ((i['line_total'] as num?)?.toDouble() ?? 0.0));
    final remaining = (totalAmount ?? calcTotal) - paidAmount;
    final res = await _client.rpc('rpc_create_sale_invoice', params: {
      'p_tenant_id': tenantId,
      'p_items': items,
      'p_paid_amount': paidAmount,
      'p_customer_name': (customerName == null || customerName.trim().isEmpty) ? null : customerName.trim(),
      'p_payment_method': paymentMethod ?? 'cash',
      'p_address': (address == null || address.trim().isEmpty) ? null : address.trim(),
      'p_remaining_amount': remaining > 0 ? remaining : 0.0,
    });
    if (res == null) return <String, dynamic>{};
    if (res is Map) return res.cast<String, dynamic>();
    return {'result': res};
  }
}
