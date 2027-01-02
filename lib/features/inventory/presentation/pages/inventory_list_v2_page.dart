// lib/features/inventory/presentation/pages/inventory_list_v2_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/widgets/takka_hover_card.dart';
import '../../../pos/presentation/pages/pos_screen.dart';
import '../../../suppliers/presentation/pages/suppliers_list_page.dart';
import 'inventory_form_v2_page.dart';

class InventoryListV2Page extends StatefulWidget {
  const InventoryListV2Page({super.key});

  @override
  State<InventoryListV2Page> createState() => _InventoryListV2PageState();
}

class _InventoryListV2PageState extends State<InventoryListV2Page> {
  final _client = Supabase.instance.client;
  final _searchController = TextEditingController();

  List _items = [];
  List _filteredItems = [];
  bool _isLoading = true;
  String _filterType =
      'all'; // all, low_stock, accessory, phone_new, phone_used

  @override
  void initState() {
    super.initState();
    _fetchItems();
    _searchController.addListener(_applyFilter);
  }

  @override
  void dispose() {
    _searchController.removeListener(_applyFilter);
    _searchController.dispose();
    super.dispose();
  }

  bool _isItemLowStock(Map item) {
    final type = (item['item_type'] ?? 'accessory').toString();
    if (type == 'phone_new' || type == 'phone_used') {
      return false;
    }
    final qty = (item['quantity'] as num?)?.toInt() ?? 0;
    final minQty = (item['min_quantity'] as num?)?.toInt() ?? 3;
    return qty <= minQty;
  }

  List get _lowStockItems =>
      _items.where((raw) => _isItemLowStock(raw as Map)).toList();

