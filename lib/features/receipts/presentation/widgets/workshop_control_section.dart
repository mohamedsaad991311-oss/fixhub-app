// lib/features/receipts/presentation/widgets/workshop_control_section.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/services/staff_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../staff/data/models/staff_member.dart';
import '../../data/models/receipt.dart';
import '../providers/receipt_detail_provider.dart';
import '../providers/receipts_list_provider.dart';

class WorkshopControlSection extends ConsumerStatefulWidget {
  const WorkshopControlSection({super.key, required this.receipt});

  final Receipt receipt;

  @override
  ConsumerState<WorkshopControlSection> createState() =>
      _WorkshopControlSectionState();
}

class _WorkshopControlSectionState
    extends ConsumerState<WorkshopControlSection> {
  List _staffList = [];
  bool _loadingStaff = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    try {
      final list = await ref.read(staffServiceProvider).list();
      if (!mounted) return;
      setState(() {
        _staffList = list.where((s) => s.isActive).toList();
        _loadingStaff = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingStaff = false);
    }
  }

  Future<void> _assignTechnician(String? techId) async {
    if (_saving) return;
    setState(() => _saving = true);

    final notifier =
        ref.read(receiptDetailProvider(widget.receipt.id).notifier);
    final ok = await notifier.patch({
      'technician_id': techId,
    });

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      ref.read(receiptsListProvider.notifier).refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تحديث الفني المسؤول عن الجهاز'),
          backgroundColor: Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _quickChangeStatus(ReceiptStatus target) async {
    if (_saving || target == widget.receipt.status) return;

    final noteCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تغيير الحالة إلى: ${target.labelAr}'),
        content: TextField(
          controller: noteCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'ملاحظة الورشة (اختياري)',
            hintText: 'مثال: بانتظار شاشة / تم تغيير السوكيت...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );

    final noteText = noteCtrl.text.trim();
    noteCtrl.dispose();

    if (confirm != true || !mounted) return;

    setState(() => _saving = true);
    final notifier =
        ref.read(receiptDetailProvider(widget.receipt.id).notifier);
    final ok = await notifier.changeStatus(
      newStatus: target,
      note: noteText.isEmpty ? null : noteText,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      ref.read(receiptsListProvider.notifier).refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحويل الجهاز إلى: ${target.labelAr}'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openAddSparePartDialog() async {
    final searchCtrl = TextEditingController();
    List items = [];
    bool addToCustomerTotal = true;

    try {
      final res = await Supabase.instance.client
          .from('inventory')
          .select('id, name, name_ar, quantity, cost_price, selling_price')
          .gt('quantity', 0)
          .order('name_ar');
      items = List.from(res as List);
    } catch (_) {}

    if (!mounted) {
      searchCtrl.dispose();
      return;
    }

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
            title: const Text('صرف قطعة غيار من المخزن للجهاز'),
            content: SizedBox(
              width: 440,
              height: 400,
              child: Column(
                children: [
                  TextField(
                    controller: searchCtrl,
                    autofocus: true,
                    onChanged: (_) => setSt(() {}),
                    decoration: const InputDecoration(
                      hintText: 'ابحث باسم قطعة الغيار...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: addToCustomerTotal,
                    onChanged: (v) =>
                        setSt(() => addToCustomerTotal = v ?? true),
                    title: const Text(
                      'إضافة سعر البيع على إجمالي فاتورة العميل',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                  const Divider(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(
                            child: Text('لا توجد قطع غيار متاحة بالمخزن'),
                          )
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, idx) {
                              final item = filtered[idx] as Map;
                              final nameAr = (item['name_ar'] ?? '').toString();
                              final displayName = nameAr.isNotEmpty
                                  ? nameAr
                                  : (item['name'] ?? '').toString();
                              final qty =
                                  (item['quantity'] as num?)?.toInt() ?? 0;
                              final sell =
                                  (item['selling_price'] as num?)?.toDouble() ??
                                      0;

                              return ListTile(
                                dense: true,
                                title: Text(
                                  displayName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                  'المتاح: $qty | السعر: ${CurrencyFormatter.format(sell)}',
                                ),
                                trailing: FilledButton.tonal(
                                  onPressed: () async {
                                    Navigator.pop(ctx);
                                    await _consumeSparePart(
                                      item: item,
                                      displayName: displayName,
                                      addToTotal: addToCustomerTotal,
                                    );
                                  },
                                  child: const Text('صرف'),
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
    searchCtrl.dispose();
  }

  Future<void> _consumeSparePart({
    required Map item,
    required String displayName,
    required bool addToTotal,
  }) async {
    setState(() => _saving = true);
    try {
      final currentQty = (item['quantity'] as num?)?.toInt() ?? 0;
      if (currentQty <= 0) return;

      final sellPrice = (item['selling_price'] as num?)?.toDouble() ?? 0;
      final newQty = currentQty - 1;

      await Supabase.instance.client
          .from('inventory')
          .update({'quantity': newQty}).eq('id', item['id']);

      final prevInternal = widget.receipt.internalNotes?.trim() ?? '';
      final partEntry =
          '• قطعة غيار: $displayName (${CurrencyFormatter.format(sellPrice)})';
      final updatedInternal =
          prevInternal.isEmpty ? partEntry : '$prevInternal\n$partEntry';

      final patchMap = {
        'internal_notes': updatedInternal,
      };
      if (addToTotal && sellPrice > 0) {
        patchMap['total'] = (widget.receipt.total + sellPrice).toString();
      }

      final cleanPatch = Map.fromEntries([
        MapEntry('internal_notes', updatedInternal),
        if (addToTotal && sellPrice > 0)
          MapEntry('total', widget.receipt.total + sellPrice),
      ]);

      await ref
          .read(receiptDetailProvider(widget.receipt.id).notifier)
          .patch(cleanPatch);

      if (!mounted) return;
      ref.read(receiptsListProvider.notifier).refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم صرف "$displayName" وخصمها من المخزن'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر صرف قطعة الغيار: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final r = widget.receipt;

    final validTechIds = _staffList.map((s) => (s as StaffMember).id).toSet();
    final selectedTechId =
        (r.technicianId != null && validTechIds.contains(r.technicianId))
            ? r.technicianId
            : null;

    final activeStatuses =
        ReceiptStatus.values.where((s) => s != ReceiptStatus.received).toList();

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.engineering_outlined, size: 19, color: scheme.primary),
              const SizedBox(width: AppSizes.spaceSm),
              const Expanded(
                child: Text(
                  'متابعة الورشة والفني',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              if (_saving)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // 1. تعيين الفني المسؤول
          if (_loadingStaff)
            const LinearProgressIndicator(minHeight: 2)
          else
            DropdownButtonFormField<String?>(
              initialValue: selectedTechId,
              decoration: const InputDecoration(
                labelText: 'الفني المسؤول عن الجهاز',
                prefixIcon: Icon(Icons.person_pin_outlined),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('غير محدد (في انتظار التوزيع)'),
                ),
                ..._staffList.map((item) {
                  final s = item as StaffMember;
                  return DropdownMenuItem<String?>(
                    value: s.id,
                    child: Text(s.fullName),
                  );
                }),
              ],
              onChanged: _saving ? null : _assignTechnician,
            ),

          const SizedBox(height: 10),

          // 2. تبديل سريع لحالة الورشة
          if (!r.status.isFinal) ...[
            Text(
              'تحديث سريع لمرحلة الصيانة:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: activeStatuses.map((st) {
                final isCurrent = r.status == st;
                return ChoiceChip(
                  avatar: Icon(
                    st.icon,
                    size: 16,
                    color: isCurrent ? Colors.white : st.color,
                  ),
                  label: Text(st.labelAr),
                  selected: isCurrent,
                  selectedColor: st.color,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isCurrent ? Colors.white : scheme.onSurface,
                  ),
                  onSelected: (_) => _quickChangeStatus(st),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
          ],

          // 3. صرف قطع غيار من المخزن + عرض القطع المصروفة
          OutlinedButton.icon(
            onPressed: _saving ? null : _openAddSparePartDialog,
            icon: const Icon(Icons.memory_outlined, size: 18),
            label: const Text('صرف قطعة غيار من المخزن للجهاز'),
          ),

          if (r.internalNotes != null &&
              r.internalNotes!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                r.internalNotes!.trim(),
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurface,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
