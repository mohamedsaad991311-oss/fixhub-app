// lib/features/receiving/presentation/widgets/step_2_device.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/services/inventory_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../receipts/data/models/receipt.dart';
import '../../../settings/data/models/app_settings.dart';
import '../providers/receiving_form_provider.dart';

class Step2Device extends ConsumerStatefulWidget {
  const Step2Device({super.key});

  @override
  ConsumerState<Step2Device> createState() => _Step2DeviceState();
}

class _Step2DeviceState extends ConsumerState<Step2Device> {
  late final TextEditingController _brandController;
  late final TextEditingController _modelController;
  late final TextEditingController _imeiController;
  late final TextEditingController _serialController;
  late final TextEditingController _colorController;
  late final TextEditingController _passwordController;
  late final TextEditingController _patternController;
  late final TextEditingController _conditionController;

  String? _deviceType;
  String _lockType = 'password';

  static const List<_DeviceType> _deviceTypes = [
    _DeviceType(id: 'smartphone', label: 'موبايل', icon: Icons.smartphone),
    _DeviceType(id: 'tablet', label: 'تابلت', icon: Icons.tablet_mac),
    _DeviceType(id: 'laptop', label: 'لابتوب', icon: Icons.laptop_mac),
    _DeviceType(id: 'smartwatch', label: 'ساعة', icon: Icons.watch),
    _DeviceType(id: 'accessory', label: 'ملحق', icon: Icons.headphones),
    _DeviceType(id: 'other', label: 'أخرى', icon: Icons.devices_other),
  ];