  Future<void> _fetchItems() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw 'غير مسجل دخول';
      }

      final staff = await _client
          .from('staff')
          .select('tenant_id')
          .eq('user_id', user.id)
          .maybeSingle();
      final tenantId = staff?['tenant_id'];
      if (tenantId == null) {
        throw 'لا يوجد tenant_id';
      }

      final res = await _client
          .from('inventory')
          .select()
          .eq('tenant_id', tenantId)
          .isFilter('deleted_at', null)
          .order('created_at', ascending: false);

      if (!mounted) {
        return;
      }
      setState(() {
        _items = List.from(res as List);
        _applyFilter();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('خطأ: $e')));
    }
  }

  void _applyFilter() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      _filteredItems = _items.where((raw) {
        final item = raw as Map;
        final name = (item['name'] ?? '').toString().toLowerCase();
        final nameAr = (item['name_ar'] ?? '').toString().toLowerCase();
        final barcode = (item['barcode'] ?? '').toString().toLowerCase();
        final imei = (item['imei'] ?? item['serial_number'] ?? '')
            .toString()
            .toLowerCase();
        final matchesSearch = query.isEmpty ||
            name.contains(query) ||
            nameAr.contains(query) ||
            barcode.contains(query) ||
            imei.contains(query);

        final itemType = (item['item_type'] ?? 'accessory').toString();
        final matchesType = _filterType == 'all'
            ? true
            : _filterType == 'low_stock'
                ? _isItemLowStock(item)
                : itemType == _filterType;

        return matchesSearch && matchesType;
      }).toList();
    });
  }

  Future<void> _sendLowStockWhatsApp() async {
    final lows = _lowStockItems;
    if (lows.isEmpty) {
      return;
    }

    final lines = <String>[
      'السلام عليكم، مطلوب طلبية نواقص للمركز:',
      '',
    ];
    for (var i = 0; i < lows.length; i++) {
      final item = lows[i] as Map;
      final name = (item['name_ar'] ?? item['name'] ?? 'صنف').toString();
      final qty = (item['quantity'] as num?)?.toInt() ?? 0;
      lines.add('${i + 1}. $name (المتبقي: $qty)');
    }
    lines.add('');
    lines.add('برجاء تأكيد التوافر والأسعار.');

    final text = Uri.encodeComponent(lines.join('\n'));
    final uri = Uri.parse('https://wa.me/?text=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  IconData _getIconForItem(Map item) {
    if (item['item_type'] == 'phone_new') {
      return Icons.phone_iphone;
    }
    if (item['item_type'] == 'phone_used') {
      return Icons.phone_android;
    }

    final nameAr = (item['name_ar'] ?? item['name'] ?? '').toString();
    final nameEn = (item['name'] ?? '').toString().toLowerCase();
    final cat = (item['category'] ?? '').toString();

    if (cat == 'جراب' ||
        nameAr.contains('جراب') ||
        nameEn.contains('case') ||
        nameEn.contains('cover')) {
      return Icons.phone_iphone;
    }
    if (cat == 'اسكرينة' ||
        nameAr.contains('اسكرين') ||
        nameAr.contains('حماية') ||
        nameEn.contains('screen') ||
        nameEn.contains('glass')) {
      return Icons.screen_lock_portrait;
    }
    if (cat == 'سماعة' ||
        nameAr.contains('سماع') ||
        nameAr.contains('هيدفون') ||
        nameEn.contains('headphone') ||
        nameEn.contains('earphone')) {
      return Icons.headphones;
    }
    if (cat == 'شاحن' ||
        nameAr.contains('شاحن') ||
        nameEn.contains('charger')) {
      return Icons.power;
    }
    if (cat == 'كابل' ||
        nameAr.contains('كابل') ||
        nameAr.contains('سلك') ||
        nameEn.contains('cable')) {
      return Icons.cable;
    }
    if (cat == 'باور بانك' ||
        nameAr.contains('بطاري') ||
        nameAr.contains('باور') ||
        nameEn.contains('power') ||
        nameEn.contains('battery')) {
      return Icons.battery_charging_full;
    }
    return Icons.inventory_2_outlined;
  }

  Future<void> _deleteItem(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذا الصنف؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) {
      return;
    }

    try {
      await _client.from('inventory').update(
          {'deleted_at': DateTime.now().toIso8601String()}).eq('id', id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف الصنف بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
      _fetchItems();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ في الحذف: $e')));
      }
    }
  }

  void _openForm([Map? item]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InventoryFormV2Page(itemToEdit: item)),
    );
    if (result == true) {
      _fetchItems();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lowCount = _lowStockItems.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المخزن والموبايلات والنواقص'),
        actions: [
          IconButton(
            tooltip: 'الموردين وفواتير المشتريات',
            icon: const Icon(Icons.local_shipping_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SuppliersListPage()),
              );
            },
          ),
          IconButton(
            tooltip: 'كاشير المبيعات',
            icon: const Icon(Icons.point_of_sale),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const PosScreen(isShopMode: true)),
              );
            },
          ),
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: _fetchItems,
          ),
        ],
      ),
      body: Column(
        children: [
          // بانر تنبيه النواقص وإرسال طلبية للمورد واتساب
          if (!_isLoading && lowCount > 0)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade700),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: Colors.amber.shade800),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تنبيه: يوجد $lowCount صنف وصل للحد الأدنى أو نفد',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _sendLowStockWhatsApp,
                    icon: const Icon(Icons.send, size: 16),
                    label: const Text('طلبية واتساب'),
                  ),
                ],
              ),
            ),

          // شريط البحث
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'ابحث بالاسم أو الباركود أو IMEI...',
                prefixIcon: const Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
            ),
          ),

          // فلاتر النوع والنواقص
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _buildFilterChip('الكل', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('نواقص ($lowCount)', 'low_stock'),
                const SizedBox(width: 8),
                _buildFilterChip('إكسسوارات وقطع', 'accessory'),
                const SizedBox(width: 8),
                _buildFilterChip('موبايلات جديدة', 'phone_new'),
                const SizedBox(width: 8),
                _buildFilterChip('موبايلات مستعملة', 'phone_used'),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // قائمة الأصناف
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredItems.isEmpty
                    ? const Center(child: Text('لا توجد أصناف مطابقة للبحث'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _filteredItems.length,
                        itemBuilder: (context, i) {
                          final item = _filteredItems[i] as Map;
                          final isPhone = item['item_type'] == 'phone_new' ||
                              item['item_type'] == 'phone_used';
                          final qty = (item['quantity'] as num?)?.toInt() ?? 0;
                          final isLowStock = _isItemLowStock(item);
                          final imei =
                              (item['imei'] ?? item['serial_number'] ?? '')
                                  .toString();
                          final accentColor = isLowStock
                              ? Colors.red
                              : isPhone
                                  ? Colors.blue
                                  : Colors.green;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: TakkaHoverCard(
                              onTap: () => _openForm(item),
                              accentColor: accentColor,
                              radius: 12,
                              padding: EdgeInsets.zero,
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      accentColor.withValues(alpha: 0.15),
                                  child: Icon(
                                    _getIconForItem(item),
                                    color: accentColor,
                                  ),
                                ),
                                title: Text(
                                  (item['name_ar'] ??
                                          item['name'] ??
                                          'بدون اسم')
                                      .toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'بيع: ${item['selling_price']} ج.م | شراء: ${item['cost_price'] ?? 0} ج.م',
                                    ),
                                    Row(
                                      children: [
                                        Text(
                                          isLowStock
                                              ? 'الكمية: $qty (نواقص!)'
                                              : 'الكمية: $qty',
                                          style: TextStyle(
                                            color: isLowStock
                                                ? Colors.red
                                                : Colors.grey,
                                            fontWeight: isLowStock
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                        if (imei.isNotEmpty) ...[
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'IMEI: $imei',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Colors.blueGrey,
                                              ),
                                            ),
                                          ),
                                        ] else if (item['barcode'] != null &&
                                            item['barcode']
                                                .toString()
                                                .isNotEmpty) ...[
                                          const SizedBox(width: 8),
                                          Text(
                                            'باركود: ${item['barcode']}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'تعديل',
                                      icon: const Icon(Icons.edit,
                                          color: Colors.blue),
                                      onPressed: () => _openForm(item),
                                    ),
                                    IconButton(
                                      tooltip: 'حذف',
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () =>
                                          _deleteItem(item['id'].toString()),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('إضافة صنف / شراء موبايل'),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filterType == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() => _filterType = value);
        _applyFilter();
      },
    );
  }
}
