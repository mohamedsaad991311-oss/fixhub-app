// lib/features/receiving/presentation/pages/receiving_wizard_page.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/tr.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thermal_receipt_printer.dart';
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
  final _notesCtrl = TextEditingController();

  final _picker = ImagePicker();

  bool _showExtraCustomer = false;
  bool _showSerialImei = false;
  String _selectedIssueCategory = 'الشاشة';
  String _lockType = 'password';

  static const _deviceTypes = [
    {
      'id': 'smartphone',
      'ar': 'موبايل',
      'en': 'Phone',
      'icon': Icons.smartphone
    },
    {'id': 'tablet', 'ar': 'تابلت', 'en': 'Tablet', 'icon': Icons.tablet_mac},
    {'id': 'laptop', 'ar': 'لابتوب', 'en': 'Laptop', 'icon': Icons.laptop_mac},
    {'id': 'smartwatch', 'ar': 'ساعة', 'en': 'Watch', 'icon': Icons.watch},
    {
      'id': 'accessory',
      'ar': 'ملحق',
      'en': 'Accessory',
      'icon': Icons.headphones
    },
    {'id': 'other', 'ar': 'أخرى', 'en': 'Other', 'icon': Icons.devices_other},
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

  String _colorLabel(BuildContext context, String c) {
    const map = {
      'أسود': 'Black',
      'أبيض': 'White',
      'أزرق': 'Blue',
      'فضي': 'Silver',
      'ذهبي': 'Gold',
      'رمادي / جرافيت': 'Gray / Graphite',
      'أخضر': 'Green',
      'بنفسجي': 'Purple',
      'أحمر': 'Red',
      'برونزي / تيتانيوم': 'Bronze / Titanium',
      'أخرى': 'Other',
    };
    return tr(context, c, map[c] ?? c);
  }

  String _categoryLabel(BuildContext context, String cat) {
    const map = {
      'الشاشة': 'Screen',
      'الشحن والبطارية': 'Charging & Battery',
      'الصوت والمايك': 'Audio & Mic',
      'الباور واللوحة': 'Power & Board',
      'الكاميرات': 'Cameras',
      'الشبكة والاتصال': 'Network & Connectivity',
      'الهيكل والأزرار': 'Body & Buttons',
      'سوفت وير': 'Software',
    };
    return tr(context, cat, map[cat] ?? cat);
  }

  String _issueLabel(BuildContext context, String issue) {
    const map = {
      'باغة (زجاج خارجي)': 'Outer Glass',
      'تاتش لا يعمل': 'Touch Not Working',
      'إضاءة شاشة': 'Backlight Issue',
      'بيانات شاشة': 'Display Issue',
      'شاشة كاملة مكسورة': 'Cracked Full Screen',
      'خطوط / بقع بالشاشة': 'Lines / Spots on Screen',
      'فلاتة شاشة': 'Display Flex Cable',
      'سوكيت شحن': 'Charging Port',
      'لا يشحن نهائياً': 'Not Charging',
      'شحن وهمي / بطيء': 'Slow / Fake Charging',
      'تغيير بطارية': 'Battery Replacement',
      'بطارية منفوخة': 'Swollen Battery',
      'آيسي شحن': 'Charging IC',
      'سماعة مكالمات': 'Earpiece Speaker',
      'جرس (سماعة خارجية)': 'Loudspeaker',
      'مايك مكالمات': 'Call Microphone',
      'مايك فيديو': 'Video Microphone',
      'آيسي صوت': 'Audio IC',
      'فاصل باور نهائياً': 'Dead / No Power',
      'واقع في سوائل / مياه': 'Liquid / Water Damage',
      'تهنيج / ريستارت مستمر': 'Freeze / Boot Loop',
      'سخونة عالية': 'Overheating',
      'شورت في البوردة': 'Motherboard Short',
      'معالج / ذاكرة داخلية': 'CPU / Storage',
      'كاميرا خلفية': 'Rear Camera',
      'كاميرا أمامية': 'Front Camera',
      'زجاج عدسة كاميرا': 'Camera Lens Glass',
      'فلاش الكاميرا': 'Camera Flash',
      'لا توجد خدمة / شبكة': 'No Service / Signal',
      'واي فاي / بلوتوث': 'Wi-Fi / Bluetooth',
      'بيت خط (SIM)': 'SIM Tray / Reader',
      'بصمة / Face ID': 'Fingerprint / Face ID',
      'باغة ظهر مكسورة': 'Cracked Back Glass',
      'فريم / هاوسينج كامل': 'Full Frame / Housing',
      'زرار باور': 'Power Button',
      'أزرار الصوت': 'Volume Buttons',
      'سوفت وير / فلاشة': 'Software / Flashing',
      'تخطي حساب (FRP / iCloud)': 'Account Bypass (FRP / iCloud)',
      'استعادة بيانات': 'Data Recovery',
      'تحديث نظام': 'System Update',
    };
    return tr(context, issue, map[issue] ?? issue);
  }

  String _accessoryLabel(BuildContext context, String acc) {
    const map = {
      'جراب': 'Case',
      'كابل شاحن': 'Charging Cable',
      'شاحن كامل': 'Full Charger',
      'كارت ميموري': 'Memory Card',
      'خط': '1 SIM Card',
      'خطين': '2 SIM Cards',
    };
    return tr(context, acc, map[acc] ?? acc);
  }

  @override
  void initState() {
    super.initState();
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
    _notesCtrl.clear();
    ref.read(receivingWizardProvider.notifier).reset();
    ref.read(receivingFormProvider.notifier).setDeviceType('smartphone');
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
        SnackBar(
          content: Text(
            tr(context, 'تعذر فتح الكاميرا أو الملف: $e',
                'Failed to open camera or file: $e'),
          ),
        ),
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
    final currency = tr(context, 'ج.م', 'EGP');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ctx, 'إضافة عطل مخصص', 'Add Custom Issue')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: tr(ctx, 'وصف العطل', 'Issue description'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: costCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr(ctx, 'التكلفة التقديرية (اختياري)',
                    'Estimated cost (optional)'),
                suffixText: currency,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(ctx, 'إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) Navigator.pop(ctx, true);
            },
            child: Text(tr(ctx, 'إضافة', 'Add')),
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
    final searchCtrl = TextEditingController();
    List items = [];
    var loading = true;

    try {
      final res = await Supabase.instance.client
          .from('inventory')
          .select('id, name, name_ar, quantity, cost_price, selling_price')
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
          final q = searchCtrl.text.trim().toLowerCase();
          final filtered = q.isEmpty
              ? items
              : items.where((i) {
                  final n = (i['name'] ?? '').toString().toLowerCase();
                  final na = (i['name_ar'] ?? '').toString().toLowerCase();
                  return n.contains(q) || na.contains(q);
                }).toList();

          return AlertDialog(
            title: Text(tr(ctx, 'اختيار قطعة غيار من مخزن الصيانة',
                'Select Spare Part from Inventory')),
            content: SizedBox(
              width: 440,
              height: 360,
              child: Column(
                children: [
                  TextField(
                    controller: searchCtrl,
                    autofocus: true,
                    onChanged: (_) => setSt(() {}),
                    decoration: InputDecoration(
                      hintText: tr(ctx, 'ابحث باسم قطعة الغيار...',
                          'Search spare part name...'),
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: loading
                        ? const Center(child: CircularProgressIndicator())
                        : filtered.isEmpty
                            ? Center(
                                child: Text(tr(
                                    ctx,
                                    'لا توجد قطع غيار متاحة بالمخزن',
                                    'No spare parts available in inventory')),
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
                                    title: Text(
                                      displayName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                    subtitle: Text(
                                      tr(
                                        ctx,
                                        'المتاح بالمخزن: $qty | السعر: ${CurrencyFormatter.format(sell)}',
                                        'In stock: $qty | Price: ${CurrencyFormatter.format(sell)}',
                                      ),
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
                                                itemName: displayName,
                                                quantity: 1,
                                                unitCost: cost,
                                                sellingPrice: sell,
                                              ),
                                            );
                                        Navigator.pop(ctx);
                                      },
                                      child: Text(tr(ctx, 'إضافة', 'Add')),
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
                child: Text(tr(ctx, 'إغلاق', 'Close')),
              ),
            ],
          );
        },
      ),
    );
    searchCtrl.dispose();
  }

  Future<void> _printReceiptNow(Receipt receipt) async {
    final settings = ref.read(appSettingsNotifierProvider).valueOrNull;
    await ThermalReceiptPrinter.printRepairReceipt(
      receipt: receipt,
      settings: settings,
    );
  }

  Future<void> _handleSubmit() async {
    final form = ref.read(receivingFormProvider);
    if (!form.isStep1Valid) {
      _showErr(tr(context, 'اكتب اسم العميل ورقم التليفون أولاً',
          'Enter customer name and phone first'));
      return;
    }
    if (!form.isStep2Valid) {
      _showErr(tr(context, 'اختر نوع الجهاز وعطل واحد على الأقل',
          'Select device type and at least one issue'));
      return;
    }

    final ok = await ref.read(receivingWizardProvider.notifier).submit();
    if (!mounted) return;

    if (ok) {
      final created = ref.read(receivingWizardProvider).createdReceipt;
      if (created != null) {
        await _printReceiptNow(created);
      }
    } else {
      _showErr(
        ref.read(receivingWizardProvider).errorMessage ??
            tr(context, 'فشل حفظ الإيصال', 'Failed to save receipt'),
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
    final currency = tr(context, 'ج.م', 'EGP');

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

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.home);
            }
          },
        ),
        title: Text(
          tr(context, 'استلام صيانة سريع', 'Quick Repair Receiving'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: _resetAllControllers,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(tr(context, 'تفريغ', 'Clear')),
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
                        title: tr(
                            context, '1. بيانات العميل', '1. Customer Details'),
                        trailing: TextButton.icon(
                          onPressed: () => setState(
                              () => _showExtraCustomer = !_showExtraCustomer),
                          icon: Icon(
                            _showExtraCustomer
                                ? Icons.expand_less
                                : Icons.expand_more,
                            size: 18,
                          ),
                          label: Text(
                              tr(context, 'إيميل وملاحظات', 'Email & Notes')),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _nameCtrl,
                                    onChanged: notifier.setCustomerName,
                                    decoration: InputDecoration(
                                      labelText: tr(context, 'اسم العميل *',
                                          'Customer Name *'),
                                      prefixIcon: const Icon(Icons.person),
                                      border: const OutlineInputBorder(),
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
                                    decoration: InputDecoration(
                                      labelText: tr(context, 'رقم التليفون *',
                                          'Phone Number *'),
                                      prefixIcon: const Icon(Icons.phone),
                                      border: const OutlineInputBorder(),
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
                                      decoration: InputDecoration(
                                        labelText: tr(
                                            context,
                                            'البريد الإلكتروني (اختياري)',
                                            'Email (optional)'),
                                        prefixIcon:
                                            const Icon(Icons.email_outlined),
                                        border: const OutlineInputBorder(),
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
                                      decoration: InputDecoration(
                                        labelText: tr(
                                            context,
                                            'ملاحظات العميل (اختياري)',
                                            'Customer notes (optional)'),
                                        prefixIcon:
                                            const Icon(Icons.note_outlined),
                                        border: const OutlineInputBorder(),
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
                        title: tr(context, '2. بيانات الجهاز والحالة',
                            '2. Device Details & Condition'),
                        trailing: TextButton.icon(
                          onPressed: () => setState(
                              () => _showSerialImei = !_showSerialImei),
                          icon: Icon(
                            _showSerialImei
                                ? Icons.expand_less
                                : Icons.qr_code_2,
                            size: 18,
                          ),
                          label: Text(
                              tr(context, 'IMEI / السيريال', 'IMEI / Serial')),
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
                                  label: Text(
                                    tr(context, t['ar'] as String,
                                        t['en'] as String),
                                  ),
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
                                  decoration: InputDecoration(
                                    labelText: tr(context, 'الماركة', 'Brand'),
                                    border: const OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                  items: _brands
                                      .map((b) => DropdownMenuItem(
                                            value: b,
                                            child: Text(
                                              b == 'أخرى'
                                                  ? tr(context, 'أخرى', 'Other')
                                                  : b,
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

                                final modelField = TextField(
                                  controller: _modelCtrl,
                                  onChanged: (v) => notifier
                                      .setDeviceModel(v.isEmpty ? null : v),
                                  decoration: InputDecoration(
                                    labelText: tr(context, 'الموديل (يدوي)',
                                        'Model (manual)'),
                                    hintText: tr(
                                        context,
                                        'مثال: iPhone 13 Pro / A54',
                                        'e.g. iPhone 13 Pro / A54'),
                                    border: const OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                );

                                final colorField =
                                    DropdownButtonFormField<String>(
                                  initialValue:
                                      _colors.contains(form.deviceColor)
                                          ? form.deviceColor
                                          : null,
                                  decoration: InputDecoration(
                                    labelText: tr(context, 'اللون', 'Color'),
                                    border: const OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                  items: _colors
                                      .map((c) => DropdownMenuItem(
                                            value: c,
                                            child:
                                                Text(_colorLabel(context, c)),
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
                                      decoration: InputDecoration(
                                        labelText: tr(context, 'IMEI (اختياري)',
                                            'IMEI (optional)'),
                                        border: const OutlineInputBorder(),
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
                                      decoration: InputDecoration(
                                        labelText: tr(
                                            context,
                                            'السيريال (اختياري)',
                                            'Serial (optional)'),
                                        border: const OutlineInputBorder(),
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
                                  segments: [
                                    ButtonSegment(
                                        value: 'password',
                                        label: Text(tr(
                                            context, 'باسوورد', 'Password'))),
                                    const ButtonSegment(
                                        value: 'pin', label: Text('PIN')),
                                    ButtonSegment(
                                        value: 'pattern',
                                        label: Text(
                                            tr(context, 'نمط', 'Pattern'))),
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
                                          decoration: InputDecoration(
                                            labelText: tr(
                                                context,
                                                'وصف / أرقام النمط (1-9)',
                                                'Pattern numbers (1-9)'),
                                            hintText: tr(
                                                context,
                                                'مثال: 1-4-7-8-9',
                                                'e.g. 1-4-7-8-9'),
                                            border: const OutlineInputBorder(),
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
                                                ? tr(context, 'رمز PIN',
                                                    'PIN Code')
                                                : tr(context, 'كلمة السر',
                                                    'Password'),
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
                                    decoration: InputDecoration(
                                      labelText: tr(
                                        context,
                                        'وصف الحالة الظاهرية (خدوش / كسر...)',
                                        'Physical condition (scratches / cracks...)',
                                      ),
                                      border: const OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filledTonal(
                                  tooltip: tr(context, 'التقاط صورة بالكاميرا',
                                      'Take photo with camera'),
                                  onPressed: () =>
                                      _pickPhoto(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt),
                                ),
                                const SizedBox(width: 4),
                                IconButton.outlined(
                                  tooltip: tr(
                                      context,
                                      'اختيار صورة من الجهاز / الكمبيوتر',
                                      'Choose image from device'),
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

                      // 3. الأعطال المتقسمة (بألوان متباينة ومريحة للعين)
                      _SectionCard(
                        icon: Icons.build_circle_outlined,
                        title: tr(
                          context,
                          '3. الأعطال (${form.issues.length}) *',
                          '3. Issues (${form.issues.length}) *',
                        ),
                        trailing: TextButton.icon(
                          onPressed: _openCustomIssueDialog,
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(tr(context, 'عطل مخصص', 'Custom Issue')),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // ─── شريط أقسام الأعطال ───
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: _issueCategories.keys.map((cat) {
                                  final active = _selectedIssueCategory == cat;
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: ChoiceChip(
                                      label: Text(
                                        _categoryLabel(context, cat),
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

                            // ─── حاوية اختيارات الأعطال بخلفية منفصلة عن الشاشة ───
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
                                      _issueLabel(context, issueName),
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

                            // ─── الأعطال المضافة فعلياً للإيصال ───
                            if (form.issues.isNotEmpty) ...[
                              const Divider(height: 18),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    List.generate(form.issues.length, (i) {
                                  final iss = form.issues[i];
                                  final labelText =
                                      _issueLabel(context, iss.title);
                                  return InputChip(
                                    backgroundColor: const Color(0xFF10B981)
                                        .withValues(alpha: 0.14),
                                    side: const BorderSide(
                                      color: Color(0xFF10B981),
                                    ),
                                    deleteIconColor: const Color(0xFF047857),
                                    label: Text(
                                      iss.cost != null && iss.cost! > 0
                                          ? '$labelText (${iss.cost!.toStringAsFixed(0)} $currency)'
                                          : labelText,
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
                            title: tr(context, '4. الملحقات المستلمة',
                                '4. Received Accessories'),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _quickAccessories.map((acc) {
                                final selected = form.accessories
                                    .any((a) => a.name == acc && a.isIncluded);
                                return FilterChip(
                                  label: Text(_accessoryLabel(context, acc)),
                                  selected: selected,
                                  onSelected: (_) => _toggleQuickAccessory(acc),
                                );
                              }).toList(),
                            ),
                          );

                          final partsCard = _SectionCard(
                            icon: Icons.memory_outlined,
                            title: tr(
                              context,
                              '5. قطع الغيار (تُخصم تلقائياً من المخزن)',
                              '5. Spare Parts (auto-deducted from stock)',
                            ),
                            trailing: FilledButton.tonalIcon(
                              onPressed: _openInventoryPicker,
                              icon: const Icon(Icons.add, size: 18),
                              label:
                                  Text(tr(context, 'من المخزن', 'From Stock')),
                            ),
                            child: form.usedItems.isEmpty
                                ? Text(
                                    tr(
                                      context,
                                      'اختياري — أي قطعة تختارها ستُخصم من مخزن الصيانة فوراً عند حفظ الإيصال',
                                      'Optional — any selected part is deducted from stock upon saving the receipt',
                                    ),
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
                                          tr(
                                            context,
                                            'السعر: ${CurrencyFormatter.format(u.customerPartTotal)}',
                                            'Price: ${CurrencyFormatter.format(u.customerPartTotal)}',
                                          ),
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

                      // 6. الحساب والعربون والضمان
                      _SectionCard(
                        icon: Icons.payments_outlined,
                        title: tr(context, '6. الحساب والعربون والضمان',
                            '6. Pricing, Deposit & Warranty'),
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
                                    decoration: InputDecoration(
                                      labelText: tr(
                                          context,
                                          'تكلفة الصيانة / المصنعية',
                                          'Repair / Labor Cost'),
                                      suffixText: currency,
                                      border: const OutlineInputBorder(),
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
                                    decoration: InputDecoration(
                                      labelText: tr(context, 'العربون المدفوع',
                                          'Deposit Paid'),
                                      suffixText: currency,
                                      border: const OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _discountCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    onChanged: (v) => notifier
                                        .setDiscount(double.tryParse(v) ?? 0),
                                    decoration: InputDecoration(
                                      labelText:
                                          tr(context, 'الخصم', 'Discount'),
                                      suffixText: currency,
                                      border: const OutlineInputBorder(),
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
                                    controller: _warrantyCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: (v) => notifier
                                        .setWarrantyDays(int.tryParse(v) ?? 0),
                                    decoration: InputDecoration(
                                      labelText: tr(context, 'الضمان (أيام)',
                                          'Warranty (days)'),
                                      border: const OutlineInputBorder(),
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
                                    decoration: InputDecoration(
                                      labelText: tr(
                                          context,
                                          'ملاحظات داخلية للفني',
                                          'Internal notes for technician'),
                                      border: const OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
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
                                    label: tr(context, 'الإجمالي', 'Total'),
                                    value: CurrencyFormatter.format(form.total),
                                  ),
                                  _StatCol(
                                    label: tr(context, 'المدفوع', 'Paid'),
                                    value:
                                        CurrencyFormatter.format(form.deposit),
                                  ),
                                  _StatCol(
                                    label: tr(context, 'المتبقي', 'Remaining'),
                                    value: CurrencyFormatter.format(
                                        form.remainingAmount),
                                    highlight: true,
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
                        ? tr(context, 'جاري الحفظ وطباعة الإيصال...',
                            'Saving & printing receipt...')
                        : tr(context, 'حفظ وطباعة الإيصال فوراً (80mm)',
                            'Save & Print Receipt Now (80mm)'),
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
                  Text(
                    tr(
                      context,
                      'تم حفظ وطباعة إيصال الاستلام بنجاح!',
                      'Receiving receipt saved & printed successfully!',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 21, fontWeight: FontWeight.w800),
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
                    label: Text(tr(context, 'إعادة طباعة الإيصال 80mm',
                        'Reprint 80mm Receipt')),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: onViewReceipt,
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: Text(tr(context, 'تفاصيل الإيصال / إرسال واتساب',
                        'Receipt Details / Send WhatsApp')),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: onNewReceipt,
                    icon: const Icon(Icons.add),
                    label: Text(
                        tr(context, 'استلام جهاز جديد', 'Receive New Device')),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onGoHome,
                    child: Text(tr(context, 'الرجوع للرئيسية', 'Back to Home')),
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
