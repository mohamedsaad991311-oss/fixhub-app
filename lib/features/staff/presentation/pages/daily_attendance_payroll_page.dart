// lib/features/staff/presentation/pages/daily_attendance_payroll_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/utils/currency_formatter.dart';

class DailyAttendancePayrollPage extends StatefulWidget {
  const DailyAttendancePayrollPage({super.key});

  @override
  State<DailyAttendancePayrollPage> createState() =>
      _DailyAttendancePayrollPageState();
}

class _DailyAttendancePayrollPageState
    extends State<DailyAttendancePayrollPage> {
  final _client = Supabase.instance.client;

  bool _isLoading = true;
  String? _tenantId;
  List _staffList = [];
  List _salaryExpenses = [];
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String _dateOnly(DateTime d) => d.toIso8601String().split('T').first;

  DateTime get _monthStart =>
      DateTime(_selectedDate.year, _selectedDate.month, 1);

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw 'غير مسجل دخول';

      final staffRow = await _client
          .from('staff')
          .select('tenant_id')
          .eq('user_id', user.id)
          .maybeSingle();
      final tenantId = staffRow?['tenant_id']?.toString();
      if (tenantId == null || tenantId.isEmpty) {
        throw 'لم يتم العثور على بيانات المركز';
      }
      _tenantId = tenantId;

      final staffRes = await _client
          .from('staff')
          .select()
          .eq('tenant_id', tenantId)
          .eq('is_active', true)
          .order('full_name', ascending: true);

      final expRes = await _client
          .from('expenses')
          .select()
          .eq('tenant_id', tenantId)
          .eq('category', 'salaries')
          .gte('expense_date', _dateOnly(_monthStart))
          .order('expense_date', ascending: false);

      if (!mounted) return;
      setState(() {
        _staffList = List.from(staffRes as List);
        _salaryExpenses = List.from(expRes as List);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  double _dailyRateOf(Map member) {
    final daily = (member['daily_rate'] as num?)?.toDouble() ?? 0;
    if (daily > 0) return daily;
    final salary = (member['salary'] as num?)?.toDouble() ?? 0;
    final type = (member['salary_type'] ?? 'daily').toString();
    if (type == 'daily') return salary;
    if (type == 'weekly') return salary / 6;
    return salary / 30;
  }

  String _staffName(Map member) {
    final ar = (member['full_name_ar'] ?? '').toString().trim();
    if (ar.isNotEmpty) return ar;
    return (member['full_name'] ?? 'فني').toString();
  }

  List _recordsForStaff(String staffId) {
    return _salaryExpenses.where((raw) {
      final exp = raw as Map;
      final notes = (exp['notes'] ?? '').toString();
      return notes.contains('staff_id:$staffId');
    }).toList();
  }

  bool _isPresentOnSelectedDate(String staffId) {
    final targetDate = _dateOnly(_selectedDate);
    return _recordsForStaff(staffId).any((raw) {
      final exp = raw as Map;
      final d = (exp['expense_date'] ?? '').toString();
      final notes = (exp['notes'] ?? '').toString();
      return d == targetDate && notes.contains('[ATTENDANCE]');
    });
  }

  int _attendanceDaysCount(String staffId) {
    final uniqueDays = <String>{};
    for (final raw in _recordsForStaff(staffId)) {
      final exp = raw as Map;
      final notes = (exp['notes'] ?? '').toString();
      if (notes.contains('[ATTENDANCE]')) {
        uniqueDays.add((exp['expense_date'] ?? '').toString());
      }
    }
    return uniqueDays.length;
  }

  double _paidOrAdvanceTotal(String staffId) {
    double sum = 0;
    for (final raw in _recordsForStaff(staffId)) {
      final exp = raw as Map;
      sum += (exp['amount'] as num?)?.toDouble() ?? 0;
    }
    return sum;
  }

  Future<void> _markAttendance(Map member, {bool payNow = false}) async {
    if (_tenantId == null) return;
    final staffId = member['id'].toString();
    final name = _staffName(member);
    final rate = _dailyRateOf(member);
    final dateStr = _dateOnly(_selectedDate);

    if (_isPresentOnSelectedDate(staffId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name مسجل حضور بالفعل في تاريخ $dateStr')),
      );
      return;
    }

    try {
      await _client.from('expenses').insert({
        'tenant_id': _tenantId,
        'category': 'salaries',
        'description': payNow
            ? 'يومية حضور مدفوعة - $name ($dateStr)'
            : 'تسجيل حضور يومية - $name ($dateStr)',
        'amount': payNow ? rate : 0,
        'expense_date': dateStr,
        'payment_method': 'cash',
        'vendor': name,
        'notes': '[ATTENDANCE] staff_id:$staffId | rate:$rate',
      });

      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            payNow
                ? 'تم تسجيل حضور $name وصرف يوميته (${CurrencyFormatter.format(rate)})'
                : 'تم تسجيل حضور $name ليوم $dateStr',
          ),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _showAdvanceOrSettleDialog(
    Map member, {
    double? presetAmount,
    bool isSettlement = false,
  }) async {
    if (_tenantId == null) return;
    final staffId = member['id'].toString();
    final name = _staffName(member);
    final amountCtrl = TextEditingController(
      text: presetAmount != null && presetAmount > 0
          ? presetAmount.toStringAsFixed(0)
          : '',
    );
    final noteCtrl = TextEditingController();
    String method = 'cash';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(
            isSettlement
                ? 'تصفية مستحقات: $name'
                : 'تسجيل سلفة / صرف نقدي: $name',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'المبلغ المصروف (ج.م) *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(
                  labelText: 'طريقة الصرف',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'cash', child: Text('نقداً من الدرج')),
                  DropdownMenuItem(
                      value: 'mobileWallet', child: Text('محفظة إلكترونية')),
                  DropdownMenuItem(
                      value: 'bankTransfer',
                      child: Text('تحويل بنكي / إنستاباي')),
                ],
                onChanged: (v) {
                  if (v != null) setS(() => method = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة (اختياري)',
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
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isSettlement ? 'صرف وتقفيل' : 'حفظ السلفة'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) return;
    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) return;

    try {
      final dateStr = _dateOnly(_selectedDate);
      final tag = isSettlement ? '[SETTLEMENT]' : '[ADVANCE]';
      final desc = isSettlement
          ? 'تقفيل مستحقات يومية - $name'
          : 'سلفة / صرف نقدي - $name';
      final extraNote = noteCtrl.text.trim();

      await _client.from('expenses').insert({
        'tenant_id': _tenantId,
        'category': 'salaries',
        'description': extraNote.isNotEmpty ? '$desc ($extraNote)' : desc,
        'amount': amount,
        'expense_date': dateStr,
        'payment_method': method,
        'vendor': name,
        'notes': '$tag staff_id:$staffId',
      });

      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تسجيل صرف ${CurrencyFormatter.format(amount)} لـ $name وترحيله للمصروفات',
          ),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dateStr = _dateOnly(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الحضور اليومي ويومية الفنيين'),
        actions: [
          TextButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today, size: 16),
            label: Text(dateStr),
          ),
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _staffList.isEmpty
              ? const Center(
                  child: Text('لا يوجد فنيين أو موظفين نشطين حالياً'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: _staffList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final member = _staffList[index] as Map;
                    final staffId = member['id'].toString();
                    final name = _staffName(member);
                    final rate = _dailyRateOf(member);
                    final isPresentToday = _isPresentOnSelectedDate(staffId);
                    final daysCount = _attendanceDaysCount(staffId);
                    final grossEarned = daysCount * rate;
                    final paidTotal = _paidOrAdvanceTotal(staffId);
                    final netDue = grossEarned - paidTotal;

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isPresentToday
                              ? const Color(0xFF10B981)
                              : scheme.outlineVariant,
                          width: isPresentToday ? 1.5 : 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: isPresentToday
                                      ? const Color(0xFF10B981)
                                          .withValues(alpha: 0.15)
                                      : scheme.primary.withValues(alpha: 0.12),
                                  child: Icon(
                                    isPresentToday
                                        ? Icons.check_circle
                                        : Icons.engineering,
                                    color: isPresentToday
                                        ? const Color(0xFF10B981)
                                        : scheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        'قيمة اليومية: ${CurrencyFormatter.format(rate)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isPresentToday
                                        ? const Color(0xFF10B981)
                                            .withValues(alpha: 0.15)
                                        : Colors.grey.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isPresentToday
                                        ? 'حاضر ($dateStr)'
                                        : 'لم يسجل حضور',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isPresentToday
                                          ? const Color(0xFF059669)
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // ملخص الشهر الحالي
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _miniStat('أيام الشهر', '$daysCount يوم'),
                                  _miniStat(
                                    'إجمالي المستحق',
                                    CurrencyFormatter.formatCompact(
                                        grossEarned),
                                  ),
                                  _miniStat(
                                    'سلف/مدفوع',
                                    CurrencyFormatter.formatCompact(paidTotal),
                                  ),
                                  _miniStat(
                                    'الصافي المتبقي',
                                    CurrencyFormatter.formatCompact(netDue),
                                    highlight: netDue > 0,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),

                            // أزرار الإجراءات السريعة
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton.icon(
                                  onPressed: isPresentToday
                                      ? null
                                      : () => _markAttendance(member,
                                          payNow: false),
                                  icon: const Icon(Icons.how_to_reg, size: 18),
                                  label: const Text('تسجيل حضور'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: isPresentToday
                                      ? null
                                      : () =>
                                          _markAttendance(member, payNow: true),
                                  icon: const Icon(Icons.payments_outlined,
                                      size: 18),
                                  label: const Text('حضور + صرف اليومية'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _showAdvanceOrSettleDialog(member),
                                  icon: const Icon(Icons.money_off, size: 18),
                                  label: const Text('سلفة'),
                                ),
                                if (netDue > 0)
                                  FilledButton.tonalIcon(
                                    onPressed: () => _showAdvanceOrSettleDialog(
                                      member,
                                      presetAmount: netDue,
                                      isSettlement: true,
                                    ),
                                    icon: const Icon(Icons.check_circle_outline,
                                        size: 18),
                                    label: Text(
                                      'تقفيل (${CurrencyFormatter.formatCompact(netDue)})',
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _miniStat(String label, String value, {bool highlight = false}) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: highlight ? const Color(0xFF10B981) : null,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: Colors.grey),
        ),
      ],
    );
  }
}
