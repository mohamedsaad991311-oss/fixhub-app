// lib/features/inventory/presentation/pages/inventory_form_v2_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/l10n/tr.dart';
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

  @override
  void initState() {
    super.initState();
    _isShopItem = widget.defaultIsShopItem;
    if (widget.itemToEdit != null) {
      _loadItemData();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameArController.dispose();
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
        SnackBar(
          content: Text(
            tr(
              context,
              'يجب كتابة اسم الصنف أو موديل الموبايل',
              'Please enter the item name or phone model',
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isPhone && _serialController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'يجب إدخال رقم IMEI أو السيريال للموبايل',
              'Please enter the phone IMEI or serial number',
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isUsedPhone &&
        (_sellerNameController.text.trim().isEmpty ||
            _sellerNationalIdController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'يجب إدخال اسم البائع والرقم القومي لحماية المركز قانونياً',
              'Seller name and national ID are required for legal protection',
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw mounted
            ? tr(context, 'المستخدم غير مسجل دخول', 'User not logged in')
            : 'User not logged in';
      }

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
                ? tr(
                    context,
                    'تم تسجيل شراء الموبايل المستعمل وإضافته للمخزن بنجاح',
                    'Used phone purchase recorded and added to stock successfully',
                  )
                : tr(
                    context,
                    'تم حفظ الصنف في المخزن بنجاح',
                    'Item saved to inventory successfully',
                  ),
          ),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(context, 'خطأ أثناء الحفظ: $e', 'Save error: $e')),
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
    final currency = tr(context, 'ج.م', 'EGP');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.itemToEdit != null
              ? tr(context, 'تعديل بيانات الصنف', 'Edit Item')
              : _isUsedPhone
                  ? tr(
                      context,
                      'شراء موبايل مستعمل (عقد + مخزن)',
                      'Buy Used Phone (Contract + Stock)',
                    )
                  : _isPhone
                      ? tr(
                          context,
                          'إضافة موبايل جديد للمخزن',
                          'Add New Phone to Stock',
                        )
                      : tr(context, 'إضافة صنف للمخزن', 'Add Item to Stock'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'accessory',
                  icon: const Icon(Icons.inventory_2_outlined),
                  label:
                      Text(tr(context, 'إكسسوار / قطعة', 'Accessory / Part')),
                ),
                ButtonSegment(
                  value: 'phone_new',
                  icon: const Icon(Icons.phone_iphone),
                  label: Text(tr(context, 'موبايل جديد', 'New Phone')),
                ),
                ButtonSegment(
                  value: 'phone_used',
                  icon: const Icon(Icons.handshake_outlined),
                  label: Text(tr(context, 'شراء مستعمل', 'Buy Used')),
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
                    ? tr(
                        context,
                        'اسم وموديل الموبايل (مثال: iPhone 13 Pro 256GB أزرق) *',
                        'Phone name & model (e.g. iPhone 13 Pro 256GB Blue) *',
                      )
                    : tr(
                        context, 'اسم الصنف بالعربي *', 'Item name (Arabic) *'),
                prefixIcon: Icon(
                  _isPhone ? Icons.smartphone : Icons.label_outline,
                ),
                border: const OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? tr(context, 'هذا الحقل مطلوب', 'This field is required')
                  : null,
            ),
            const SizedBox(height: 12),
            if (!_isPhone) ...[
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: tr(
                    context,
                    'الاسم بالإنجليزي / الكود (اختياري)',
                    'English name / code (optional)',
                  ),
                  prefixIcon: const Icon(Icons.translate),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_isPhone) ...[
              TextFormField(
                controller: _serialController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr(
                    context,
                    'رقم IMEI / السيريال (15 رقم) *',
                    'IMEI / Serial Number (15 digits) *',
                  ),
                  hintText: tr(
                    context,
                    'اطلب *#06# على الجهاز لإظهاره',
                    'Dial *#06# on the device to view it',
                  ),
                  prefixIcon: const Icon(Icons.qr_code_2),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? tr(context, 'أدخل رقم IMEI', 'Enter IMEI number')
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _batteryHealthController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText:
                            tr(context, 'نسبة البطارية %', 'Battery Health %'),
                        hintText: tr(context, 'مثال: 89', 'e.g. 89'),
                        prefixIcon: const Icon(Icons.battery_charging_full),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (_isUsedPhone)
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _condition,
                        decoration: InputDecoration(
                          labelText: tr(context, 'حالة الجهاز', 'Condition'),
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'كسر زيرو / ممتاز',
                            child: Text(
                              tr(context, 'كسر زيرو / ممتاز',
                                  'Like New / Excellent'),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'جيد جداً',
                            child: Text(tr(context, 'جيد جداً', 'Very Good')),
                          ),
                          DropdownMenuItem(
                            value: 'مستعمل بحالة مقبولة',
                            child: Text(
                              tr(context, 'حالة مقبولة', 'Fair Condition'),
                            ),
                          ),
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
                decoration: InputDecoration(
                  labelText:
                      tr(context, 'الملحقات المرفقة', 'Included Accessories'),
                  hintText: tr(
                    context,
                    'مثال: بالعلبة الأصلية + كابل الشحن / جهاز فقط',
                    'e.g. Original box + cable / device only',
                  ),
                  prefixIcon: const Icon(Icons.inventory_outlined),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _barcodeController,
                      decoration: InputDecoration(
                        labelText: tr(context, 'الباركود', 'Barcode'),
                        prefixIcon: const Icon(Icons.qr_code_scanner),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText:
                            tr(context, 'الكمية المتاحة *', 'Available Qty *'),
                        prefixIcon: const Icon(Icons.numbers),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? tr(context, 'مطلوب', 'Required')
                          : null,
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
                          ? tr(context, 'سعر الشراء من البائع *',
                              'Purchase Price *')
                          : tr(context, 'سعر التكلفة / الشراء *',
                              'Cost Price *'),
                      suffixText: currency,
                      prefixIcon: const Icon(Icons.payments_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? tr(context, 'مطلوب', 'Required')
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _sellPriceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText:
                          tr(context, 'سعر البيع المقترح *', 'Selling Price *'),
                      suffixText: currency,
                      prefixIcon: const Icon(Icons.sell_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? tr(context, 'مطلوب', 'Required')
                        : null,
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
                        Expanded(
                          child: Text(
                            tr(
                              context,
                              'بيانات البائع وعقد الشراء القانوني',
                              'Seller Info & Legal Purchase Contract',
                            ),
                            style: const TextStyle(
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
                      decoration: InputDecoration(
                        labelText: tr(
                          context,
                          'اسم البائع رباعي (من واقع البطاقة) *',
                          'Seller full name (as on ID) *',
                        ),
                        prefixIcon: const Icon(Icons.person_outline),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _sellerNationalIdController,
                      keyboardType: TextInputType.number,
                      maxLength: 14,
                      decoration: InputDecoration(
                        labelText: tr(
                          context,
                          'الرقم القومي للبائع (14 رقم) *',
                          'Seller National ID (14 digits) *',
                        ),
                        prefixIcon: const Icon(Icons.badge_outlined),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _sellerPhoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText:
                            tr(context, 'رقم هاتف البائع *', 'Seller phone *'),
                        prefixIcon: const Icon(Icons.phone_outlined),
                        border: const OutlineInputBorder(),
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
                        title: Text(
                          tr(
                            context,
                            'طباعة عقد شراء مستعمل 80mm فوراً عند الحفظ',
                            'Print 80mm used-phone purchase contract on save',
                          ),
                          style: const TextStyle(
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
                title: Text(
                  tr(
                    context,
                    'صنف مبيعات محل (يظهر في الكاشير)',
                    'Shop sales item (shown in POS)',
                  ),
                ),
                subtitle: Text(
                  tr(
                    context,
                    'أوقفه إذا كان قطعة غيار خاصة بورشة الصيانة',
                    'Turn off if this is a repair-workshop spare part',
                  ),
                ),
              ),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: tr(context, 'ملاحظات إضافية (اختياري)',
                    'Additional notes (optional)'),
                border: const OutlineInputBorder(),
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
                      ? tr(context, 'جاري الحفظ...', 'Saving...')
                      : _isUsedPhone && _printContractOnSave
                          ? tr(
                              context,
                              'حفظ الموبايل وطباعة عقد الشراء 80mm',
                              'Save Phone & Print 80mm Contract',
                            )
                          : tr(context, 'حفظ في المخزن', 'Save to Stock'),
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
