import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/inventory_service.dart';
import '../../data/models/inventory_item.dart';
import '../providers/inventory_list_provider.dart';

class RecycleBinPage extends ConsumerStatefulWidget {
  const RecycleBinPage({super.key});
  @override
  ConsumerState<RecycleBinPage> createState() => _RecycleBinPageState();
}

class _RecycleBinPageState extends ConsumerState<RecycleBinPage> {
  bool _l = true;
  String _f = 'all';
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _l = true);
    final d = await ref.read(inventoryServiceProvider).listDeletedRaw();
    if (mounted) setState(() {
      _items = d;
      _l = false;
    });
  }

  Future<void> _restore(Map<String, dynamic> r) async {
    final err = await ref.read(inventoryServiceProvider).restoreWithError(r['id'].toString()); final ok = err == null; if (!ok && mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $err'), backgroundColor: Colors.red)); }
    if (!mounted) return;
    if (ok) {
      ref.read(inventoryListProvider(r['is_shop_item'] == true).notifier).refresh();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم استرجاع الصنف')));
      _load();
    }
  }

  Future<void> _del(Map<String, dynamic> r) async {
    final ok = await ref.read(inventoryServiceProvider).permanentDelete(r['id'].toString());
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحذف نهائياً')));
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _items.where((e) => _f == 'all' ? true : (_f == 'shop' ? e['category'] != null && e['is_shop_item'] == true : e['is_shop_item'] != true)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('سلة المهملات'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: SegmentedButton<String>(segments: const [ButtonSegment(value: 'all', label: Text('الكل')), ButtonSegment(value: 'repair', label: Text('مخزن الصيانة')), ButtonSegment(value: 'shop', label: Text('مخزن المبيعات'))], selected: {_f}, onSelectionChanged: (s) => setState(() => _f = s.first))),
        Expanded(child: _l ? const Center(child: CircularProgressIndicator()) : list.isEmpty ? const Center(child: Text('سلة المهملات فارغة')) : ListView.builder(padding: const EdgeInsets.all(12), itemCount: list.length, itemBuilder: (c, i) {
          final r = list[i];
          final isShop = r['is_shop_item'] == true;
          final cat = InventoryCategoryX.fromString(r['category']?.toString());
          return Card(child: ListTile(leading: CircleAvatar(child: Icon(cat.icon)), title: Text(r['name']?.toString() ?? ''), subtitle: Text('${isShop ? "مخزن المبيعات" : "مخزن الصيانة"} • ${cat.labelAr} • الكمية: ${r['quantity'] ?? 0}\nالسبب: ${r['delete_reason'] ?? "بدون سبب"}'), isThreeLine: true, trailing: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: const Icon(Icons.restore, color: Colors.green), onPressed: () => _restore(r)), IconButton(icon: const Icon(Icons.delete_forever, color: Colors.red), onPressed: () => _del(r))])));
        })),
      ]),
    );
  }
}
