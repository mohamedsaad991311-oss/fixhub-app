// lib/features/inventory/presentation/pages/inventory_form_v2_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../pos/data/services/receipt_service.dart';

class InventoryFormV2Page extends StatefulWidget {
  final Map? itemToEdit;
  final bool defaultIsShopItem;
  const InventoryFormV2Page({
    super.key,
    this.itemToEdit,
    this.defaultIsShopItem = true,
  });

  @override
  State<InventoryFormV2Page> createState() => _InventoryFormV2PageState();
}

class _InventoryFormV2PageState extends State<InventoryFormV2Page> {
  final _formKey = GlobalKey<FormState>();
  final _client = Supabase.instance.client;

  final _nameController = TextEditingController();
  final _nameArController = TextEditingController();
  final _brandController = TextEditingController();
  final _supplierController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _modelController = TextEditingController();
  final _serialController = TextEditingController();
  final _batteryHealthController = TextEditingController();
  final _accessoriesController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _sellPriceController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _notesController = TextEditingController();

  // بيانات البائع (للموبايل المستعمل)
  final _sellerNameController = TextEditingController();
  final _sellerPhoneController = TextEditingController();
  final _sellerNationalIdController = TextEditingController();

  String _itemType = 'accessory'; // accessory | phone_new | phone_used
  String? _selectedCategory;
  String _condition = 'كسر زيرو / ممتاز';
  bool _isShopItem = true;
  bool _isLoading = false;
  bool _printContractOnSave = true;

  static const List<String> _knownBrands = [
    'Apple',
    'Samsung',
    'Xiaomi',
    'Redmi',
    'POCO',
    'Oppo',
    'Realme',
    'Vivo',
    'Huawei',
    'Honor',
    'Infinix',
    'Tecno',
    'itel',
    'Nokia',
    'Motorola',
    'OnePlus',
    'Google',
    'Sony',
    'Lenovo',
    'ZTE',
    'Nothing',
    'Anker',
    'Baseus',
    'Oraimo',
    'Ugreen',
    'JBL',
  ];

  List<String> _supplierOptions = [];

  @override
  void initState() {
    super.initState();
    _isShopItem = widget.defaultIsShopItem;
    if (widget.itemToEdit != null) {
      _loadItemData();
    }
    _loadSupplierSuggestions();
  }

