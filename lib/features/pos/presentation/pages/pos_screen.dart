// lib/features/pos/presentation/pages/pos_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/l10n/tr.dart';
import '../../data/models/cart_item.dart';
import '../../data/services/sales_service.dart';
import '../../data/services/receipt_service.dart';
import '../../../inventory/presentation/pages/inventory_list_page.dart';

enum PosViewMode { gridLarge, gridCompact, list }

class PosScreen extends StatefulWidget {
  final bool isShopMode;
  const PosScreen({super.key, this.isShopMode = true});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final _sales = SalesService();
  final _searchController = TextEditingController();

  // ─── حقول الدفع السريع والتفاصيل الإضافية (البند 14) ───
  String _selectedPaymentMethod = 'نقدي';
  bool _showExtraDetails = false;
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _paidAmountController = TextEditingController();

  final List<CartItem> _cart = [];
  final Map<String, int> _availableQtyById = {};
  final Map<String, Map<String, dynamic>> _productById = {};
  final _products = <Map<String, dynamic>>[];
  var _filteredProducts = <Map<String, dynamic>>[];
  PosViewMode _viewMode = PosViewMode.list;
  bool _loading = true;
  bool _processing = false;
  String? _error;
  String? _tenantId;

  String _shopName = 'TAKKA';
  String _shopPhone = '';
  String _shopAddress = '';

  Map<String, dynamic>? _lastPrintedInvoice;