  @override
  void initState() {
    super.initState();
    final form = ref.read(receivingFormProvider);
    _deviceType = form.deviceType;
    _lockType = form.lockType ?? 'password';
    _brandController = TextEditingController(text: form.deviceBrand ?? '');
    _modelController = TextEditingController(text: form.deviceModel ?? '');
    _imeiController = TextEditingController(text: form.deviceImei ?? '');
    _serialController = TextEditingController(text: form.deviceSerial ?? '');
    _colorController = TextEditingController(text: form.deviceColor ?? '');
    _passwordController =
        TextEditingController(text: form.devicePassword ?? '');
    _patternController =
        TextEditingController(text: form.lockPatternImage ?? '');
    _conditionController =
        TextEditingController(text: form.conditionNotes ?? '');
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _imeiController.dispose();
    _serialController.dispose();
    _colorController.dispose();
    _passwordController.dispose();
    _patternController.dispose();
    _conditionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final form = ref.watch(receivingFormProvider);
    final settingsAsync = ref.watch(appSettingsNotifierProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ═══ 1) نوع الجهاز ═══
          _SectionHeader(
            icon: Icons.devices_outlined,
            title: 'نوع الجهاز',
            subtitle: 'اختر نوع الجهاز (مطلوب)',
            scheme: scheme,
          ),
          const SizedBox(height: AppSizes.spaceSmMd),
          _DeviceTypeGrid(
            types: _deviceTypes,
            selectedId: _deviceType,
            onSelect: (id) {
              setState(() => _deviceType = id);
              ref.read(receivingFormProvider.notifier).setDeviceType(id);
            },
            scheme: scheme,
            isDark: isDark,
          ),

          const SizedBox(height: AppSizes.spaceLg),

          // ═══ 2) تفاصيل الجهاز ═══
          _SectionHeader(
            icon: Icons.info_outline,
            title: 'تفاصيل الجهاز',
            subtitle: 'الماركة والموديل (اختياري)',
            scheme: scheme,
          ),
          const SizedBox(height: AppSizes.spaceSmMd),

          Row(
            children: [
              Expanded(
                child: _textField(
                  controller: _brandController,
                  label: 'الماركة',
                  hint: 'Apple, Samsung...',
                  icon: Icons.branding_watermark_outlined,
                  scheme: scheme,
                  isDark: isDark,
                  onChanged: (v) => _setNullable(
                    v,
                    ref.read(receivingFormProvider.notifier).setDeviceBrand,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.spaceSmMd),
              Expanded(
                child: _textField(
                  controller: _modelController,
                  label: 'الموديل',
                  hint: 'iPhone 15, S24...',
                  icon: Icons.phone_iphone_outlined,
                  scheme: scheme,
                  isDark: isDark,
                  onChanged: (v) => _setNullable(
                    v,
                    ref.read(receivingFormProvider.notifier).setDeviceModel,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceMd),

          _textField(
            controller: _imeiController,
            label: 'IMEI',
            hint: '15 رقم (اختياري)',
            icon: Icons.qr_code_outlined,
            scheme: scheme,
            isDark: isDark,
            keyboardType: TextInputType.number,
            onChanged: (v) => _setNullable(
              v,
              ref.read(receivingFormProvider.notifier).setDeviceImei,
            ),
          ),
          const SizedBox(height: AppSizes.spaceMd),

          Row(
            children: [
              Expanded(
                child: _textField(
                  controller: _serialController,
                  label: 'السيريال',
                  hint: 'Serial (اختياري)',
                  icon: Icons.confirmation_number_outlined,
                  scheme: scheme,
                  isDark: isDark,
                  onChanged: (v) => _setNullable(
                    v,
                    ref.read(receivingFormProvider.notifier).setDeviceSerial,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.spaceSmMd),
              Expanded(
                child: _textField(
                  controller: _colorController,
                  label: 'اللون',
                  hint: 'Black, White...',
                  icon: Icons.palette_outlined,
                  scheme: scheme,
                  isDark: isDark,
                  onChanged: (v) => _setNullable(
                    v,
                    ref.read(receivingFormProvider.notifier).setDeviceColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceLg),

          // ═══ 3) قفل الجهاز ═══
          _SectionHeader(
            icon: Icons.lock_outline,
            title: 'قفل الجهاز',
            subtitle: 'نوع القفل المطلوب لفتح الجهاز',
            scheme: scheme,
          ),
          const SizedBox(height: AppSizes.spaceSmMd),
          _LockSelector(
            selectedType: _lockType,
            onChanged: (val) {
              setState(() => _lockType = val);
              ref.read(receivingFormProvider.notifier).setLockType(val);
            },
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: AppSizes.spaceSmMd),

          if (_lockType == 'pattern')
            _textField(
              controller: _patternController,
              label: 'صورة النمط (اسم الملف أو الرابط)',
              hint: 'pattern_image.png',
              icon: Icons.gesture,
              scheme: scheme,
              isDark: isDark,
              onChanged: (v) => _setNullable(
                v,
                ref.read(receivingFormProvider.notifier).setLockPatternImage,
              ),
            )
          else
            _textField(
              controller: _passwordController,
              label: _lockType == 'pin'
                  ? 'رمز PIN (أرقام فقط)'
                  : 'كلمة السر (حروف وأرقام)',
              hint: '****',
              icon: Icons.password,
              scheme: scheme,
              isDark: isDark,
              keyboardType: _lockType == 'pin'
                  ? TextInputType.number
                  : TextInputType.text,
              onChanged: (v) => _setNullable(
                v,
                ref.read(receivingFormProvider.notifier).setDevicePassword,
              ),
            ),

          const SizedBox(height: AppSizes.spaceLg),

          // ═══ 4) حالة الجهاز الظاهرية ═══
          _SectionHeader(
            icon: Icons.visibility_outlined,
            title: 'حالة الجهاز الظاهرية',
            subtitle: 'الخدوش أو الكسور (اختياري)',
            scheme: scheme,
          ),
          const SizedBox(height: AppSizes.spaceSmMd),
          _textField(
            controller: _conditionController,
            label: 'وصف الحالة',
            hint: 'خدوش، كسر شاشة، انبعاج...',
            icon: Icons.edit_note,
            scheme: scheme,
            isDark: isDark,
            maxLines: 2,
            onChanged: (v) => _setNullable(
              v,
              ref.read(receivingFormProvider.notifier).setConditionNotes,
            ),
          ),

          const SizedBox(height: AppSizes.spaceLg),

          // ═══ 5) الأعطال ═══
          _SectionHeader(
            icon: Icons.build_outlined,
            title: 'الأعطال',
            subtitle: 'أضف عطل واحد على الأقل (مطلوب)',
            scheme: scheme,
            trailing: _AddButton(
              label: 'إضافة عطل',
              onTap: () => _openIssueDialog(context),
              scheme: scheme,
            ),
          ),
          const SizedBox(height: AppSizes.spaceSmMd),

          if (settingsAsync.valueOrNull?.issueTemplates.isNotEmpty == true) ...[
            Wrap(
              spacing: AppSizes.spaceSm,
              runSpacing: AppSizes.spaceSm,
              children:
                  settingsAsync.valueOrNull!.issueTemplates.map((template) {
                return ActionChip(
                  avatar: const Icon(Icons.add_circle_outline, size: 18),
                  label: Text(template.title),
                  onPressed: () {
                    final issues = ref.read(receivingFormProvider).issues;
                    final exists = issues.any(
                      (issue) =>
                          issue.title.trim().toLowerCase() ==
                          template.title.trim().toLowerCase(),
                    );

                    if (exists) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('العطل مضاف بالفعل'),
                        ),
                      );
                      return;
                    }

                    ref.read(receivingFormProvider.notifier).addIssue(
                          ReceiptIssue(
                            title: template.title,
                            description: template.description,
                            cost: template.estimatedCost,
                          ),
                        );
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSizes.spaceSmMd),
          ],

          if (form.issues.isEmpty)
            _EmptyIssues(scheme: scheme)
          else
            ...List.generate(
              form.issues.length,
              (i) => _IssueTile(
                issue: form.issues[i],
                index: i,
                onDelete: () =>
                    ref.read(receivingFormProvider.notifier).removeIssue(i),
                onEdit: () => _openIssueDialog(context, editIndex: i),
                scheme: scheme,
                isDark: isDark,
              ),
            ),

          const SizedBox(height: AppSizes.spaceLg),

          // ═══ 6) الملحقات ═══
          _SectionHeader(
            icon: Icons.inventory_2_outlined,
            title: 'الملحقات',
            subtitle: 'اللي العميل سلّمه مع الجهاز (اختياري)',
            scheme: scheme,
            trailing: _AddButton(
              label: 'إضافة ملحق',
              onTap: () => _openAccessoryDialog(context),
              scheme: scheme,
            ),
          ),
          const SizedBox(height: AppSizes.spaceSmMd),

          if (form.accessories.isEmpty)
            _EmptyAccessories(scheme: scheme)
          else
            Wrap(
              spacing: AppSizes.spaceSm,
              runSpacing: AppSizes.spaceSm,
              children: List.generate(
                form.accessories.length,
                (i) => _AccessoryChip(
                  accessory: form.accessories[i],
                  onToggle: () => ref
                      .read(receivingFormProvider.notifier)
                      .toggleAccessory(i),
                  onDelete: () => ref
                      .read(receivingFormProvider.notifier)
                      .removeAccessory(i),
                  scheme: scheme,
                ),
              ),
            ),

          const SizedBox(height: AppSizes.spaceLg),

          // ═══ 7) قطع الغيار المستخدمة ═══
          _SectionHeader(
            icon: Icons.settings_outlined,
            title: 'قطع الغيار المستخدمة',
            subtitle: 'القطع اللي هتستخدمها من المخزن (اختياري)',
            scheme: scheme,
            trailing: _AddButton(
              label: 'إضافة قطعة',
              onTap: () => _openInventoryPicker(context),
              scheme: scheme,
            ),
          ),
          const SizedBox(height: AppSizes.spaceSmMd),

          if (form.usedItems.isEmpty)
            _EmptyUsedItems(scheme: scheme)
          else
            ...List.generate(
              form.usedItems.length,
              (i) => _UsedItemTile(
                item: form.usedItems[i],
                index: i,
                onDelete: () =>
                    ref.read(receivingFormProvider.notifier).removeUsedItem(i),
                onQuantityChanged: (qty) => ref
                    .read(receivingFormProvider.notifier)
                    .updateUsedItemQuantity(i, qty),
                scheme: scheme,
                isDark: isDark,
              ),
            ),

          const SizedBox(height: AppSizes.spaceLg),

          // ═══ 8) أجهزة إضافية في نفس الإيصال ═══
          _SectionHeader(
            icon: Icons.add_to_queue_outlined,
            title: 'أجهزة إضافية (اختياري)',
            subtitle: 'لو العميل سلّم أكتر من جهاز في نفس الإيصال',
            scheme: scheme,
            trailing: _AddButton(
              label: 'إضافة جهاز',
              onTap: () => _openExtraDeviceDialog(context),
              scheme: scheme,
            ),
          ),
          const SizedBox(height: AppSizes.spaceSmMd),

          if (form.extraDevices.isEmpty)
            _EmptyExtraDevices(scheme: scheme)
          else
            ...List.generate(
              form.extraDevices.length,
              (i) => _ExtraDeviceTile(
                device: form.extraDevices[i],
                index: i,
                onEdit: () => _openExtraDeviceDialog(context, editIndex: i),
                onDelete: () => ref
                    .read(receivingFormProvider.notifier)
                    .removeExtraDevice(i),
                scheme: scheme,
                isDark: isDark,
              ),
            ),
        ],
      ),
    );
  }

  // ─── Helpers ───

  void _setNullable(String v, void Function(String?) setter) {
    if (v.trim().isEmpty) {
      setter(null);
    } else {
      setter(v);
    }
  }

  InputDecoration _inputDeco({
    required ColorScheme scheme,
    required bool isDark,
    required String label,
    String? hint,
    IconData? icon,
    bool alignLabelWithHint = false,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null ? Icon(icon, size: AppSizes.iconSm) : null,
      alignLabelWithHint: alignLabelWithHint,
      filled: true,
      fillColor:
          isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        borderSide:
            BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        borderSide:
            BorderSide(color: scheme.primary, width: AppSizes.borderMedium),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSizes.spaceMd,
        vertical: AppSizes.spaceSmMd,
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required ColorScheme scheme,
    required bool isDark,
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: _inputDeco(
        scheme: scheme,
        isDark: isDark,
        label: label,
        hint: hint,
        icon: icon,
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }

  // ─── Extra Device Dialog ───

  Future<void> _openExtraDeviceDialog(
    BuildContext context, {
    int? editIndex,
  }) async {
    final existing = editIndex != null
        ? ref.read(receivingFormProvider).extraDevices[editIndex]
        : null;

    final brandCtrl = TextEditingController(text: existing?.deviceBrand ?? '');
    final modelCtrl = TextEditingController(text: existing?.deviceModel ?? '');
    final colorCtrl = TextEditingController(text: existing?.deviceColor ?? '');
    final issueCtrl = TextEditingController(text: existing?.issueText ?? '');
    final accCtrl =
        TextEditingController(text: existing?.accessoriesText ?? '');
    final costCtrl = TextEditingController(
      text: (existing != null && existing.cost > 0)
          ? existing.cost.toStringAsFixed(0)
          : '',
    );

    final result = await showDialog<ReceiptDevice>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(editIndex == null ? 'إضافة جهاز آخر' : 'تعديل الجهاز'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: brandCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'الماركة',
                  hintText: 'Samsung, Apple, Oppo...',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: modelCtrl,
                decoration: const InputDecoration(
                  labelText: 'الموديل',
                  hintText: 'A15, iPhone 13...',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: colorCtrl,
                decoration: const InputDecoration(
                  labelText: 'اللون (اختياري)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: issueCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'العطل',
                  hintText: 'شاشة، بطارية، شحن...',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: accCtrl,
                decoration: const InputDecoration(
                  labelText: 'الملحقات (اختياري)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: costCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'التكلفة التقديرية',
                  hintText: '0',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final brand = brandCtrl.text.trim();
              final model = modelCtrl.text.trim();
              final issue = issueCtrl.text.trim();
              if (brand.isEmpty && model.isEmpty && issue.isEmpty) return;

              final device = ReceiptDevice(
                deviceBrand: brand.isEmpty ? null : brand,
                deviceModel: model.isEmpty ? null : model,
                deviceColor:
                    colorCtrl.text.trim().isEmpty ? null : colorCtrl.text.trim(),
                issueText: issue.isEmpty ? null : issue,
                accessoriesText:
                    accCtrl.text.trim().isEmpty ? null : accCtrl.text.trim(),
                cost: double.tryParse(costCtrl.text.trim()) ?? 0,
              );
              Navigator.pop(ctx, device);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    brandCtrl.dispose();
    modelCtrl.dispose();
    colorCtrl.dispose();
    issueCtrl.dispose();
    accCtrl.dispose();
    costCtrl.dispose();

    if (result == null || !mounted) return;
    final notifier = ref.read(receivingFormProvider.notifier);
    if (editIndex == null) {
      notifier.addExtraDevice(result);
    } else {
      notifier.updateExtraDevice(editIndex, result);
    }
  }

  // ─── Issue Dialog ───

  Future<void> _openIssueDialog(BuildContext context, {int? editIndex}) async {
    final existing = editIndex != null
        ? ref.read(receivingFormProvider).issues[editIndex]
        : null;

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final costCtrl = TextEditingController(
      text: existing?.cost != null ? existing!.cost!.toStringAsFixed(0) : '',
    );

    bool saveAsTemplate = false;

    final result = await showDialog<ReceiptIssue>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(editIndex == null ? 'إضافة عطل' : 'تعديل العطل'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'وصف العطل',
                    hintText: 'مثال: شاشة مكسورة',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'تفاصيل (اختياري)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: costCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'التكلفة التقديرية (اختياري)',
                    hintText: '0',
                  ),
                ),
                if (editIndex == null)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: saveAsTemplate,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('حفظ في قائمة الأعطال السريعة'),
                    onChanged: (value) {
                      setDialogState(() {
                        saveAsTemplate = value ?? false;
                      });
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;

                final cost = double.tryParse(costCtrl.text.trim());
                final issue = ReceiptIssue(
                  title: title,
                  description: descCtrl.text.trim().isEmpty
                      ? null
                      : descCtrl.text.trim(),
                  cost: cost,
                );

                Navigator.pop(ctx, issue);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    titleCtrl.dispose();
    descCtrl.dispose();
    costCtrl.dispose();

    if (result == null || !mounted) return;

    final notifier = ref.read(receivingFormProvider.notifier);

    if (editIndex == null) {
      notifier.addIssue(result);
    } else {
      notifier.updateIssue(editIndex, result);
    }

    if (editIndex != null || !saveAsTemplate) return;

    final settings = ref.read(appSettingsNotifierProvider).valueOrNull;

    if (settings == null) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تحميل الإعدادات، لم يتم حفظ العطل في القائمة'),
        ),
      );
      return;
    }

    final alreadyExists = settings.issueTemplates.any(
      (template) =>
          template.title.trim().toLowerCase() ==
          result.title.trim().toLowerCase(),
    );

    if (alreadyExists) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('العطل موجود بالفعل في القائمة السريعة'),
        ),
      );
      return;
    }

    final updatedTemplates = [
      ...settings.issueTemplates,
      IssueTemplate(
        title: result.title,
        description: result.description,
        estimatedCost: result.cost,
      ),
    ];

    final saved = await ref.read(appSettingsNotifierProvider.notifier).patch(
          (current) => current.copyWith(
            issueTemplates: updatedTemplates,
          ),
        );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'تم حفظ العطل في القائمة السريعة'
              : 'تعذر حفظ العطل، حاول مرة أخرى',
        ),
      ),
    );
  }

  // ─── Accessory Dialog ───

  Future<void> _openAccessoryDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة ملحق'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'اسم الملحق',
            hintText: 'مثال: شاحن، سماعة، جراب',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx, name);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();

    if (result == null || !mounted) return;

    ref
        .read(receivingFormProvider.notifier)
        .addAccessory(ReceiptAccessory(name: result));
  }

  // ─── Inventory Picker ───

  Future<void> _openInventoryPicker(BuildContext context) async {
    final result = await showModalBottomSheet<UsedInventoryItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => const _InventoryPickerSheet(),
    );

    if (result != null && mounted) {
      ref.read(receivingFormProvider.notifier).addUsedItem(result);
    }
  }
}

// ═══════════════════════════════════════════════════════════
//  EXTRA DEVICE TILE & EMPTY STATE
// ═══════════════════════════════════════════════════════════

class _ExtraDeviceTile extends StatelessWidget {
  const _ExtraDeviceTile({
    required this.device,
    required this.index,
    required this.onEdit,
    required this.onDelete,
    required this.scheme,
    required this.isDark,
  });

  final ReceiptDevice device;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ColorScheme scheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.spaceSm),
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            alignment: Alignment.center,
            child: Text(
              '${index + 2}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: scheme.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  device.fullName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                if (device.issueText?.isNotEmpty == true) ...[
                  const SizedBox(height: 2),
                  Text(
                    device.issueText!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (device.cost > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(device.cost),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: scheme.onSurfaceVariant,
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 18),
            color: scheme.error,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _EmptyExtraDevices extends StatelessWidget {
  const _EmptyExtraDevices({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.add_to_queue_outlined,
            size: 24,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Text(
              'لا توجد أجهزة إضافية في هذا الإيصال',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  LOCK SELECTOR
// ═══════════════════════════════════════════════════════════

class _LockSelector extends StatelessWidget {
  const _LockSelector({
    required this.selectedType,
    required this.onChanged,
    required this.scheme,
    required this.isDark,
  });

  final String selectedType;
  final ValueChanged<String> onChanged;
  final ColorScheme scheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(
          value: 'pin',
          label: Text('PIN'),
          icon: Icon(Icons.pin),
        ),
        ButtonSegment(
          value: 'pattern',
          label: Text('نمط'),
          icon: Icon(Icons.gesture),
        ),
        ButtonSegment(
          value: 'password',
          label: Text('باسورد'),
          icon: Icon(Icons.key),
        ),
      ],
      selected: {selectedType},
      onSelectionChanged: (Set<String> newSelection) {
        onChanged(newSelection.first);
      },
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary.withValues(alpha: 0.2);
          }
          return isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLow;
        }),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  DEVICE TYPE GRID
// ═══════════════════════════════════════════════════════════

class _DeviceType {
  const _DeviceType({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

class _DeviceTypeGrid extends StatelessWidget {
  const _DeviceTypeGrid({
    required this.types,
    required this.selectedId,
    required this.onSelect,
    required this.scheme,
    required this.isDark,
  });

  final List<_DeviceType> types;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final ColorScheme scheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth < 500 ? 3 : 6;

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: cols,
          crossAxisSpacing: AppSizes.spaceSm,
          mainAxisSpacing: AppSizes.spaceSm,
          childAspectRatio: 1,
          children: types.map((t) {
            final selected = t.id == selectedId;

            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onSelect(t.id),
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.primary.withValues(alpha: 0.15)
                        : (isDark
                            ? scheme.surfaceContainerHigh
                            : scheme.surfaceContainerLow),
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                    border: Border.all(
                      color: selected
                          ? scheme.primary
                          : scheme.outlineVariant.withValues(alpha: 0.5),
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        t.icon,
                        size: 26,
                        color:
                            selected ? scheme.primary : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? scheme.primary : scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  SECTION HEADER
// ═══════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.scheme,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final ColorScheme scheme;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
          child: Icon(icon, color: scheme.primary, size: 22),
        ),
        const SizedBox(width: AppSizes.spaceSmMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  ADD BUTTON
// ═══════════════════════════════════════════════════════════

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.label,
    required this.onTap,
    required this.scheme,
  });

  final String label;
  final VoidCallback onTap;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(Icons.add, size: 18, color: scheme.primary),
      label: Text(
        label,
        style: TextStyle(fontSize: 13, color: scheme.primary),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  ISSUE TILE
// ═══════════════════════════════════════════════════════════

class _IssueTile extends StatelessWidget {
  const _IssueTile({
    required this.issue,
    required this.index,
    required this.onDelete,
    required this.onEdit,
    required this.scheme,
    required this.isDark,
  });

  final ReceiptIssue issue;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final ColorScheme scheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.spaceSm),
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            alignment: Alignment.center,
            child: Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: scheme.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  issue.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                if (issue.description != null &&
                    issue.description!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    issue.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (issue.cost != null && issue.cost! > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(issue.cost),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: scheme.onSurfaceVariant,
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 18),
            color: scheme.error,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  EMPTY STATES
// ═══════════════════════════════════════════════════════════

class _EmptyIssues extends StatelessWidget {
  const _EmptyIssues({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.build_outlined,
            size: 32,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 8),
          Text(
            'لم تُضف أي أعطال بعد',
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAccessories extends StatelessWidget {
  const _EmptyAccessories({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 24,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Text(
              'لا توجد ملحقات مسجّلة',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyUsedItems extends StatelessWidget {
  const _EmptyUsedItems({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.settings_outlined,
            size: 24,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Text(
              'لا توجد قطع غيار مستخدمة',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  ACCESSORY CHIP
// ═══════════════════════════════════════════════════════════

class _AccessoryChip extends StatelessWidget {
  const _AccessoryChip({
    required this.accessory,
    required this.onToggle,
    required this.onDelete,
    required this.scheme,
  });

  final ReceiptAccessory accessory;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final included = accessory.isIncluded;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.spaceSmMd,
        vertical: AppSizes.spaceSm,
      ),
      decoration: BoxDecoration(
        color: included
            ? scheme.primary.withValues(alpha: 0.12)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(
          color: included
              ? scheme.primary.withValues(alpha: 0.4)
              : scheme.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onToggle,
            child: Icon(
              included ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 18,
              color: included ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            accessory.name,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: included ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onDelete,
            child: Icon(
              Icons.close,
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  USED ITEM TILE
// ═══════════════════════════════════════════════════════════

class _UsedItemTile extends StatelessWidget {
  const _UsedItemTile({
    required this.item,
    required this.index,
    required this.onDelete,
    required this.onQuantityChanged,
    required this.scheme,
    required this.isDark,
  });

  final UsedInventoryItem item;
  final int index;
  final VoidCallback onDelete;
  final ValueChanged<int> onQuantityChanged;
  final ColorScheme scheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.spaceSm),
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            alignment: Alignment.center,
            child: Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: scheme.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.itemName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'سعر البيع للعميل: ${CurrencyFormatter.format(item.sellingPrice)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                onPressed: item.quantity > 1
                    ? () => onQuantityChanged(item.quantity - 1)
                    : null,
              ),
              Text(
                '${item.quantity}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 20),
                onPressed: () => onQuantityChanged(item.quantity + 1),
              ),
            ],
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 18),
            color: scheme.error,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  INVENTORY PICKER SHEET
// ═══════════════════════════════════════════════════════════

class _InventoryPickerSheet extends ConsumerStatefulWidget {
  const _InventoryPickerSheet();

  @override
  ConsumerState<_InventoryPickerSheet> createState() =>
      _InventoryPickerSheetState();
}

class _InventoryPickerSheetState extends ConsumerState<_InventoryPickerSheet> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final inventoryAsync =
        ref.watch(inventoryStreamProvider(const InventoryFilter()));
    final user = ref.watch(authProvider).valueOrNull?.user;
    final canSeeCost = user?.isAdmin ?? false;
    final scheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSizes.spaceMd),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'ابحث في المخزون...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                  ),
                ),
                onChanged: (v) =>
                    setState(() => _search = v.trim().toLowerCase()),
              ),
            ),
            Expanded(
              child: inventoryAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text('خطأ: $err')),
                data: (items) {
                  final filtered = items.where((i) {
                    if (i.quantity <= 0) return false;
                    if (_search.isEmpty) return true;
                    return i.displayName().toLowerCase().contains(_search);
                  }).toList();

                  if (filtered.isEmpty) {
                    return const Center(
                      child: Text('لا توجد قطع متاحة'),
                    );
                  }

                  return ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.all(AppSizes.spaceMd),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      String quality = '';
                      try {
                        final dynamic d = item;
                        quality =
                            (d.condition ?? d.quality ?? '').toString().trim();
                      } catch (_) {}

                      return ListTile(
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.displayName(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (quality.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  quality,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          canSeeCost
                              ? 'المتاح: ${item.quantity} | البيع: ${CurrencyFormatter.format(item.sellingPrice)} | التكلفة: ${CurrencyFormatter.format(item.costPrice)}'
                              : 'المتاح: ${item.quantity} | سعر البيع: ${CurrencyFormatter.format(item.sellingPrice)}',
                        ),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () {
                          Navigator.pop(
                            context,
                            UsedInventoryItem(
                              inventoryId: item.id,
                              itemName: quality.isNotEmpty
                                  ? '${item.displayName()} ($quality)'
                                  : item.displayName(),
                              quantity: 1,
                              unitCost: item.costPrice,
                              sellingPrice: item.sellingPrice,
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}