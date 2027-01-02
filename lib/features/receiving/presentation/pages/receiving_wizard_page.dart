// lib/features/receiving/presentation/pages/receiving_wizard_page.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thermal_receipt_printer.dart';
import '../../../../services/print_queue_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../inventory/data/models/inventory_variants.dart';
import '../../../receipts/data/models/receipt.dart';
import '../providers/receiving_form_provider.dart';
import '../providers/receiving_wizard_provider.dart';

class ReceivingWizardPage extends ConsumerStatefulWidget {
  const ReceivingWizardPage({super.key});

  @override
  ConsumerState<ReceivingWizardPage> createState() =>
      _ReceivingWizardPageState();
}

class _ReceivingWizardPageState extends ConsumerState<ReceivingWizardPage> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _customerNotesCtrl = TextEditingController();

  final _modelCtrl = TextEditingController();
  final _imeiCtrl = TextEditingController();
  final _serialCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _patternCtrl = TextEditingController();
  final _conditionCtrl = TextEditingController();

  final _estimatedCostCtrl = TextEditingController();
  final _discountCtrl = TextEditingController();
  final _depositCtrl = TextEditingController();
  final _warrantyCtrl = TextEditingController();
  final _partsCostCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool _isCommercial = false;
  bool _showExtraCustomer = false;
  bool _showSerialImei = false;
  String _selectedIssueCategory = 'الشاشة';
  String _lockType = 'password';

  final _picker = ImagePicker();
  List<Map<String, String>> _customModels = [];
  static const List<Map<String, String>> _smartModels = [
    {'brand': 'Samsung', 'model': 'Galaxy A15'},
    {'brand': 'Samsung', 'model': 'Galaxy A24'},
    {'brand': 'Samsung', 'model': 'Galaxy A34'},
    {'brand': 'Samsung', 'model': 'Galaxy A54'},
    {'brand': 'Samsung', 'model': 'Galaxy A55'},
    {'brand': 'Samsung', 'model': 'Galaxy S23 Ultra'},
    {'brand': 'Samsung', 'model': 'Galaxy S24 Ultra'},
    {'brand': 'Oppo', 'model': 'A15'},
    {'brand': 'Oppo', 'model': 'A17'},
    {'brand': 'Oppo', 'model': 'A18'},
    {'brand': 'Oppo', 'model': 'A38'},
    {'brand': 'Oppo', 'model': 'A58'},
    {'brand': 'Oppo', 'model': 'Reno 10'},
    {'brand': 'Oppo', 'model': 'Reno 11'},
    {'brand': 'Realme', 'model': 'C51'},
    {'brand': 'Realme', 'model': 'C53'},
    {'brand': 'Realme', 'model': 'C55'},
    {'brand': 'Realme', 'model': 'C67'},
    {'brand': 'Realme', 'model': '11 Pro'},
    {'brand': 'Redmi', 'model': 'Note 10 Pro'},
    {'brand': 'Redmi', 'model': 'Note 11'},
    {'brand': 'Redmi', 'model': 'Note 12'},
    {'brand': 'Redmi', 'model': 'Note 13 Pro'},
    {'brand': 'Redmi', 'model': 'A2+'},
    {'brand': 'Redmi', 'model': '12'},
    {'brand': 'Redmi', 'model': '13C'},
    {'brand': 'Poco', 'model': 'X3 Pro'},
    {'brand': 'Poco', 'model': 'X6 Pro'},
    {'brand': 'Apple', 'model': 'iPhone 11'},
    {'brand': 'Apple', 'model': 'iPhone 12'},
    {'brand': 'Apple', 'model': 'iPhone 13'},
    {'brand': 'Apple', 'model': 'iPhone 13 Pro'},
    {'brand': 'Apple', 'model': 'iPhone 14 Pro Max'},
    {'brand': 'Apple', 'model': 'iPhone 15 Pro Max'},
    {'brand': 'Infinix', 'model': 'Hot 30'},
    {'brand': 'Infinix', 'model': 'Hot 40'},
    {'brand': 'Infinix', 'model': 'Smart 8'},
    {'brand': 'Tecno', 'model': 'Spark 10'},
    {'brand': 'Tecno', 'model': 'Spark 20'},
    {'brand': 'Vivo', 'model': 'Y16'},
    {'brand': 'Vivo', 'model': 'Y27'},
    {'brand': 'Honor', 'model': 'X9b'},
  ];

  static const _deviceTypes = [
    {'id': 'smartphone', 'label': 'موبايل', 'icon': Icons.smartphone},
    {'id': 'tablet', 'label': 'تابلت', 'icon': Icons.tablet_mac},
    {'id': 'laptop', 'label': 'لابتوب', 'icon': Icons.laptop_mac},
    {'id': 'smartwatch', 'label': 'ساعة', 'icon': Icons.watch},
    {'id': 'accessory', 'label': 'ملحق', 'icon': Icons.headphones},
    {'id': 'other', 'label': 'أخرى', 'icon': Icons.devices_other},
  ];

  static const _brands = [
    'Apple',
    'Samsung',
    'Oppo',
    '  ↳ Realme',
    'Xiaomi',
    '  ↳ Redmi',
    '  ↳ Poco',
    'Huawei',
    'Honor',
    'Infinix',
    'Tecno',
    'Vivo',
    'OnePlus',
    'Google Pixel',
    'Nokia',
    'Lenovo',
    'HP',
    'Dell',
    'Asus',
    'أخرى',
  ];

  static const _colors = [
    'أسود',
    'أبيض',
    'أزرق',
    'فضي',
    'ذهبي',
    'رمادي / جرافيت',
    'أخضر',
    'بنفسجي',
    'أحمر',
    'برونزي / تيتانيوم',
    'أخرى',
  ];

  static const _issueCategories = {
    'الشاشة': [
      'باغة (زجاج خارجي)',
      'تاتش لا يعمل',
      'إضاءة شاشة',
      'بيانات شاشة',
      'شاشة كاملة مكسورة',
      'خطوط / بقع بالشاشة',
      'فلاتة شاشة',
    ],
    'الشحن والبطارية': [
      'سوكيت شحن',
      'لا يشحن نهائياً',
      'شحن وهمي / بطيء',
      'تغيير بطارية',
      'بطارية منفوخة',
      'آيسي شحن',
    ],
    'الصوت والمايك': [
      'سماعة مكالمات',
      'جرس (سماعة خارجية)',
      'مايك مكالمات',
      'مايك فيديو',
      'آيسي صوت',
    ],
    'الباور واللوحة': [
      'فاصل باور نهائياً',
      'واقع في سوائل / مياه',
      'تهنيج / ريستارت مستمر',
      'سخونة عالية',
      'شورت في البوردة',
      'معالج / ذاكرة داخلية',
    ],
    'الكاميرات': [
      'كاميرا خلفية',
      'كاميرا أمامية',
      'زجاج عدسة كاميرا',
      'فلاش الكاميرا',
    ],
    'الشبكة والاتصال': [
      'لا توجد خدمة / شبكة',
      'واي فاي / بلوتوث',
      'بيت خط (SIM)',
      'بصمة / Face ID',
    ],
    'الهيكل والأزرار': [
      'باغة ظهر مكسورة',
      'فريم / هاوسينج كامل',
      'زرار باور',
      'أزرار الصوت',
    ],
    'سوفت وير': [
      'سوفت وير / فلاشة',
      'تخطي حساب (FRP / iCloud)',
      'استعادة بيانات',
      'تحديث نظام',
    ],
  };

  static const _quickAccessories = [
    'جراب',
    'كابل شاحن',
    'شاحن كامل',
    'كارت ميموري',
    'خط',
    'خطين',
  ];

  @override
  void initState() {
    super.initState();
    _loadCustomModels();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(receivingWizardProvider.notifier).reset();
      ref.read(receivingFormProvider.notifier).setDeviceType('smartphone');
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _customerNotesCtrl.dispose();
    _modelCtrl.dispose();
    _imeiCtrl.dispose();
    _serialCtrl.dispose();
    _passwordCtrl.dispose();
    _patternCtrl.dispose();
    _conditionCtrl.dispose();
    _estimatedCostCtrl.dispose();
    _discountCtrl.dispose();
    _depositCtrl.dispose();
    _warrantyCtrl.dispose();
    _partsCostCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _resetAllControllers() {
    _nameCtrl.clear();
    _phoneCtrl.clear();
    _emailCtrl.clear();
    _customerNotesCtrl.clear();
    _modelCtrl.clear();
    _imeiCtrl.clear();
    _serialCtrl.clear();
    _passwordCtrl.clear();
    _patternCtrl.clear();
    _conditionCtrl.clear();
    _estimatedCostCtrl.clear();
    _discountCtrl.clear();
    _depositCtrl.clear();
    _warrantyCtrl.clear();
    _partsCostCtrl.clear();
    _isCommercial = false;
    _notesCtrl.clear();
    ref.read(receivingWizardProvider.notifier).reset();
    ref.read(receivingFormProvider.notifier).setDeviceType('smartphone');
  }

  Future<void> _loadCustomModels() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('fixhub_custom_models');
    if (raw == null || raw.isEmpty) return;
    try {
      final list = (jsonDecode(raw) as List)
          .map((e) => Map<String, String>.from(e as Map))
          .toList();
      if (mounted) {
        setState(() => _customModels = list);
      }
    } catch (_) {}
  }

  Future<void> _saveCustomModel(String brand, String model) async {
    final m = model.trim();
    if (m.isEmpty) return;
    final b = brand.trim();
    final exists = [..._smartModels, ..._customModels].any(
      (e) => (e['model'] ?? '').toLowerCase() == m.toLowerCase(),
    );
    if (exists) return;
    _customModels.add({'brand': b, 'model': m});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fixhub_custom_models', jsonEncode(_customModels));
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1280,
      );
      if (file != null) {
        ref.read(receivingFormProvider.notifier).addConditionPhoto(file.path);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر فتح الكاميرا أو الملف: $e')),
      );
    }
  }

  void _toggleQuickIssue(String title) {
    final form = ref.read(receivingFormProvider);
    final notifier = ref.read(receivingFormProvider.notifier);
    final idx = form.issues.indexWhere((i) => i.title == title);
    if (idx >= 0) {
      notifier.removeIssue(idx);
    } else {
      notifier.addIssue(ReceiptIssue(title: title));
    }
  }

  void _toggleQuickAccessory(String name) {
    final form = ref.read(receivingFormProvider);
    final notifier = ref.read(receivingFormProvider.notifier);
    final idx = form.accessories.indexWhere((a) => a.name == name);
    if (idx >= 0) {
      notifier.removeAccessory(idx);
    } else {
      notifier.addAccessory(ReceiptAccessory(name: name, isIncluded: true));
    }
  }

  Future<void> _openCustomIssueDialog() async {
    final titleCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة عطل مخصص'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'وصف العطل',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: costCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'التكلفة التقديرية (اختياري)',
                suffixText: 'ج.م',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) Navigator.pop(ctx, true);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
    if (ok == true) {
      ref.read(receivingFormProvider.notifier).addIssue(
            ReceiptIssue(
              title: titleCtrl.text.trim(),
              cost: double.tryParse(costCtrl.text.trim()),
            ),
          );
    }
    titleCtrl.dispose();
    costCtrl.dispose();
  }

  Future<void> _openInventoryPicker() async {
    var searchQuery = '';
    List items = [];
    var loading = true;

    try {
      final res = await Supabase.instance.client
          .from('inventory')
          .select(
              'id, name, name_ar, quantity, cost_price, selling_price, variant')
          .gt('quantity', 0)
          .order('name_ar');
      items = List.from(res as List);
    } catch (_) {}
    loading = false;

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          final q = searchQuery.trim().toLowerCase();
          final filtered = q.isEmpty
              ? items
              : items.where((i) {
                  final n = (i['name'] ?? '').toString().toLowerCase();
                  final na = (i['name_ar'] ?? '').toString().toLowerCase();
                  return n.contains(q) || na.contains(q);
                }).toList();

          return AlertDialog(
            title: const Text('اختيار قطعة غيار من مخزن الصيانة'),
            content: SizedBox(
              width: 440,
              height: 360,
              child: Column(
                children: [
                  TextField(
                    autofocus: true,
                    onChanged: (val) => setSt(() => searchQuery = val),
                    decoration: const InputDecoration(
                      hintText: 'ابحث باسم قطعة الغيار...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: loading
                        ? const Center(child: CircularProgressIndicator())
                        : filtered.isEmpty
                            ? const Center(
                                child: Text('لا توجد قطع غيار متاحة بالمخزن'),
                              )
                            : ListView.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (_, i) {
                                  final item = filtered[i] as Map;
                                  final nameAr =
                                      (item['name_ar'] ?? '').toString();
                                  final displayName = nameAr.isNotEmpty
                                      ? nameAr
                                      : (item['name'] ?? '').toString();
                                  final rawQ =
                                      (item['variant'] ?? '').toString().trim();
                                  final variantObj = rawQ.isEmpty
                                      ? null
                                      : InventoryVariantX.fromString(rawQ);
                                  final quality = variantObj?.labelAr ?? '';
                                  final badgeColor = variantObj != null
                                      ? Color(variantObj.colorValue)
                                      : Theme.of(ctx).colorScheme.primary;

                                  final qty =
                                      (item['quantity'] as num?)?.toInt() ?? 0;
                                  final cost = (item['cost_price'] as num?)
                                          ?.toDouble() ??
                                      0;
                                  final sell = (item['selling_price'] as num?)
                                          ?.toDouble() ??
                                      0;
                                  return ListTile(
                                    dense: true,
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            displayName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (quality.isNotEmpty) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: badgeColor.withValues(
                                                  alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              quality,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: badgeColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    subtitle: Text(
                                      'المتاح: $qty | تكلفة: ${CurrencyFormatter.format(cost)} | بيع: ${CurrencyFormatter.format(sell)}',
                                    ),
                                    trailing: FilledButton.tonal(
                                      onPressed: () {
                                        ref
                                            .read(
                                                receivingFormProvider.notifier)
                                            .addUsedItem(
                                              UsedInventoryItem(
                                                inventoryId:
                                                    item['id'].toString(),
                                                itemName: quality.isNotEmpty
                                                    ? '$displayName ($quality)'
                                                    : displayName,
                                                quantity: 1,
                                                unitCost: cost,
                                                sellingPrice: sell,
                                              ),
                                            );
                                        Navigator.pop(ctx);
                                      },
                                      child: const Text('إضافة'),
                                    ),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إغلاق'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _printReceiptNow(Receipt receipt) async {
    final settings = ref.read(appSettingsNotifierProvider).valueOrNull;
    final isComm = _isCommercial || receipt.isCommercial;

    if (!kIsWeb && Platform.isWindows) {
      await ThermalReceiptPrinter.printRepairReceipt(
        receipt: receipt,
        settings: settings,
        isCommercial: isComm,
      );
    } else {
      final workshopId = ref.read(authProvider).valueOrNull?.tenant?.id;
      if (workshopId != null && workshopId.isNotEmpty) {
        await PrintQueueService().sendPrintJob(
          workshopId: workshopId,
          receiptType: isComm ? 'trade' : 'center',
          payload: receipt.toJson(),
        );
      }
    }
  }

  Future<void> _handleSubmit() async {
    final form = ref.read(receivingFormProvider);
    if (!form.isStep1Valid) {
      _showErr('اكتب اسم العميل أولاً');
      return;
    }
    if (!form.isStep2Valid) {
      _showErr('اختر نوع الجهاز وعطل واحد على الأقل');
      return;
    }

    await _saveCustomModel(form.deviceBrand ?? '', _modelCtrl.text);

    final ok = await ref.read(receivingWizardProvider.notifier).submit();
    if (!mounted) return;

    if (ok) {
      final created = ref.read(receivingWizardProvider).createdReceipt;
      if (created != null) {
        await _printReceiptNow(created);
      }
    } else {
      _showErr(
        ref.read(receivingWizardProvider).errorMessage ?? 'فشل حفظ الإيصال',
      );
    }
  }

  void _showErr(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wizard = ref.watch(receivingWizardProvider);
    final form = ref.watch(receivingFormProvider);
    final notifier = ref.read(receivingFormProvider.notifier);

    if (wizard.isSuccess && wizard.createdReceipt != null) {
      final created = wizard.createdReceipt!;
      return _SuccessScreen(
        receiptNumber: created.receiptNumber,
        onPrintAgain: () => _printReceiptNow(created),
        onViewReceipt: () {
          final id = created.id;
          _resetAllControllers();
          context.pushReplacement(RouteNames.receiptDetailOf(id));
        },
        onNewReceipt: _resetAllControllers,
        onGoHome: () {
          _resetAllControllers();
          context.go(RouteNames.home);
        },
      );
    }

    final currentBrandValue = _brands.firstWhere(
      (b) => b.replaceAll('  ↳ ', '') == form.deviceBrand,
      orElse: () => '',
    );

    final partsCost = double.tryParse(_partsCostCtrl.text) ?? 0;
    final netProfit = form.total - partsCost;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.home);
            }
          },
        ),
        title: const Text(
          'استلام صيانة سريع',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: _resetAllControllers,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('تفريغ'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.spaceMd),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. بيانات العميل السريعة
                      _SectionCard(
                        icon: Icons.person_outline,
                        title: '1. بيانات العميل',
                        trailing: TextButton.icon(
                          onPressed: () => setState(
                              () => _showExtraCustomer = !_showExtraCustomer),
                          icon: Icon(
                            _showExtraCustomer
                                ? Icons.expand_less
                                : Icons.expand_more,
                            size: 18,
                          ),
                          label: const Text('إيميل وملاحظات'),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _nameCtrl,
                                    onChanged: notifier.setCustomerName,
                                    decoration: const InputDecoration(
                                      labelText: 'اسم العميل *',
                                      prefixIcon: Icon(Icons.person),
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _phoneCtrl,
                                    keyboardType: TextInputType.phone,
                                    onChanged: notifier.setCustomerPhone,
                                    decoration: const InputDecoration(
                                      labelText: 'رقم التليفون (اختياري)',
                                      prefixIcon: Icon(Icons.phone),
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_showExtraCustomer) ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _emailCtrl,
                                      keyboardType: TextInputType.emailAddress,
                                      onChanged: (v) =>
                                          notifier.setCustomerEmail(
                                              v.isEmpty ? null : v),
                                      decoration: const InputDecoration(
                                        labelText:
                                            'البريد الإلكتروني (اختياري)',
                                        prefixIcon: Icon(Icons.email_outlined),
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _customerNotesCtrl,
                                      onChanged: (v) =>
                                          notifier.setCustomerNotes(
                                              v.isEmpty ? null : v),
                                      decoration: const InputDecoration(
                                        labelText: 'ملاحظات العميل (اختياري)',
                                        prefixIcon: Icon(Icons.note_outlined),
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 2. بيانات الجهاز
                      _SectionCard(
                        icon: Icons.smartphone,
                        title: '2. بيانات الجهاز والحالة',
                        trailing: TextButton.icon(
                          onPressed: () => setState(
                              () => _showSerialImei = !_showSerialImei),
                          icon: Icon(
                            _showSerialImei
                                ? Icons.expand_less
                                : Icons.qr_code_2,
                            size: 18,
                          ),
                          label: const Text('IMEI / السيريال'),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _deviceTypes.map((t) {
                                final selected = form.deviceType == t['id'];
                                return ChoiceChip(
                                  avatar: Icon(
                                    t['icon'] as IconData,
                                    size: 18,
                                    color: selected
                                        ? scheme.onPrimary
                                        : scheme.primary,
                                  ),
                                  label: Text(t['label'] as String),
                                  selected: selected,
                                  onSelected: (_) =>
                                      notifier.setDeviceType(t['id'] as String),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            LayoutBuilder(
                              builder: (ctx, box) {
                                final wide = box.maxWidth >= 600;
                                final brandField =
                                    DropdownButtonFormField<String>(
                                  initialValue: currentBrandValue.isEmpty
                                      ? null
                                      : currentBrandValue,
                                  decoration: const InputDecoration(
                                    labelText: 'الماركة',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                  items: _brands
                                      .map((b) => DropdownMenuItem(
                                            value: b,
                                            child: Text(
                                              b,
                                              style: TextStyle(
                                                fontWeight: b.startsWith('  ↳')
                                                    ? FontWeight.w500
                                                    : FontWeight.w700,
                                                color: b.startsWith('  ↳')
                                                    ? scheme.primary
                                                    : null,
                                              ),
                                            ),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v == null) return;
                                    notifier.setDeviceBrand(
                                        v.replaceAll('  ↳ ', '').trim());
                                  },
                                );

                                final modelField =
                                    Autocomplete<Map<String, String>>(
                                  displayStringForOption: (o) =>
                                      o['model'] ?? '',
                                  optionsBuilder: (tv) {
                                    final q = tv.text.trim().toLowerCase();
                                    if (q.isEmpty) {
                                      return const Iterable<
                                          Map<String, String>>.empty();
                                    }
                                    return [..._smartModels, ..._customModels]
                                        .where((m) {
                                      final model =
                                          (m['model'] ?? '').toLowerCase();
                                      final brand =
                                          (m['brand'] ?? '').toLowerCase();
                                      return model.contains(q) ||
                                          brand.contains(q);
                                    });
                                  },
                                  onSelected: (sel) {
                                    final b = sel['brand'] ?? '';
                                    final m = sel['model'] ?? '';
                                    _modelCtrl.text = m;
                                    if (b.isNotEmpty) {
                                      notifier.setDeviceBrand(b);
                                    }
                                    notifier.setDeviceModel(m);
                                  },
                                  fieldViewBuilder: (ctx, ctrl, fn, onSub) {
                                    if (_modelCtrl.text.isNotEmpty &&
                                        ctrl.text.isEmpty) {
                                      ctrl.text = _modelCtrl.text;
                                    }
                                    return TextField(
                                      controller: ctrl,
                                      focusNode: fn,
                                      onChanged: (v) {
                                        _modelCtrl.text = v;
                                        notifier.setDeviceModel(
                                            v.isEmpty ? null : v);
                                      },
                                      decoration: const InputDecoration(
                                        labelText: 'الموديل (بحث ذكي)',
                                        hintText: 'اكتب مثل: A15 أو Note 10',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                    );
                                  },
                                  optionsViewBuilder:
                                      (ctx, onSelected, options) {
                                    return Align(
                                      alignment: Alignment.topRight,
                                      child: Material(
                                        elevation: 4,
                                        borderRadius: BorderRadius.circular(8),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                              maxHeight: 220, maxWidth: 320),
                                          child: ListView.builder(
                                            padding: EdgeInsets.zero,
                                            shrinkWrap: true,
                                            itemCount: options.length,
                                            itemBuilder: (_, idx) {
                                              final opt =
                                                  options.elementAt(idx);
                                              return ListTile(
                                                dense: true,
                                                title: Text(
                                                  '${opt['brand'] ?? ''} ${opt['model'] ?? ''}'
                                                      .trim(),
                                                ),
                                                onTap: () => onSelected(opt),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );

                                final colorField =
                                    DropdownButtonFormField<String>(
                                  initialValue:
                                      _colors.contains(form.deviceColor)
                                          ? form.deviceColor
                                          : null,
                                  decoration: const InputDecoration(
                                    labelText: 'اللون',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                  items: _colors
                                      .map((c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(c),
                                          ))
                                      .toList(),
                                  onChanged: notifier.setDeviceColor,
                                );

                                if (wide) {
                                  return Row(
                                    children: [
                                      Expanded(flex: 3, child: brandField),
                                      const SizedBox(width: 10),
                                      Expanded(flex: 4, child: modelField),
                                      const SizedBox(width: 10),
                                      Expanded(flex: 3, child: colorField),
                                    ],
                                  );
                                }
                                return Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(child: brandField),
                                        const SizedBox(width: 10),
                                        Expanded(child: colorField),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    modelField,
                                  ],
                                );
                              },
                            ),
                            if (_showSerialImei) ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _imeiCtrl,
                                      keyboardType: TextInputType.number,
                                      onChanged: (v) => notifier
                                          .setDeviceImei(v.isEmpty ? null : v),
                                      decoration: const InputDecoration(
                                        labelText: 'IMEI (اختياري)',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _serialCtrl,
                                      onChanged: (v) =>
                                          notifier.setDeviceSerial(
                                              v.isEmpty ? null : v),
                                      decoration: const InputDecoration(
                                        labelText: 'السيريال (اختياري)',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                SegmentedButton<String>(
                                  segments: const [
                                    ButtonSegment(
                                        value: 'password',
                                        label: Text('باسوورد')),
                                    ButtonSegment(
                                        value: 'pin', label: Text('PIN')),
                                    ButtonSegment(
                                        value: 'pattern', label: Text('نمط')),
                                  ],
                                  selected: {_lockType},
                                  onSelectionChanged: (s) {
                                    setState(() => _lockType = s.first);
                                    notifier.setLockType(s.first);
                                  },
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _lockType == 'pattern'
                                      ? TextField(
                                          controller: _patternCtrl,
                                          onChanged: (v) =>
                                              notifier.setLockPatternImage(
                                                  v.isEmpty ? null : v),
                                          decoration: const InputDecoration(
                                            labelText:
                                                'وصف / أرقام النمط (1-9)',
                                            hintText: 'مثال: 1-4-7-8-9',
                                            border: OutlineInputBorder(),
                                            isDense: true,
                                          ),
                                        )
                                      : TextField(
                                          controller: _passwordCtrl,
                                          keyboardType: _lockType == 'pin'
                                              ? TextInputType.number
                                              : TextInputType.text,
                                          onChanged: (v) =>
                                              notifier.setDevicePassword(
                                                  v.isEmpty ? null : v),
                                          decoration: InputDecoration(
                                            labelText: _lockType == 'pin'
                                                ? 'رمز PIN'
                                                : 'كلمة السر',
                                            border: const OutlineInputBorder(),
                                            isDense: true,
                                          ),
                                        ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _conditionCtrl,
                                    onChanged: (v) =>
                                        notifier.setConditionNotes(
                                            v.isEmpty ? null : v),
                                    decoration: const InputDecoration(
                                      labelText:
                                          'وصف الحالة الظاهرية (خدوش / كسر...)',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filledTonal(
                                  tooltip: 'التقاط صورة بالكاميرا',
                                  onPressed: () =>
                                      _pickPhoto(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt),
                                ),
                                const SizedBox(width: 4),
                                IconButton.outlined(
                                  tooltip: 'اختيار صورة من الجهاز / الكمبيوتر',
                                  onPressed: () =>
                                      _pickPhoto(ImageSource.gallery),
                                  icon:
                                      const Icon(Icons.photo_library_outlined),
                                ),
                              ],
                            ),
                            if (form.conditionPhotos.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 68,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: form.conditionPhotos.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (_, idx) {
                                    final path = form.conditionPhotos[idx];
                                    return Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: kIsWeb
                                              ? Image.network(
                                                  path,
                                                  width: 68,
                                                  height: 68,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      Container(
                                                    width: 68,
                                                    height: 68,
                                                    color: scheme
                                                        .surfaceContainerHighest,
                                                    child:
                                                        const Icon(Icons.image),
                                                  ),
                                                )
                                              : Image.file(
                                                  File(path),
                                                  width: 68,
                                                  height: 68,
                                                  fit: BoxFit.cover,
                                                ),
                                        ),
                                        Positioned(
                                          top: 2,
                                          right: 2,
                                          child: InkWell(
                                            onTap: () => notifier
                                                .removeConditionPhoto(idx),
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: const BoxDecoration(
                                                color: Colors.black87,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.close,
                                                size: 14,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 3. الأعطال المتقسمة
                      _SectionCard(
                        icon: Icons.build_circle_outlined,
                        title: '3. الأعطال (${form.issues.length}) *',
                        trailing: TextButton.icon(
                          onPressed: _openCustomIssueDialog,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('عطل مخصص'),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: _issueCategories.keys.map((cat) {
                                  final active = _selectedIssueCategory == cat;
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: ChoiceChip(
                                      label: Text(
                                        cat,
                                        style: TextStyle(
                                          fontWeight: active
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: active
                                              ? scheme.onPrimary
                                              : scheme.onSurface,
                                        ),
                                      ),
                                      selected: active,
                                      showCheckmark: false,
                                      selectedColor: scheme.primary,
                                      backgroundColor: isDark
                                          ? scheme.surfaceContainerHighest
                                          : scheme.surface,
                                      side: BorderSide(
                                        color: active
                                            ? scheme.primary
                                            : scheme.outlineVariant,
                                      ),
                                      onSelected: (_) => setState(
                                          () => _selectedIssueCategory = cat),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? scheme.surfaceContainerHighest
                                        .withValues(alpha: 0.45)
                                    : scheme.primaryContainer
                                        .withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: scheme.primary.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children:
                                    (_issueCategories[_selectedIssueCategory] ??
                                            [])
                                        .map((issueName) {
                                  final isSelected = form.issues
                                      .any((i) => i.title == issueName);
                                  return FilterChip(
                                    label: Text(
                                      issueName,
                                      style: TextStyle(
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? Colors.white
                                            : scheme.onSurface,
                                      ),
                                    ),
                                    selected: isSelected,
                                    checkmarkColor: Colors.white,
                                    selectedColor: const Color(0xFF10B981),
                                    backgroundColor:
                                        isDark ? scheme.surface : Colors.white,
                                    side: BorderSide(
                                      color: isSelected
                                          ? const Color(0xFF10B981)
                                          : scheme.outlineVariant,
                                    ),
                                    onSelected: (_) =>
                                        _toggleQuickIssue(issueName),
                                  );
                                }).toList(),
                              ),
                            ),
                            if (form.issues.isNotEmpty) ...[
                              const Divider(height: 18),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    List.generate(form.issues.length, (i) {
                                  final iss = form.issues[i];
                                  return InputChip(
                                    backgroundColor: const Color(0xFF10B981)
                                        .withValues(alpha: 0.14),
                                    side: const BorderSide(
                                      color: Color(0xFF10B981),
                                    ),
                                    deleteIconColor: const Color(0xFF047857),
                                    label: Text(
                                      iss.cost != null && iss.cost! > 0
                                          ? '${iss.title} (${iss.cost!.toStringAsFixed(0)} ج.م)'
                                          : iss.title,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? const Color(0xFF6EE7B7)
                                            : const Color(0xFF065F46),
                                      ),
                                    ),
                                    onDeleted: () => notifier.removeIssue(i),
                                  );
                                }),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 4. الملحقات + قطع الغيار
                      LayoutBuilder(
                        builder: (ctx, box) {
                          final wide = box.maxWidth >= 700;
                          final accCard = _SectionCard(
                            icon: Icons.inventory_2_outlined,
                            title: '4. الملحقات المستلمة',
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _quickAccessories.map((acc) {
                                final selected = form.accessories
                                    .any((a) => a.name == acc && a.isIncluded);
                                return FilterChip(
                                  label: Text(acc),
                                  selected: selected,
                                  onSelected: (_) => _toggleQuickAccessory(acc),
                                );
                              }).toList(),
                            ),
                          );

                          final partsCard = _SectionCard(
                            icon: Icons.memory_outlined,
                            title: '5. قطع الغيار (تُخصم تلقائياً من المخزن)',
                            trailing: FilledButton.tonalIcon(
                              onPressed: _openInventoryPicker,
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('من المخزن'),
                            ),
                            child: form.usedItems.isEmpty
                                ? Text(
                                    'اختياري — أي قطعة تختارها ستُخصم من مخزن الصيانة فوراً عند حفظ الإيصال',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  )
                                : Column(
                                    children: List.generate(
                                        form.usedItems.length, (i) {
                                      final u = form.usedItems[i];
                                      return ListTile(
                                        dense: true,
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          '${u.itemName} (×${u.quantity})',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                        subtitle: Text(
                                          'السعر: ${CurrencyFormatter.format(u.customerPartTotal)}',
                                        ),
                                        trailing: IconButton(
                                          icon: const Icon(Icons.delete_outline,
                                              size: 20),
                                          onPressed: () =>
                                              notifier.removeUsedItem(i),
                                        ),
                                      );
                                    }),
                                  ),
                          );

                          if (wide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: accCard),
                                const SizedBox(width: 12),
                                Expanded(child: partsCard),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              accCard,
                              const SizedBox(height: 12),
                              partsCard,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),

                      // 6. الحساب والعربون والضمان (مبسط ومنظم)
                      _SectionCard(
                        icon: Icons.payments_outlined,
                        title: '6. الحساب والعربون والضمان',
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _estimatedCostCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    onChanged: (v) => notifier.setEstimatedCost(
                                        double.tryParse(v) ?? 0),
                                    decoration: const InputDecoration(
                                      labelText: 'الإجمالي',
                                      suffixText: 'ج.م',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _partsCostCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    onChanged: (_) => setState(() {}),
                                    decoration: const InputDecoration(
                                      labelText: 'تكلفة القطع',
                                      suffixText: 'ج.م',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _depositCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    onChanged: (v) => notifier
                                        .setDeposit(double.tryParse(v) ?? 0),
                                    decoration: const InputDecoration(
                                      labelText: 'العربون',
                                      suffixText: 'ج.م',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _discountCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    onChanged: (v) => notifier
                                        .setDiscount(double.tryParse(v) ?? 0),
                                    decoration: const InputDecoration(
                                      labelText: 'الخصم',
                                      suffixText: 'ج.م',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _warrantyCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: (v) => notifier
                                        .setWarrantyDays(int.tryParse(v) ?? 0),
                                    decoration: const InputDecoration(
                                      labelText: 'الضمان (أيام)',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: TextField(
                                    controller: _notesCtrl,
                                    onChanged: (v) =>
                                        notifier.setNotes(v.isEmpty ? null : v),
                                    decoration: const InputDecoration(
                                      labelText: 'ملاحظات داخلية للفني',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              title: const Text(
                                'إيصال تجاري (نسخة واحدة مضغوطة)',
                                style: TextStyle(fontSize: 13),
                              ),
                              value: _isCommercial,
                              onChanged: (v) =>
                                  setState(() => _isCommercial = v ?? false),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? scheme.surfaceContainerHigh
                                    : scheme.primaryContainer
                                        .withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _StatCol(
                                    label: 'الإجمالي',
                                    value: CurrencyFormatter.format(form.total),
                                  ),
                                  _StatCol(
                                    label: 'المدفوع',
                                    value:
                                        CurrencyFormatter.format(form.deposit),
                                  ),
                                  _StatCol(
                                    label: 'المتبقي',
                                    value: CurrencyFormatter.format(
                                        form.remainingAmount),
                                    highlight: true,
                                  ),
                                  _StatCol(
                                    label: 'صافي الربح',
                                    value: CurrencyFormatter.format(netProfit),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // شريط الحفظ والطباعة الفورية الثابت أسفل الشاشة
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(
                top: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.5)),
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: FilledButton.icon(
                  onPressed: wizard.isSubmitting ? null : _handleSubmit,
                  icon: wizard.isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.print_outlined),
                  label: Text(
                    wizard.isSubmitting
                        ? 'جاري الحفظ وطباعة الإيصال...'
                        : 'حفظ وطباعة الإيصال فوراً (80mm)',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    backgroundColor: const Color(0xFF10B981),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  const _StatCol({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: highlight ? 17 : 15,
            fontWeight: FontWeight.w800,
            color: highlight ? scheme.primary : scheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _SuccessScreen extends StatelessWidget {
  const _SuccessScreen({
    required this.receiptNumber,
    required this.onPrintAgain,
    required this.onViewReceipt,
    required this.onNewReceipt,
    required this.onGoHome,
  });

  final String receiptNumber;
  final VoidCallback onPrintAgain;
  final VoidCallback onViewReceipt;
  final VoidCallback onNewReceipt;
  final VoidCallback onGoHome;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.check_circle,
                      size: 72, color: Color(0xFF10B981)),
                  const SizedBox(height: 16),
                  const Text(
                    'تم حفظ وطباعة إيصال الاستلام بنجاح!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    receiptNumber,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: onPrintAgain,
                    icon: const Icon(Icons.print),
                    label: const Text('إعادة طباعة الإيصال 80mm'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: onViewReceipt,
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('تفاصيل الإيصال / إرسال واتساب'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: onNewReceipt,
                    icon: const Icon(Icons.add),
                    label: const Text('استلام جهاز جديد'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onGoHome,
                    child: const Text('الرجوع للرئيسية'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