  Future<void> _loadSupplierSuggestions() async {
    try {
      final rows = await _client
          .from('inventory')
          .select('supplier')
          .not('supplier', 'is', null)
          .limit(200);
      final set = <String>{};
      for (final r in rows) {
        final s = (r['supplier'] ?? '').toString().trim();
        if (s.isNotEmpty) set.add(s);
      }
      if (mounted) {
        setState(() => _supplierOptions = set.toList()..sort());
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameArController.dispose();
    _brandController.dispose();
    _supplierController.dispose();
    _barcodeController.dispose();
    _modelController.dispose();
    _serialController.dispose();
    _batteryHealthController.dispose();
    _accessoriesController.dispose();
    _costPriceController.dispose();
    _sellPriceController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    _sellerNameController.dispose();
    _sellerPhoneController.dispose();
    _sellerNationalIdController.dispose();
    super.dispose();
  }

  void _loadItemData() {
    final item = widget.itemToEdit!;
    _nameController.text = (item['name'] ?? '').toString();
    _nameArController.text = (item['name_ar'] ?? '').toString();
    _brandController.text = (item['brand'] ?? '').toString();
    _supplierController.text = (item['supplier'] ?? '').toString();
    _barcodeController.text = (item['barcode'] ?? '').toString();
    _modelController.text = (item['model'] ?? '').toString();
    _serialController.text =
        (item['imei'] ?? item['serial_number'] ?? '').toString();
    _costPriceController.text = (item['cost_price'] ?? 0).toString();
    _sellPriceController.text = (item['selling_price'] ?? 0).toString();
    _quantityController.text = (item['quantity'] ?? 1).toString();
    _notesController.text = (item['notes'] ?? '').toString();
    _itemType = (item['item_type'] ?? 'accessory').toString();
    _condition = (item['condition'] ?? 'كسر زيرو / ممتاز').toString();
    _selectedCategory = item['category']?.toString();
    _isShopItem = (item['is_shop_item'] as bool?) ?? true;
    _printContractOnSave = false;
  }

  void _onItemTypeChanged(String newType) {
    setState(() {
      _itemType = newType;
      if (newType == 'phone_new' || newType == 'phone_used') {
        _isShopItem = true;
        _quantityController.text = '1';
        _selectedCategory = newType == 'phone_new' ? 'phoneNew' : 'phoneUsed';
      }
    });
  }

  bool get _isPhone => _itemType == 'phone_new' || _itemType == 'phone_used';
  bool get _isUsedPhone => _itemType == 'phone_used';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_nameController.text.trim().isEmpty &&
        _nameArController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يجب كتابة اسم الصنف أو موديل الموبايل'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isPhone && _serialController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يجب إدخال رقم IMEI أو السيريال للموبايل'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isUsedPhone &&
        (_sellerNameController.text.trim().isEmpty ||
            _sellerNationalIdController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('يجب إدخال اسم البائع والرقم القومي لحماية المركز قانونياً'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = _client.auth.currentUser;
      if (user == null) throw 'المستخدم غير مسجل دخول';

      final staff = await _client
          .from('staff')
          .select('tenant_id')
          .eq('user_id', user.id)
          .single();
      final tenantId = staff['tenant_id'] as String;

      final arName = _nameArController.text.trim();
      final enName = _nameController.text.trim();
      final finalNameAr = arName.isNotEmpty ? arName : enName;
      final finalNameEn = enName.isNotEmpty ? enName : arName;

      final brand = _brandController.text.trim();
      final supplier = _supplierController.text.trim();

      final imei = _serialController.text.trim();
      final cost = double.tryParse(_costPriceController.text.trim()) ?? 0.0;
      final sell = double.tryParse(_sellPriceController.text.trim()) ?? 0.0;
      final qty =
          _isPhone ? 1 : (int.tryParse(_quantityController.text.trim()) ?? 1);

      final noteLines = <String>[];
      if (_notesController.text.trim().isNotEmpty) {
        noteLines.add(_notesController.text.trim());
      }
      if (_isPhone) {
        if (_batteryHealthController.text.trim().isNotEmpty) {
          noteLines
              .add('صحة البطارية: ${_batteryHealthController.text.trim()}%');
        }
        if (_accessoriesController.text.trim().isNotEmpty) {
          noteLines.add('الملحقات: ${_accessoriesController.text.trim()}');
        }
      }
      if (_isUsedPhone) {
        noteLines.add(
          'بائع المستعمل: ${_sellerNameController.text.trim()} | قومي: ${_sellerNationalIdController.text.trim()} | ت: ${_sellerPhoneController.text.trim()}',
        );
      }

      final payload = {
        'tenant_id': tenantId,
        'name': finalNameEn,
        'name_ar': finalNameAr,
        if (brand.isNotEmpty) 'brand': brand,
        if (supplier.isNotEmpty) 'supplier': supplier,
        'barcode': _barcodeController.text.trim().isEmpty
            ? (imei.isNotEmpty ? imei : null)
            : _barcodeController.text.trim(),
        'model': _modelController.text.trim().isEmpty
            ? finalNameAr
            : _modelController.text.trim(),
        'serial_number': imei.isEmpty ? null : imei,
        'imei': imei.isEmpty ? null : imei,
        'cost_price': cost,
        'selling_price': sell,
        'quantity': qty,
        'item_type': _itemType,
        'category': _selectedCategory ??
            (_itemType == 'phone_new'
                ? 'phoneNew'
                : _itemType == 'phone_used'
                    ? 'phoneUsed'
                    : 'accessory'),
        'condition': _isUsedPhone ? _condition : 'جديد',
        'is_shop_item': _isShopItem,
        'notes': noteLines.isEmpty ? null : noteLines.join(' | '),
      };

      if (widget.itemToEdit == null) {
        await _client.from('inventory').insert(payload);
      } else {
        await _client
            .from('inventory')
            .update(payload)
            .eq('id', widget.itemToEdit!['id']);
      }

      if (_isUsedPhone && _printContractOnSave && widget.itemToEdit == null) {
        final tenant = await _client
            .from('tenants')
            .select('name, phone')
            .eq('id', tenantId)
            .maybeSingle();
        final shopName = (tenant?['name'] as String?)?.trim() ?? 'TAKKA';
        final shopPhone = (tenant?['phone'] as String?)?.trim() ?? '';

        await ReceiptService.printUsedPhonePurchaseContract(
          shopName: shopName,
          shopPhone: shopPhone,
          deviceName: finalNameAr,
          imei: imei,
          purchasePrice: cost,
          sellerName: _sellerNameController.text.trim(),
          sellerPhone: _sellerPhoneController.text.trim(),
          sellerNationalId: _sellerNationalIdController.text.trim(),
          batteryHealth: _batteryHealthController.text.trim(),
          condition: _condition,
          accessories: _accessoriesController.text.trim(),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isUsedPhone
                ? 'تم تسجيل شراء الموبايل المستعمل وإضافته للمخزن بنجاح'
                : 'تم حفظ الصنف في المخزن بنجاح',
          ),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ أثناء الحفظ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.itemToEdit != null
              ? 'تعديل بيانات الصنف'
              : _isUsedPhone
                  ? 'شراء موبايل مستعمل (عقد + مخزن)'
                  : _isPhone
                      ? 'إضافة موبايل جديد للمخزن'
                      : 'إضافة صنف للمخزن',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'accessory',
                  icon: Icon(Icons.inventory_2_outlined),
                  label: Text('إكسسوار / قطعة'),
                ),
                ButtonSegment(
                  value: 'phone_new',
                  icon: Icon(Icons.phone_iphone),
                  label: Text('موبايل جديد'),
                ),
                ButtonSegment(
                  value: 'phone_used',
                  icon: Icon(Icons.handshake_outlined),
                  label: Text('شراء مستعمل'),
                ),
              ],
              selected: {_itemType},
              onSelectionChanged: (sel) => _onItemTypeChanged(sel.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameArController,
              decoration: InputDecoration(
                labelText: _isPhone
                    ? 'اسم وموديل الموبايل (مثال: iPhone 13 Pro 256GB أزرق) *'
                    : 'اسم الصنف بالعربي *',
                prefixIcon: Icon(
                  _isPhone ? Icons.smartphone : Icons.label_outline,
                ),
                border: const OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'هذا الحقل مطلوب' : null,
            ),
            const SizedBox(height: 12),
            // الماركة (إكمال تلقائي بأول حرفين) + المورد (كتابة حرة أو اختيار)
            Row(
              children: [
                Expanded(
                  child: Autocomplete<String>(
                    initialValue: TextEditingValue(text: _brandController.text),
                    optionsBuilder: (textEditingValue) {
                      final q = textEditingValue.text.trim().toLowerCase();
                      if (q.isEmpty) return _knownBrands;
                      return _knownBrands
                          .where((b) => b.toLowerCase().contains(q));
                    },
                    onSelected: (val) => _brandController.text = val,
                    fieldViewBuilder: (ctx, ctrl, focus, onSubmit) {
                      ctrl.addListener(() => _brandController.text = ctrl.text);
                      return TextFormField(
                        controller: ctrl,
                        focusNode: focus,
                        decoration: const InputDecoration(
                          labelText: 'الماركة (اكتب أول حرفين)',
                          prefixIcon: Icon(Icons.branding_watermark_outlined),
                          border: OutlineInputBorder(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Autocomplete<String>(
                    initialValue:
                        TextEditingValue(text: _supplierController.text),
                    optionsBuilder: (textEditingValue) {
                      final q = textEditingValue.text.trim().toLowerCase();
                      if (q.isEmpty) return _supplierOptions;
                      return _supplierOptions
                          .where((s) => s.toLowerCase().contains(q));
                    },
                    onSelected: (val) => _supplierController.text = val,
                    fieldViewBuilder: (ctx, ctrl, focus, onSubmit) {
                      ctrl.addListener(
                        () => _supplierController.text = ctrl.text,
                      );
                      return TextFormField(
                        controller: ctrl,
                        focusNode: focus,
                        decoration: const InputDecoration(
                          labelText: 'المورد (كتابة حرة أو اختيار)',
                          prefixIcon: Icon(Icons.local_shipping_outlined),
                          border: OutlineInputBorder(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!_isPhone) ...[
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'الاسم بالإنجليزي / الكود (اختياري)',
                  prefixIcon: Icon(Icons.translate),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_isPhone) ...[
              TextFormField(
                controller: _serialController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'رقم IMEI / السيريال (15 رقم) *',
                  hintText: 'اطلب *#06# على الجهاز لإظهاره',
                  prefixIcon: Icon(Icons.qr_code_2),
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'أدخل رقم IMEI' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _batteryHealthController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'نسبة البطارية %',
                        hintText: 'مثال: 89',
                        prefixIcon: Icon(Icons.battery_charging_full),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (_isUsedPhone)
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _condition,
                        decoration: const InputDecoration(
                          labelText: 'حالة الجهاز',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'كسر زيرو / ممتاز',
                              child: Text('كسر زيرو / ممتاز')),
                          DropdownMenuItem(
                              value: 'جيد جداً', child: Text('جيد جداً')),
                          DropdownMenuItem(
                              value: 'مستعمل بحالة مقبولة',
                              child: Text('حالة مقبولة')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _condition = v);
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _accessoriesController,
                decoration: const InputDecoration(
                  labelText: 'الملحقات المرفقة',
                  hintText: 'مثال: بالعلبة الأصلية + كابل الشحن / جهاز فقط',
                  prefixIcon: Icon(Icons.inventory_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _barcodeController,
                      decoration: const InputDecoration(
                        labelText: 'الباركود',
                        prefixIcon: Icon(Icons.qr_code_scanner),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'الكمية المتاحة *',
                        prefixIcon: Icon(Icons.numbers),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _costPriceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: _isUsedPhone
                          ? 'سعر الشراء من البائع *'
                          : 'سعر التكلفة / الشراء *',
                      suffixText: 'ج.م',
                      prefixIcon: const Icon(Icons.payments_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _sellPriceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'سعر البيع المقترح *',
                      suffixText: 'ج.م',
                      prefixIcon: Icon(Icons.sell_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_isUsedPhone) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: scheme.primary.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.verified_user_outlined,
                            color: scheme.primary),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'بيانات البائع وعقد الشراء القانوني',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _sellerNameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم البائع رباعي (من واقع البطاقة) *',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _sellerNationalIdController,
                      keyboardType: TextInputType.number,
                      maxLength: 14,
                      decoration: const InputDecoration(
                        labelText: 'الرقم القومي للبائع (14 رقم) *',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _sellerPhoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'رقم هاتف البائع *',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    if (widget.itemToEdit == null) ...[
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _printContractOnSave,
                        onChanged: (v) =>
                            setState(() => _printContractOnSave = v),
                        title: const Text(
                          'طباعة عقد شراء مستعمل 80mm فوراً عند الحفظ',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (!_isPhone)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isShopItem,
                onChanged: (v) => setState(() => _isShopItem = v),
                title: const Text('صنف مبيعات محل (يظهر في الكاشير)'),
                subtitle: const Text(
                  'أوقفه إذا كان قطعة غيار خاصة بورشة الصيانة',
                ),
              ),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'ملاحظات إضافية (اختياري)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _isLoading ? null : _save,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        _isUsedPhone && _printContractOnSave
                            ? Icons.print_outlined
                            : Icons.save_outlined,
                      ),
                label: Text(
                  _isLoading
                      ? 'جاري الحفظ...'
                      : _isUsedPhone && _printContractOnSave
                          ? 'حفظ الموبايل وطباعة عقد الشراء 80mm'
                          : 'حفظ في المخزن',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