  @override
  void initState() {
    super.initState();
    _bootstrap();
    _searchController.addListener(_filterProducts);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterProducts);
    _searchController.dispose();
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _addressController.dispose();
    _paidAmountController.dispose();
    super.dispose();
  }

  String _paymentLabel(BuildContext context, String method) {
    switch (method) {
      case 'نقدي':
        return tr(context, 'نقدي', 'Cash');
      case 'فودافون كاش':
        return tr(context, 'فودافون كاش', 'Vodafone Cash');
      case 'إنستاباي':
        return tr(context, 'إنستاباي', 'InstaPay');
      case 'آجل':
        return tr(context, 'آجل', 'Credit / Deferred');
      default:
        return method;
    }
  }

  Future<void> _bootstrap() async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        throw 'المستخدم غير مسجل دخول';
      }

      final staff = await client
          .from('staff')
          .select('tenant_id')
          .eq('user_id', user.id)
          .maybeSingle();

      _tenantId = staff?['tenant_id'] as String?;
      if (_tenantId == null || _tenantId!.trim().isEmpty) {
        throw 'لم يتم العثور على tenant_id لهذا المستخدم';
      }

      final tenant = await client
          .from('tenants')
          .select('name, phone, address')
          .eq('id', _tenantId!)
          .maybeSingle();

      if (tenant != null) {
        final fetchedName = (tenant['name'] as String?)?.trim() ?? '';
        final fetchedPhone = (tenant['phone'] as String?)?.trim() ?? '';
        final fetchedAddr = (tenant['address'] as String?)?.trim() ?? '';
        _shopName = fetchedName.isNotEmpty ? fetchedName : 'TAKKA';
        _shopPhone = fetchedPhone;
        _shopAddress = fetchedAddr;
      }

      final inv = await client
          .from('inventory')
          .select(
              'id, name, name_ar, selling_price, quantity, barcode, imei, serial_number, category, item_type')
          .eq('tenant_id', _tenantId!)
          .eq('is_shop_item', widget.isShopMode)
          .isFilter('deleted_at', null)
          .limit(300);

      _products.clear();
      _availableQtyById.clear();
      _productById.clear();

      for (final row in (inv as List)) {
        final id = row['id'].toString();
        final qty = (row['quantity'] as num?)?.toInt() ?? 0;
        final imei =
            (row['imei'] ?? row['serial_number'] ?? '').toString().trim();
        final itemMap = <String, dynamic>{
          'id': id,
          'name': row['name_ar'] ?? row['name'] ?? 'بدون اسم',
          'name_en': row['name'] ?? '',
          'price': (row['selling_price'] as num?)?.toDouble() ?? 0.0,
          'qty': qty,
          'barcode': row['barcode'] ?? '',
          'imei': imei,
          'category': row['category'] ?? '',
          'item_type': row['item_type'] ?? 'accessory',
        };
        _availableQtyById[id] = qty;
        _productById[id] = itemMap;
        _products.add(itemMap);
      }

      _filterProducts();
      if (!mounted) return;
      setState(() {
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _filterProducts() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = List.from(_products);
        return;
      }
      _filteredProducts = _products.where((p) {
        final nameAr = p['name'].toString().toLowerCase();
        final nameEn = p['name_en'].toString().toLowerCase();
        final barcode = p['barcode'].toString().toLowerCase();
        final imei = p['imei'].toString().toLowerCase();
        return nameAr.contains(query) ||
            nameEn.contains(query) ||
            barcode.contains(query) ||
            imei.contains(query);
      }).toList();
    });
  }

  IconData _getIconForProduct(Map<String, dynamic> p) {
    if (p['item_type'] == 'phone_new') return Icons.phone_iphone;
    if (p['item_type'] == 'phone_used') return Icons.phone_android;

    final nameAr = (p['name'] ?? '').toString();
    final nameEn = (p['name_en'] ?? '').toString().toLowerCase();
    final cat = (p['category'] ?? '').toString();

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

  void _addToCart(Map<String, dynamic> p) {
    final productId = p['id'].toString();
    final maxQty = _availableQtyById[productId] ?? ((p['qty'] as int?) ?? 0);
    if (maxQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(context, 'الكمية غير متوفرة في المخزون', 'Out of stock')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final idx = _cart.indexWhere((c) => c.productId == productId);
    final currentQty = idx >= 0 ? _cart[idx].qty : 0;
    if (currentQty >= maxQty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(
            context,
            'الحد الأقصى المتاح في المخزون هو $maxQty',
            'Maximum available stock is $maxQty',
          )),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      if (idx >= 0) {
        _cart[idx].qty++;
      } else {
        _cart.add(
          CartItem(
            productId: productId,
            name: p['name'].toString(),
            price: ((p['price'] as num?)?.toDouble() ?? 0.0),
          ),
        );
      }
    });
  }

  void _increaseCartQty(int index) {
    if (index < 0 || index >= _cart.length) return;

    final item = _cart[index];
    final maxQty = _availableQtyById[item.productId] ?? 0;
    if (item.qty >= maxQty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(
            context,
            'الحد الأقصى المتاح في المخزون هو $maxQty',
            'Maximum available stock is $maxQty',
          )),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => item.qty++);
  }

  void _removeFromCart(int index) {
    setState(() {
      final item = _cart[index];
      if (item.qty > 1) {
        item.qty--;
      } else {
        _cart.removeAt(index);
      }
    });
  }

  double get _total => _cart.fold(0.0, (a, b) => a + b.total);

  Future<void> _reprintLastInvoice() async {
    final inv = _lastPrintedInvoice;
    if (inv == null) return;
    await ReceiptService.printReceipt(
      shopName: _shopName,
      shopPhone: _shopPhone,
      shopAddress: _shopAddress,
      items: (inv['items'] as List).cast<Map<String, dynamic>>(),
      totalAmount: (inv['totalAmount'] as num).toDouble(),
      paymentMethod: inv['paymentMethod'] as String,
      customerName: inv['customerName'] as String?,
      customerPhone: inv['customerPhone'] as String?,
      address: inv['address'] as String?,
      paidAmount: (inv['paidAmount'] as num).toDouble(),
      invoiceId: inv['invoiceId'] as String?,
    );
  }

  /// إتمام البيع الفوري باستخدام طريقة الدفع السريعة والتفاصيل الاختيارية
  Future<void> _quickCheckout() async {
    if (_cart.isEmpty || _tenantId == null || _processing) return;

    final customerName = _customerNameController.text.trim();
    final customerPhone = _customerPhoneController.text.trim();
    final address = _addressController.text.trim();
    final parsedPaid = double.tryParse(_paidAmountController.text.trim());
    final paidAmount =
        (_showExtraDetails && parsedPaid != null) ? parsedPaid : _total;

    await _checkout(
      paymentMethod: _selectedPaymentMethod,
      customerName: customerName,
      customerPhone: customerPhone,
      address: address,
      paidAmount: paidAmount,
    );
  }

  Future<void> _checkout({
    required String paymentMethod,
    required String customerName,
    required String customerPhone,
    required String address,
    required double paidAmount,
  }) async {
    if (_cart.isEmpty || _tenantId == null) {
      return;
    }

    setState(() => _processing = true);
    try {
      for (final c in _cart) {
        final available = _availableQtyById[c.productId];
        if (available == null || c.qty > available) {
          throw Exception(tr(context, 'الكمية المطلوبة غير متوفرة في المخزون', 'Requested quantity is out of stock'));
        }
      }

      final items = _cart.map((c) {
        final prod = _productById[c.productId];
        final itemType = (prod?['item_type'] ?? 'accessory').toString();
        final imei = (prod?['imei'] ?? '').toString();
        return {
          'product_id': c.productId,
          'name': c.name,
          'item_type': itemType,
          if (imei.isNotEmpty) 'imei': imei,
          'is_shop_item': widget.isShopMode,
          'quantity': c.qty,
          'unit_price': c.price,
          'line_total': c.total,
        };
      }).toList();

      final saleRes = await _sales.createSaleInvoice(
        tenantId: _tenantId!,
        items: items,
        paidAmount: paidAmount,
        customerName: customerName.isEmpty ? null : customerName,
        paymentMethod: paymentMethod,
        address: address,
        totalAmount: _total,
      );

      if (!mounted) return;

      final invoiceNumber = (saleRes['invoice_number'] ??
              saleRes['receipt_number'] ??
              saleRes['id'] ??
              '')
          .toString();

      final receiptItems = _cart.map((c) {
        final prod = _productById[c.productId];
        final imei = (prod?['imei'] ?? '').toString();
        return {
          'name': c.name,
          'imei': imei,
          'qty': c.qty,
          'price': c.price,
          'total': c.total,
        };
      }).toList();

      _lastPrintedInvoice = {
        'items': receiptItems,
        'totalAmount': _total,
        'paymentMethod': paymentMethod,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'address': address,
        'paidAmount': paidAmount,
        'invoiceId': invoiceNumber,
      };

      try {
        await ReceiptService.printReceipt(
          shopName: _shopName,
          shopPhone: _shopPhone,
          shopAddress: _shopAddress,
          items: receiptItems,
          totalAmount: _total,
          paymentMethod: paymentMethod,
          customerName: customerName,
          customerPhone: customerPhone,
          address: address,
          paidAmount: paidAmount,
          invoiceId: invoiceNumber,
        );
      } catch (printError) {
        debugPrint('فشل الطباعة: $printError');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(
            context,
            'تم إتمام البيع وطباعة الفاتورة بنجاح',
            'Sale completed & receipt printed successfully',
          )),
          backgroundColor: const Color(0xFF10B981),
        ),
      );

      setState(() {
        _cart.clear();
        _customerNameController.clear();
        _customerPhoneController.clear();
        _addressController.clear();
        _paidAmountController.clear();
        _selectedPaymentMethod = 'نقدي';
        _showExtraDetails = false;
        _processing = false;
      });
      await _bootstrap();
    } catch (e) {
      if (!mounted) return;
      setState(() => _processing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(context, 'خطأ في البيع: $e', 'Sale error: $e')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr(context, 'نقطة البيع', 'Point of Sale'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ),
      );
    }

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isShopMode
              ? tr(context, 'كاشير المبيعات', 'Sales POS')
              : tr(context, 'كاشير الصيانة', 'Repair POS'),
        ),
        actions: [
          PopupMenuButton<PosViewMode>(
            icon: Icon(
              _viewMode == PosViewMode.list
                  ? Icons.view_list
                  : (_viewMode == PosViewMode.gridCompact
                      ? Icons.apps
                      : Icons.grid_view),
            ),
            tooltip: tr(context, 'تغيير شكل العرض', 'Change view mode'),
            onSelected: (mode) => setState(() => _viewMode = mode),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: PosViewMode.list,
                child: Row(
                  children: [
                    Icon(Icons.view_list,
                        color: _viewMode == PosViewMode.list
                            ? theme.colorScheme.primary
                            : null),
                    const SizedBox(width: 10),
                    Text(tr(context, 'قائمة سريعة (سطور)', 'Quick List (Rows)')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: PosViewMode.gridCompact,
                child: Row(
                  children: [
                    Icon(Icons.apps,
                        color: _viewMode == PosViewMode.gridCompact
                            ? theme.colorScheme.primary
                            : null),
                    const SizedBox(width: 10),
                    Text(tr(context, 'مربعات صغيرة', 'Compact Grid')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: PosViewMode.gridLarge,
                child: Row(
                  children: [
                    Icon(Icons.grid_view,
                        color: _viewMode == PosViewMode.gridLarge
                            ? theme.colorScheme.primary
                            : null),
                    const SizedBox(width: 10),
                    Text(tr(context, 'مربعات كبيرة', 'Large Grid')),
                  ],
                ),
              ),
            ],
          ),
          if (_lastPrintedInvoice != null)
            IconButton(
              icon: const Icon(Icons.print_outlined),
              tooltip: tr(context, 'إعادة طباعة آخر فاتورة 80mm', 'Reprint last 80mm receipt'),
              onPressed: _reprintLastInvoice,
            ),
          IconButton(
            icon: const Icon(Icons.inventory, color: Colors.blue),
            tooltip: tr(context, 'إدارة المخزون', 'Manage inventory'),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      InventoryListPage(isShopMode: widget.isShopMode),
                ),
              );
              if (!mounted) return;
              setState(() {
                _loading = true;
                _products.clear();
              });
              await _bootstrap();
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: tr(context, 'تحديث', 'Refresh'),
            onPressed: () {
              setState(() {
                _loading = true;
                _products.clear();
              });
              _bootstrap();
            },
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 750;
          final productsSection = _buildProductsSection(theme);
          final cartSection = _buildCartSection(
            theme,
            width: isWide ? 360 : double.infinity,
          );

          if (isWide) {
            return Row(
              children: [
                Expanded(flex: 2, child: productsSection),
                cartSection,
              ],
            );
          }

          return Column(
            children: [
              Expanded(flex: 3, child: productsSection),
              const Divider(height: 1),
              Expanded(flex: 2, child: cartSection),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProductsSection(ThemeData theme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: tr(
                      context,
                      'ابحث بالاسم أو الباركود أو IMEI...',
                      'Search by name, barcode or IMEI...',
                    ),
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerHighest,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SegmentedButton<PosViewMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: PosViewMode.list,
                    icon: const Icon(Icons.view_list, size: 18),
                    tooltip: tr(context, 'قائمة', 'List'),
                  ),
                  ButtonSegment(
                    value: PosViewMode.gridCompact,
                    icon: const Icon(Icons.apps, size: 18),
                    tooltip: tr(context, 'مربعات صغيرة', 'Compact Grid'),
                  ),
                  ButtonSegment(
                    value: PosViewMode.gridLarge,
                    icon: const Icon(Icons.grid_view, size: 18),
                    tooltip: tr(context, 'مربعات كبيرة', 'Large Grid'),
                  ),
                ],
                selected: {_viewMode},
                onSelectionChanged: (s) => setState(() => _viewMode = s.first),
              ),
            ],
          ),
        ),
        Expanded(
          child: _filteredProducts.isEmpty
              ? Center(
                  child: Text(
                    tr(context, 'لا توجد منتجات مطابقة', 'No matching products'),
                  ),
                )
              : _viewMode == PosViewMode.list
                  ? _buildProductsListView(theme)
                  : _buildProductsGridView(
                      theme,
                      compact: _viewMode == PosViewMode.gridCompact,
                    ),
        ),
      ],
    );
  }

  Widget _buildProductsListView(ThemeData theme) {
    final currency = tr(context, 'ج.م', 'EGP');
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      itemCount: _filteredProducts.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final p = _filteredProducts[i];
        final imei = (p['imei'] ?? '').toString();
        final qty = (p['qty'] as int?) ?? 0;
        final outOfStock = qty <= 0;

        return ListTile(
          onTap: outOfStock ? null : () => _addToCart(p),
          dense: true,
          leading: CircleAvatar(
            backgroundColor: outOfStock
                ? Colors.grey.withValues(alpha: 0.2)
                : theme.colorScheme.primaryContainer,
            child: Icon(
              _getIconForProduct(p),
              size: 20,
              color: outOfStock ? Colors.grey : theme.colorScheme.primary,
            ),
          ),
          title: Text(
            p['name'].toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          subtitle: Text(
            imei.isNotEmpty
                ? 'IMEI: $imei • ${tr(context, 'متاح: $qty', 'Available: $qty')}'
                : tr(context, 'متاح في المخزن: $qty', 'In stock: $qty'),
            style: TextStyle(
              fontSize: 12,
              color: outOfStock
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(p['price'] as num).toStringAsFixed(0)} $currency',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: outOfStock ? null : () => _addToCart(p),
                icon: const Icon(Icons.add, size: 18),
                tooltip: tr(context, 'إضافة للسلة', 'Add to cart'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductsGridView(ThemeData theme, {required bool compact}) {
    final currency = tr(context, 'ج.م', 'EGP');
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: compact ? 145 : 210,
        mainAxisSpacing: compact ? 6 : 10,
        crossAxisSpacing: compact ? 6 : 10,
        childAspectRatio: compact ? 1.15 : 1.05,
      ),
      itemCount: _filteredProducts.length,
      itemBuilder: (context, i) {
        final p = _filteredProducts[i];
        final imei = (p['imei'] ?? '').toString();
        final qty = (p['qty'] as int?) ?? 0;
        return InkWell(
          onTap: () => _addToCart(p),
          borderRadius: BorderRadius.circular(12),
          child: Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(compact ? 6.0 : 8.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _getIconForProduct(p),
                    size: compact ? 22 : 32,
                    color: theme.colorScheme.primary,
                  ),
                  SizedBox(height: compact ? 4 : 6),
                  Text(
                    p['name'].toString(),
                    textAlign: TextAlign.center,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: compact ? 12 : 13,
                    ),
                  ),
                  if (!compact && imei.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'IMEI: $imei',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.colorScheme.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${(p['price'] as num).toStringAsFixed(0)} $currency',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 12 : 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr(context, 'متاح: $qty', 'Available: $qty'),
                    style: TextStyle(
                      fontSize: compact ? 10 : 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCartSection(ThemeData theme, {required double width}) {
    final currency = tr(context, 'ج.م', 'EGP');
    const paymentMethods = ['نقدي', 'فودافون كاش', 'إنستاباي', 'آجل'];

    return Container(
      width: width,
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Text(
              tr(context, 'سلة المشتريات', 'Shopping Cart'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _cart.isEmpty
                ? Center(child: Text(tr(context, 'السلة فارغة', 'Cart is empty')))
                : ListView.separated(
                    itemCount: _cart.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final c = _cart[i];
                      return ListTile(
                        dense: true,
                        title: Text(
                          c.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                            '${c.price.toStringAsFixed(0)} $currency × ${c.qty}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: tr(context, 'تقليل الكمية', 'Decrease quantity'),
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed:
                                  _processing ? null : () => _removeFromCart(i),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                '${c.qty}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            IconButton(
                              tooltip: tr(context, 'زيادة الكمية', 'Increase quantity'),
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: _processing
                                  ? null
                                  : () => _increaseCartQty(i),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ─── اختيار سريع لطريقة الدفع بضغطة واحدة ───
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: paymentMethods.map((method) {
                    final selected = _selectedPaymentMethod == method;
                    return ChoiceChip(
                      label: Text(
                        _paymentLabel(context, method),
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: selected,
                      visualDensity: VisualDensity.compact,
                      onSelected: _processing
                          ? null
                          : (_) =>
                              setState(() => _selectedPaymentMethod = method),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),

                // ─── زر إظهار/إخفاء التفاصيل الإضافية الاختيارية ───
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _processing
                        ? null
                        : () {
                            setState(() {
                              _showExtraDetails = !_showExtraDetails;
                              if (_showExtraDetails &&
                                  _paidAmountController.text.isEmpty) {
                                _paidAmountController.text =
                                    _total.toStringAsFixed(0);
                              }
                            });
                          },
                    icon: Icon(
                      _showExtraDetails
                          ? Icons.expand_less
                          : Icons.add_circle_outline,
                      size: 18,
                    ),
                    label: Text(
                      _showExtraDetails
                          ? tr(context, 'إخفاء التفاصيل الإضافية', 'Hide extra details')
                          : tr(context, '+ تفاصيل إضافية / عميل', '+ Extra details / customer'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),

                if (_showExtraDetails) ...[
                  const SizedBox(height: 6),
                  TextField(
                    controller: _customerNameController,
                    decoration: InputDecoration(
                      labelText: tr(context, 'اسم العميل (اختياري)', 'Customer name (optional)'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _customerPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: tr(context, 'رقم تليفون العميل (اختياري)', 'Customer phone (optional)'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _addressController,
                    decoration: InputDecoration(
                      labelText: tr(context, 'العنوان / ملاحظات الضمان (اختياري)', 'Address / warranty notes (optional)'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _paidAmountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: tr(context, 'المبلغ المدفوع', 'Paid amount'),
                      suffixText: currency,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tr(context, 'الإجمالي', 'Total'),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${_total.toStringAsFixed(0)} $currency',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed:
                        _cart.isEmpty || _processing ? null : _quickCheckout,
                    icon: _processing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.print_outlined),
                    label: Text(
                      _processing
                          ? tr(context, 'جاري الحفظ والطباعة...', 'Saving & printing...')
                          : tr(context, 'إتمام البيع وطباعة 80mm', 'Complete sale & print 80mm'),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

