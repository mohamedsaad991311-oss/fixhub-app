// lib/features/staff/presentation/pages/staff_form_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../auth/data/models/app_user.dart' show UserRole;
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/staff_member.dart';
import '../providers/staff_form_provider.dart';
import '../providers/staff_list_provider.dart';
import '../widgets/role_badge.dart';

class StaffFormPage extends ConsumerStatefulWidget {
  const StaffFormPage({super.key, this.editingMember});

  final StaffMember? editingMember;

  @override
  ConsumerState<StaffFormPage> createState() => _StaffFormPageState();
}

class _StaffFormPageState extends ConsumerState<StaffFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _fullNameArController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _salaryController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _hireDate;

  bool get _isEditing => widget.editingMember != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_isEditing) {
        await ref
            .read(staffFormProvider.notifier)
            .loadForEdit(widget.editingMember!.id);
      } else {
        ref.read(staffFormProvider.notifier).reset();
      }
      if (mounted) _hydrateFromProvider();
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _fullNameArController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _salaryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _hydrateFromProvider() {
    final s = ref.read(staffFormProvider);
    _fullNameController.text = s.fullName;
    _fullNameArController.text = s.fullNameAr ?? '';
    _phoneController.text = s.phone ?? '';
    _emailController.text = s.email ?? '';

    final double? activeAmount;
    switch (s.salaryType) {
      case SalaryType.monthly:
        activeAmount = s.salary;
        break;
      case SalaryType.weekly:
        activeAmount = s.weeklyRate ?? s.salary;
        break;
      case SalaryType.daily:
        activeAmount = s.dailyRate ?? s.salary;
        break;
      case SalaryType.perPiece:
        activeAmount = s.pieceRate ?? s.salary;
        break;
      case SalaryType.cashDraw:
        activeAmount = s.salary;
        break;
    }

    _salaryController.text = (activeAmount != null && activeAmount > 0)
        ? activeAmount.toStringAsFixed(0)
        : '';
    _notesController.text = s.notes ?? '';
    _hireDate = s.hireDate;
    setState(() {});
  }

  void _syncRateValue(SalaryType type, double? val) {
    final notifier = ref.read(staffFormProvider.notifier);
    switch (type) {
      case SalaryType.monthly:
        notifier.setSalary(val);
        break;
      case SalaryType.weekly:
        notifier.setWeeklyRate(val);
        notifier.setSalary(val);
        break;
      case SalaryType.daily:
        notifier.setDailyRate(val);
        notifier.setSalary(val);
        break;
      case SalaryType.perPiece:
        notifier.setPieceRate(val);
        notifier.setSalary(val);
        break;
      case SalaryType.cashDraw:
        notifier.setSalary(val);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final formState = ref.watch(staffFormProvider);
    final isSaving = formState.isSaving;
    final currentUser = ref.watch(authProvider).valueOrNull?.user;
    final isOwner = currentUser?.role == UserRole.owner;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Text(
          _isEditing ? 'تعديل الموظف' : 'موظف جديد',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ═══ المعلومات الأساسية ═══
              _SectionTitle(title: 'المعلومات الأساسية', scheme: scheme),
              const SizedBox(height: AppSizes.spaceSm),

              _text(
                controller: _fullNameController,
                label: 'الاسم الكامل *',
                hint: 'مثال: أحمد محمود',
                prefixIcon: Icons.person_outline,
                onChanged: (v) =>
                    ref.read(staffFormProvider.notifier).setFullName(v),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'الاسم مطلوب' : null,
              ),
              const SizedBox(height: AppSizes.spaceSm),

              _text(
                controller: _fullNameArController,
                label: 'الاسم بالعربي (اختياري)',
                hint: 'مثال: أحمد محمود',
                prefixIcon: Icons.person_outline,
                onChanged: (v) => ref
                    .read(staffFormProvider.notifier)
                    .setFullNameAr(v.isEmpty ? null : v),
              ),

              const SizedBox(height: AppSizes.spaceLg),

              // ═══ بيانات التواصل ═══
              _SectionTitle(title: 'بيانات التواصل', scheme: scheme),
              const SizedBox(height: AppSizes.spaceSm),

              _text(
                controller: _phoneController,
                label: 'رقم التليفون',
                hint: '01012345678',
                prefixIcon: Icons.phone_outlined,
                keyboard: TextInputType.phone,
                ltr: true,
                onChanged: (v) => ref
                    .read(staffFormProvider.notifier)
                    .setPhone(v.isEmpty ? null : v),
              ),
              const SizedBox(height: AppSizes.spaceSm),

              _text(
                controller: _emailController,
                label: 'البريد الإلكتروني',
                hint: 'staff@mail.com',
                prefixIcon: Icons.email_outlined,
                keyboard: TextInputType.emailAddress,
                ltr: true,
                onChanged: (v) => ref
                    .read(staffFormProvider.notifier)
                    .setEmail(v.isEmpty ? null : v),
              ),

              const SizedBox(height: AppSizes.spaceLg),

              // ═══ الدور الوظيفي ═══
              _SectionTitle(title: 'الدور الوظيفي *', scheme: scheme),
              const SizedBox(height: AppSizes.spaceSm),

              RolePicker(
                selected: formState.role,
                onChanged: (role) =>
                    ref.read(staffFormProvider.notifier).setRole(role),
                excludedRoles: const [UserRole.owner],
              ),

              const SizedBox(height: AppSizes.spaceLg),

              // ═══ نظام الراتب والمحاسبة (الأنواع الخمسة) ═══
              _SectionTitle(
                  title: 'نظام الراتب والمحاسبة (5 أنظمة)', scheme: scheme),
              const SizedBox(height: AppSizes.spaceSm),

              _buildSalaryTypeSelector(formState, scheme),
              const SizedBox(height: AppSizes.spaceSm),

              _text(
                controller: _salaryController,
                label: _salaryFieldLabel(formState.salaryType),
                hint: _salaryFieldHint(formState.salaryType),
                prefixIcon: Icons.payments_outlined,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                ltr: true,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                ],
                onChanged: (v) {
                  final parsed =
                      v.trim().isEmpty ? null : double.tryParse(v.trim());
                  _syncRateValue(formState.salaryType, parsed);
                },
              ),

              const SizedBox(height: AppSizes.spaceSm),
              _DateField(
                label: 'تاريخ التعيين (اختياري)',
                date: _hireDate,
                onChanged: (d) {
                  setState(() => _hireDate = d);
                  ref.read(staffFormProvider.notifier).setHireDate(d);
                },
                scheme: scheme,
              ),

              const SizedBox(height: AppSizes.spaceLg),

              // ═══ صلاحيات الموظف (للأونر فقط) ═══
              _SectionTitle(
                  title: 'صلاحيات الموظف (للأونر فقط)', scheme: scheme),
              const SizedBox(height: AppSizes.spaceSm),

              _buildPermissionsCard(formState, isOwner, scheme),

              const SizedBox(height: AppSizes.spaceLg),

              // ═══ ملاحظات ═══
              _SectionTitle(title: 'ملاحظات', scheme: scheme),
              const SizedBox(height: AppSizes.spaceSm),

              _text(
                controller: _notesController,
                label: 'ملاحظات (اختياري)',
                hint: 'أي تفاصيل إضافية عن الاتفاق أو المواعيد',
                prefixIcon: Icons.notes_outlined,
                maxLines: 3,
                onChanged: (v) => ref
                    .read(staffFormProvider.notifier)
                    .setNotes(v.isEmpty ? null : v),
              ),

              const SizedBox(height: AppSizes.spaceLg),

              _ActiveToggle(
                value: formState.isActive,
                onChanged: (v) =>
                    ref.read(staffFormProvider.notifier).setActive(v),
                scheme: scheme,
              ),

              const SizedBox(height: AppSizes.spaceLg),

              FilledButton.icon(
                onPressed: isSaving ? null : () => _handleSave(isOwner),
                icon: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.check),
                label: Text(
                  isSaving
                      ? 'جاري الحفظ...'
                      : (_isEditing ? 'حفظ التعديلات' : 'إضافة الموظف'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, AppSizes.buttonHeightLg),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                  ),
                ),
              ),

              const SizedBox(height: AppSizes.spaceMd),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSalaryTypeSelector(
      StaffFormState formState, ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'اختر طريقة محاسبة الموظف / الفني:',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: SalaryType.values.map((type) {
              final selected = formState.salaryType == type;
              return ChoiceChip(
                label: Text(type.labelAr, style: const TextStyle(fontSize: 12)),
                selected: selected,
                onSelected: (_) {
                  ref.read(staffFormProvider.notifier).setSalaryType(type);
                  final currentVal =
                      double.tryParse(_salaryController.text.trim());
                  _syncRateValue(type, currentVal);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _salaryFieldLabel(SalaryType type) {
    switch (type) {
      case SalaryType.monthly:
        return 'الراتب الشهري الثابت (ج.م)';
      case SalaryType.weekly:
        return 'الأجر الأسبوعي (ج.م)';
      case SalaryType.daily:
        return 'قيمة اليومية الواحدة (ج.م)';
      case SalaryType.perPiece:
        return 'قيمة القطعة الافتراضية (ج.م)';
      case SalaryType.cashDraw:
        return 'الحد الأقصى للسحب النقدي (اختياري)';
    }
  }

  String _salaryFieldHint(SalaryType type) {
    switch (type) {
      case SalaryType.monthly:
        return 'مثال: 6000';
      case SalaryType.weekly:
        return 'مثال: 1500';
      case SalaryType.daily:
        return 'مثال: 250';
      case SalaryType.perPiece:
        return 'مثال: 100';
      case SalaryType.cashDraw:
        return 'مثال: 3000';
    }
  }

  Widget _buildPermissionsCard(
    StaffFormState formState,
    bool isOwner,
    ColorScheme scheme,
  ) {
    final p = formState.permissions;
    final notifier = ref.read(staffFormProvider.notifier);

    if (!isOwner) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.errorContainer.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(color: scheme.error.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.lock_outline, color: scheme.error, size: 22),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'صلاحيات الموظفين محمية — الأونر (المالك) فقط هو من يمكنه عرض أو تعديل صلاحيات الموظفين.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }

    Widget permSwitch(String title, String sub, bool val,
        StaffPermissions Function(bool) updater) {
      return SwitchListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        title: Text(title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        subtitle: Text(sub, style: const TextStyle(fontSize: 11)),
        value: val,
        onChanged: (v) => notifier.setPermissions(updater(v)),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Icon(Icons.verified_user_outlined,
                    color: scheme.primary, size: 18),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'تحكم الأونر في صلاحيات هذا الموظف:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      notifier.setPermissions(StaffPermissions.all),
                  child:
                      const Text('تحديد الكل', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),
          const Divider(height: 8),
          permSwitch(
            'إدارة الصيانة والاستلام والتسليم',
            'إنشاء إيصالات صيانة وتحديث حالتها وتسليمها',
            p.canManageReceipts,
            (v) => p.copyWith(canManageReceipts: v),
          ),
          permSwitch(
            'إدارة المبيعات والكاشير (POS)',
            'البيع المباشر وإصدار فواتير المبيعات',
            p.canManageSales,
            (v) => p.copyWith(canManageSales: v),
          ),
          permSwitch(
            'إدارة المخزن وقطع الغيار',
            'إضافة وتعديل الأصناف والكميات',
            p.canManageInventory,
            (v) => p.copyWith(canManageInventory: v),
          ),
          permSwitch(
            'إدارة اليومية والخزن والتحصيل',
            'تسجيل حركات الخزنة والمحافظ والتحويلات',
            p.canManageLedger,
            (v) => p.copyWith(canManageLedger: v),
          ),
          permSwitch(
            'إدارة المصروفات',
            'تسجيل مصروفات المحل والورشة',
            p.canManageExpenses,
            (v) => p.copyWith(canManageExpenses: v),
          ),
          permSwitch(
            'منح خصومات للعملاء',
            'إمكانية عمل خصم على الفاتورة أو الصيانة',
            p.canGiveDiscounts,
            (v) => p.copyWith(canGiveDiscounts: v),
          ),
          permSwitch(
            'إدارة الموردين وفواتير الشراء',
            'إضافة موردين وتسجيل مشتريات',
            p.canManageSuppliers,
            (v) => p.copyWith(canManageSuppliers: v),
          ),
          permSwitch(
            'الاطلاع على التقارير والأرباح',
            'رؤية صافي الربح والإيرادات والإحصائيات',
            p.canViewReports,
            (v) => p.copyWith(canViewReports: v),
          ),
          permSwitch(
            'إدارة الموظفين والرواتب',
            'إضافة موظفين وتسجيل يوميات وسلف',
            p.canManageStaff,
            (v) => p.copyWith(canManageStaff: v),
          ),
          permSwitch(
            'تعديل إعدادات النظام',
            'تغيير بيانات المحل وأوضاع التشغيل',
            p.canManageSettings,
            (v) => p.copyWith(canManageSettings: v),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSave(bool isOwner) async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final result = await ref
        .read(staffFormProvider.notifier)
        .save(canEditPermissions: isOwner);

    if (!mounted) return;

    if (result != null) {
      ref.read(staffListProvider.notifier).refresh();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing
              ? 'تم تعديل بيانات وصلاحيات الموظف ✅'
              : 'تم إضافة الموظف بنجاح ✅'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );

      context.pop();
    } else {
      final error = ref.read(staffFormProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'فشل الحفظ'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _text({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool ltr = false,
    IconData? prefixIcon,
    TextInputType? keyboard,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    String? Function(String?)? validator,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      textDirection: ltr ? TextDirection.ltr : null,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon:
            prefixIcon != null ? Icon(prefixIcon, size: AppSizes.iconSm) : null,
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide: BorderSide(
            color: scheme.primary,
            width: AppSizes.borderMedium,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          borderSide: BorderSide(
            color: scheme.error,
            width: AppSizes.borderMedium,
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.scheme});

  final String title;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: AppSizes.spaceSm),
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.onChanged,
    required this.scheme,
  });

  final String label;
  final DateTime? date;
  final ValueChanged<DateTime?> onChanged;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? now,
          firstDate: DateTime(2000),
          lastDate: now,
        );
        if (picked != null) onChanged(picked);
      },
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.spaceMd,
          vertical: AppSizes.spaceSmMd,
        ),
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
              Icons.calendar_today_outlined,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSizes.spaceSm),
            Expanded(
              child: Text(
                date == null
                    ? label
                    : '${date!.year}/${date!.month.toString().padLeft(2, '0')}/${date!.day.toString().padLeft(2, '0')}',
                style: TextStyle(
                  fontSize: 13,
                  color:
                      date == null ? scheme.onSurfaceVariant : scheme.onSurface,
                ),
              ),
            ),
            if (date != null)
              IconButton(
                onPressed: () => onChanged(null),
                icon: const Icon(Icons.close, size: 18),
                color: scheme.onSurfaceVariant,
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }
}

class _ActiveToggle extends StatelessWidget {
  const _ActiveToggle({
    required this.value,
    required this.onChanged,
    required this.scheme,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.spaceSmMd,
        vertical: AppSizes.spaceSm,
      ),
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
            value ? Icons.check_circle_outline : Icons.block_outlined,
            size: 20,
            color: value ? const Color(0xFF10B981) : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'الحالة',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                Text(
                  value ? 'الموظف نشط' : 'الموظف معطّل',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
