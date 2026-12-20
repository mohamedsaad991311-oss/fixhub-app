import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SalesHistoryPage extends StatefulWidget {
  final bool isShopMode;
  const SalesHistoryPage({super.key, this.isShopMode = true});
  @override
  State
<
SalesHistoryPage
>
 createState() => _SalesHistoryPageState();
}
class _SalesHistoryPageState extends State
<
SalesHistoryPage
>
 {
  final _db = Supabase.instance.client;
  final _searchC = TextEditingController();
  bool _loading = true;
  String? _error;
  final List
<
Map
<
String, dynamic
>
>
 _rows = [];
  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _searchC.dispose(); super.dispose(); }
  Future
<
void
>
 _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await _db.from('sales').select().order('created_at', ascending: false).limit(100);
      if (!mounted) return;
      final parsed = (res as List
<
dynamic
>
).map((e) => Map
<
String, dynamic
>
.from(e as Map
<
dynamic, dynamic
>
)).toList();
      setState(() { _rows..clear()..addAll(parsed); _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }
  @override
  Widget build(BuildContext context) {
    final q = _searchC.text.trim().toLowerCase();
    final list = _rows.where((r) => q.isEmpty || r.toString().toLowerCase().contains(q)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('سجل فواتير المبيعات'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(controller: _searchC, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'بحث برقم الفاتورة أو العميل أو المبلغ...', border: OutlineInputBorder()))),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null ? Center(child: Text(_error!)) : list.isEmpty ? const Center(child: Text('لا توجد فواتير مطابقة')) : ListView.separated(itemCount: list.length, separatorBuilder: (_, __) => const Divider(height: 1), itemBuilder: (_, i) { final item = list[i]; final total = item['total_amount'] ?? item['total'] ?? item['amount'] ?? 0; final code = item['invoice_number'] ?? item['id'] ?? '#'; final dt = (item['created_at'] ?? '').toString(); return ListTile(leading: const Icon(Icons.receipt_long, color: Colors.blue), title: Text('فاتورة: $code'), subtitle: Text(dt), trailing: Text('$total', style: const TextStyle(fontWeight: FontWeight.bold))); })),
      ]),
    );
  }
}