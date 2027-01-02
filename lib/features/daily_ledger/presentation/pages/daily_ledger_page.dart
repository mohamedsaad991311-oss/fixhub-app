import 'package:flutter/foundation.dart';
// lib/features/daily_ledger/presentation/pages/daily_ledger_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../../core/router/route_names.dart';
import '../../../../services/print_queue_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/thermal_receipt_printer.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../receipts/data/models/receipt.dart';
import '../../data/daily_ledger_models.dart';
import '../../data/daily_ledger_service.dart';

class DailyLedgerPage extends ConsumerStatefulWidget {
  const DailyLedgerPage({super.key});

  @override
  ConsumerState<DailyLedgerPage> createState() => _DailyLedgerPageState();
}

class _DailyLedgerPageState extends ConsumerState<DailyLedgerPage> {
  final _svc = DailyLedgerService();
  final _printQueueService = PrintQueueService();
  bool _printListenerStarted = false;

  bool _loading = true;
  List<PaymentAccount> _accounts = [];
  DailyShift? _shift;
  bool _isViewingPastShift = false;
  List<LedgerEntry> _entries = [];
  String _entryType = 'sale';
  String? _selectedAccountId;
  String? _selectedAccountFilter;
  String? _selectedInvId;
  double _selectedCost = 0;

  final _titleCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _priceCtrl = TextEditingController();
  List<ItemRow> _suggestions = [];

  static const List<String> _paletteHex = [
    '#1E88E5', // أزرق
    '#D32F2F', // أحمر
    '#2E7D32', // أخضر
    '#F9A825', // أصفر
    '#EF6C00', // برتقالي
    '#6A1B9A', // موف
    '#00838F', // تركواز
    '#455A64', // رمادي داكن
  ];

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String ar, String en) => _isAr ? ar : en;

  /// تصفية الحسابات لنموذج اليومية: درج كاش / فودافون كاش / إنستا باي / حساب بنكي
  List<PaymentAccount> get _entryAccounts {
    final keywords = [
      'درج',
      'كاش',
      'cash',
      'فودافون',
      'vodafone',
      'انستا',
      'إنستا',
      'insta',
      'بنك',
      'bank',
    ];
    final filtered = _accounts.where((a) {
      if (a.accountType == 'cash') return true;
      final lower = a.name.toLowerCase();
      return keywords.any((k) => lower.contains(k));
    }).toList();
    return filtered.isNotEmpty ? filtered : _accounts;
  }

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  void _initCloudPrintListener() {
    if (kIsWeb || !Platform.isWindows || _printListenerStarted) return;

    final authState = ref.read(authProvider).valueOrNull;
    final workshopId = authState?.tenant?.id;
    if (workshopId == null || workshopId.isEmpty) return;

    _printListenerStarted = true;
    _printQueueService.startListeningOnWindows(
      workshopId: workshopId,
      onPrint: (receiptType, payload) async {
        final receipt = Receipt.fromJson(payload);
        final settings = await ref.read(settingsServiceProvider).getSettings();
        await ThermalReceiptPrinter.printRepairReceipt(
          receipt: receipt,
          settings: settings,
          isCommercial: receiptType == 'trade' || receipt.isCommercial,
        );
      },
    );
  }

  @override
  void dispose() {
    _printQueueService.dispose();
    _titleCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll({DailyShift? keepShift}) async {
    if (_accounts.isEmpty) setState(() => _loading = true);
    try {
      final accs = await _svc.getAccounts();
      final sh = keepShift ??
          (_isViewingPastShift && _shift != null
              ? _shift!
              : await _svc.getOrOpenCurrentShift(accs));
      final ents = await _svc.getShiftEntries(sh.id);
      if (mounted) {
        setState(() {
          _accounts = accs;
          _shift = sh;
          _entries = ents;
          final entryAccs = _entryAccounts;
          if (_selectedAccountId == null ||
              !entryAccs.any((a) => a.id == _selectedAccountId)) {
            _selectedAccountId =
                entryAccs.isNotEmpty ? entryAccs.first.id : null;
          }
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('${_t("خطأ تحميل اليومية", "Ledger load error")}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _openPastDateShift() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.subtract(const Duration(days: 1)),
      firstDate: DateTime(2020),
      lastDate: now,
      helpText: _t('اختر تاريخ اليومية السابقة', 'Select Past Shift Date'),
      confirmText: _t('فتح اليومية', 'Open Shift'),
      cancelText: _t('إلغاء', 'Cancel'),
    );
    if (picked == null || !mounted) return;
    final dateStr = '${picked.year}-${picked.month.toString().padLeft(2,'0')}-${picked.day.toString().padLeft(2,'0')}';
    final todayStr = '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
    if (dateStr == todayStr) {
      setState(() => _isViewingPastShift = false);
      await _loadAll();
      return;
    }

    if (_accounts.isEmpty) setState(() => _loading = true);
    try {
      final accs = await _svc.getAccounts();
      final dynamic svcDyn = _svc;
      DailyShift pastShift;
      try {
        pastShift = await svcDyn.openOrGetShiftByDate(dateStr, accs);
      } catch (_) {
        final closed = await _svc.getClosedShifts();
        final match = closed.where((s) => s.shiftDate == dateStr).firstOrNull;
        if (match != null) {
          pastShift = match;
        } else {
          pastShift = await _svc.getOrOpenCurrentShift(accs);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(_t(
                  'ملاحظة: أضف دالة openOrGetShiftByDate في daily_ledger_service.dart لإنشاء يومية جديدة بتاريخ $dateStr.',
                  'Note: Add openOrGetShiftByDate in daily_ledger_service.dart to create shift for $dateStr.',
                )),
                backgroundColor: Colors.orange,
              ),
            );
          }
          setState(() => _isViewingPastShift = false);
          await _loadAll();
          return;
        }
      }
      final ents = await _svc.getShiftEntries(pastShift.id);
      if (mounted) {
        setState(() {
          _accounts = accs;
          _shift = pastShift;
          _entries = ents;
          _isViewingPastShift = true;
          _loading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t(
              'تم فتح يومية بتاريخ $dateStr',
              'Opened shift for $dateStr',
            )),
            backgroundColor: Colors.blue,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _backToTodayShift() async {
    setState(() => _isViewingPastShift = false);
    await _loadAll();
  }

  Color _parseColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xff')));
    } catch (_) {
      return Colors.blue;
    }
  }

  bool get _canManageEntries {
    final r =
        (ref.watch(authProvider).valueOrNull?.user?.role.toString() ?? 'admin')
            .toLowerCase();
    return r == 'admin' || r == 'owner' || r == 'manager' || r.isEmpty;
  }

  String _formatDateWithDay(String rawDate) {
    final dt = DateTime.tryParse(rawDate) ?? DateTime.now();
    const arDays = [
      'الإثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد'
    ];
    const enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayName = _isAr ? arDays[dt.weekday - 1] : enDays[dt.weekday - 1];
    final dStr = dt.toIso8601String().split('T').first;
    return '$dayName • $dStr';
  }

  Future<void> _onTitleChanged(String val) async {
    _selectedInvId = null;
    if (val.trim().length < 2) {
      setState(() => _suggestions = []);
      return;
    }
    final list = await _svc.searchShopItems(val);
    if (mounted) setState(() => _suggestions = list);
  }

  Future<void> _submitEntry({bool printAfter = false}) async {
    final title = _titleCtrl.text.trim();
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 1;
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    if (title.isEmpty ||
        price <= 0 ||
        _shift == null ||
        _selectedAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('أدخل البيان والمبلغ واختر الحساب',
              'Enter description, amount and account')),
        ),
      );
      return;
    }
    final acc = _accounts.firstWhere((a) => a.id == _selectedAccountId);
    final total = price * qty;
    if (_entryType != 'expense' &&
        _entryType != 'return' &&
        acc.monthlyLimit > 0 &&
        total > acc.remainingLimit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${_t("تنبيه: المبلغ يتخطى الليميت المتبقي", "Alert: Exceeds remaining limit")} (${acc.remainingLimit.toStringAsFixed(0)})'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final effectiveType = _entryType == 'return' ? 'expense' : _entryType;
    final effectiveTitle = _entryType == 'return' && !title.contains('مرتجع')
        ? 'مرتجع: $title'
        : title;

    final savedEntry = await _svc.addEntry(
      shift: _shift!,
      account: acc,
      entryType: effectiveType,
      title: effectiveTitle,
      inventoryItemId: _selectedInvId,
      quantity: qty,
      unitPrice: price,
      costPrice: _selectedCost,
    );
    _titleCtrl.clear();
    _qtyCtrl.text = '1';
    _priceCtrl.clear();
    _selectedInvId = null;
    _selectedCost = 0;
    _suggestions = [];
    await _loadAll(keepShift: _isViewingPastShift ? _shift : null);
    if (printAfter && mounted) {
      _showReceiptPreview(savedEntry, acc);
    }
  }

  /// تسجيل مرتجع لحركة سابقة (نفس اليوم أو يوم سابق بعد التقفيل)
  Future<void> _showReturnDialog(LedgerEntry entry) async {
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    final entryDateStr =
        entry.createdAt.toLocal().toIso8601String().split('T').first;
    final isSameDay = entryDateStr == todayStr && !_isViewingPastShift;

    String selectedAccId = _entryAccounts.any((a) => a.id == entry.accountId)
        ? entry.accountId
        : (_entryAccounts.isNotEmpty
            ? _entryAccounts.first.id
            : entry.accountId);
    final qtyCtrl = TextEditingController(text: '${entry.quantity}');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.assignment_return, color: Colors.deepOrange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_t('تسجيل مرتجع', 'Process Return')),
              ),
            ],
          ),
          content: SizedBox(
            width: 390,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  isSameDay
                      ? _t(
                          'مرتجع نفس اليوم: سيتم إرجاع القطعة للمخزن وخصم المبلغ من الحساب مباشرة.',
                          'Same-day return: Stock and balance update in today shift.')
                      : _t(
                          'مرتجع يوم سابق: سيتم تسجيله كحركة جديدة في يومية اليوم الحالي وإرجاع القطعة للمخزن دون المساس باليومية المقفولة.',
                          'Previous-day return: Recorded in today ledger without altering closed shift.'),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: _t('الكمية المرتجعة', 'Return Qty'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedAccId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _t('رد المبلغ من حساب', 'Refund Account'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _entryAccounts
                      .map((a) => DropdownMenuItem(
                            value: a.id,
                            child:
                                Text(a.name, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setSt(() => selectedAccId = v ?? selectedAccId),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_t('إلغاء', 'Cancel')),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.check),
              label: Text(_t('تأكيد المرتجع', 'Confirm Return')),
              onPressed: () async {
                final retQty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                if (retQty <= 0 || retQty > entry.quantity) return;
                final targetAcc =
                    _accounts.firstWhere((a) => a.id == selectedAccId);
                final currentShift =
                    await _svc.getOrOpenCurrentShift(_accounts);

                await _svc.addEntry(
                  shift: currentShift,
                  account: targetAcc,
                  entryType: 'expense',
                  title:
                      'مرتجع (${isSameDay ? "نفس اليوم" : entryDateStr}): ${entry.title}',
                  inventoryItemId: entry.inventoryItemId,
                  quantity: retQty,
                  unitPrice: entry.unitPrice,
                  costPrice: 0,
                );

                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_t(
                        'تم تسجيل المرتجع بقيمة ${(retQty * entry.unitPrice).toStringAsFixed(0)} ج.م بنجاح',
                        'Return processed successfully',
                      )),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
                _loadAll(keepShift: _isViewingPastShift ? _shift : null);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showReceiptPreview(LedgerEntry entry, PaymentAccount? acc) {
    final dt = entry.createdAt.toLocal();
    final dateStr =
        '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    final receiptNo = entry.id.length >= 6
        ? entry.id.substring(0, 6).toUpperCase()
        : entry.id.toUpperCase();
    final payName = acc?.name ?? '-';

    Printing.layoutPdf(
      name: 'Receipt_$receiptNo',
      onLayout: (format) async {
        final doc = pw.Document();
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.roll80,
            build: (_) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    'TAKKA STORE',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Divider(),
                pw.Text('Receipt: #$receiptNo'),
                pw.Text('Date: $dateStr'),
                pw.Text('Payment: $payName'),
                pw.Divider(),
                pw.Text(
                  entry.title,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  'Qty: ${entry.quantity} x ${entry.unitPrice.toStringAsFixed(0)}',
                ),
                pw.Divider(),
                pw.Text(
                  'TOTAL: ${entry.totalAmount.toStringAsFixed(0)} EGP',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Center(
                  child: pw.Text(
                    'Thank you for your visit!',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
        );
        return doc.save();
      },
    );
  }

  Future<void> _showAccountStatementDialog(PaymentAccount acc) async {
    final c = _parseColor(acc.colorHex);
    await showDialog(
      context: context,
      builder: (ctx) { final sz = MediaQuery.of(ctx).size; return AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: sz.width < 600 ? 8 : 20, vertical: sz.height < 700 ? 10 : 20),
        backgroundColor: Theme.of(ctx).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Theme.of(ctx).brightness == Brightness.dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
        title: Row(
          children: [
            CircleAvatar(radius: 7, backgroundColor: c),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                  '${_t("كشف حساب", "Statement")}: ${acc.name} (${acc.currentBalance.toStringAsFixed(0)} ج)'),
            ),
          ],
        ),
        content: SizedBox(
          width: 620,
          height: 420,
          child: FutureBuilder<List<LedgerEntry>>(
            future: _svc.getAccountStatement(acc.id),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = snap.data!;
              if (list.isEmpty) {
                return Center(
                  child: Text(_t('لا توجد تغذيات أو حركات مسجلة بعد',
                      'No top-ups or transactions recorded yet')),
                );
              }
              return SingleChildScrollView(
                child: DataTable(
                  columns: [
                    DataColumn(
                        label: Text(_t('التاريخ والوقت', 'Date & Time'))),
                    DataColumn(label: Text(_t('النوع', 'Type'))),
                    DataColumn(label: Text(_t('البيان', 'Description'))),
                    DataColumn(label: Text(_t('المبلغ', 'Amount'))),
                  ],
                  rows: list.map((e) {
                    final dt = e.createdAt.toLocal();
                    final ds =
                        '${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
                        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                    final isOut = e.entryType == 'expense';
                    return DataRow(cells: [
                      DataCell(Text(ds)),
                      DataCell(Text(
                        isOut ? _t('خارج', 'Out') : _t('تغذية / وارد', 'In'),
                        style: TextStyle(
                            color: isOut ? Colors.red : Colors.green,
                            fontWeight: FontWeight.bold),
                      )),
                      DataCell(Text(e.title)),
                      DataCell(Text(
                        '${isOut ? "-" : "+"}${e.totalAmount.toStringAsFixed(0)}',
                        style: TextStyle(
                            color: isOut ? Colors.red : Colors.green,
                            fontWeight: FontWeight.bold),
                      )),
                    ]);
                  }).toList(),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t('إغلاق', 'Close')),
          ),
        ],
      );
      },
    );
  }

  Future<void> _showShiftsArchiveDialog() async {
    await showDialog(
      context: context,
      builder: (ctx) { final sz = MediaQuery.of(ctx).size; return AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: sz.width < 600 ? 8 : 20, vertical: sz.height < 700 ? 10 : 20),
        backgroundColor: Theme.of(ctx).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Theme.of(ctx).brightness == Brightness.dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
        title: Row(
          children: [
            const Icon(Icons.history, color: Colors.blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_t('أرشيف الورديات والتقفيلات السابقة',
                  'Closed Shifts Archive')),
            ),
          ],
        ),
        content: SizedBox(
          width: sz.width * 0.94,
          height: sz.height * 0.84,
          child: FutureBuilder<List<DailyShift>>(
            future: _svc.getClosedShifts(),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final shifts = snap.data!;
              if (shifts.isEmpty) {
                return Center(
                  child: Text(_t('لا توجد ورديات مقفلة في الأرشيف بعد',
                      'No closed shifts in archive yet')),
                );
              }
              return ListView.separated(
                itemCount: shifts.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (_, i) {
                  final s = shifts[i];
                  final hasDiff = s.discrepancyTotal.abs() > 0.01;
                  return ListTile(
                    leading: Icon(
                      hasDiff ? Icons.warning_amber : Icons.check_circle,
                      color: hasDiff ? Colors.red : Colors.green,
                    ),
                    title: Text(
                      '${_formatDateWithDay(s.shiftDate)}  ${s.shiftType == "evening" ? _t("[مسائي]", "[Evening]") : _t("[صباحي]", "[Morning]")}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasDiff
                              ? '${_t("فرق التقفيل (عجز/زيادة)", "Discrepancy")}: ${s.discrepancyTotal.toStringAsFixed(2)}'
                              : _t('الحسابات مطابقة 100%',
                                  'Balances matched 100%'),
                          style: TextStyle(
                              color: hasDiff ? Colors.red : Colors.green,
                              fontWeight: FontWeight.w600),
                        ),
                        if (s.notes != null && s.notes!.trim().isNotEmpty)
                          Text('${_t("ملاحظات", "Notes")}: ${s.notes}'),
                      ],
                    ),
                    trailing: OutlinedButton.icon(
                      icon: const Icon(Icons.list_alt, size: 18),
                      label: Text(_t('حركات اليومية', 'Entries')),
                      onPressed: () => _showShiftEntriesModal(s),
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t('إغلاق', 'Close')),
          ),
        ],
      );
      },
    );
  }

  Future<void> _showShiftEntriesModal(DailyShift shift) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            Text('${_t("حركات يومية", "Shift Entries")}: ${shift.shiftDate}'),
        content: SizedBox(
          width: 650,
          height: 400,
          child: FutureBuilder<List<LedgerEntry>>(
            future: _svc.getShiftEntries(shift.id),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = snap.data!;
              if (list.isEmpty) {
                return Center(
                    child: Text(_t('لا توجد حركات مسجلة في هذه الوردية',
                        'No entries in this shift')));
              }
              return SingleChildScrollView(
                child: DataTable(
                  columns: [
                    DataColumn(label: Text(_t('النوع', 'Type'))),
                    DataColumn(label: Text(_t('البيان', 'Item'))),
                    DataColumn(label: Text(_t('العدد', 'Qty'))),
                    DataColumn(label: Text(_t('الإجمالي', 'Total'))),
                    DataColumn(label: Text(_t('الحساب', 'Account'))),
                  ],
                  rows: list.map((e) {
                    final acc =
                        _accounts.where((a) => a.id == e.accountId).firstOrNull;
                    return DataRow(cells: [
                      DataCell(Text(e.entryType)),
                      DataCell(Text(e.title)),
                      DataCell(Text('${e.quantity}')),
                      DataCell(Text(e.totalAmount.toStringAsFixed(0))),
                      DataCell(Text(acc?.name ?? '-')),
                    ]);
                  }).toList(),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t('رجوع', 'Back')),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditEntryDialog(LedgerEntry entry) async {
    final titleCtrl = TextEditingController(text: entry.title);
    final qtyCtrl = TextEditingController(text: '${entry.quantity}');
    final priceCtrl =
        TextEditingController(text: entry.unitPrice.toStringAsFixed(0));
    String type = entry.entryType;
    String accId = entry.accountId;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(_t('تعديل الحركة', 'Edit Entry')),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: _t('النوع', 'Type')),
                    items: [
                      DropdownMenuItem(
                          value: 'sale', child: Text(_t('مبيعات', 'Sales'))),
                      DropdownMenuItem(
                          value: 'maintenance',
                          child: Text(_t('صيانة', 'Repair'))),
                      DropdownMenuItem(
                          value: 'cash_in',
                          child: Text(_t('وارد كاش/مكن', 'Cash/POS In'))),
                      DropdownMenuItem(
                          value: 'expense',
                          child: Text(_t('مصروف / خارج', 'Expense / Out'))),
                    ],
                    onChanged: (v) => setSt(() => type = v ?? type),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                        labelText: _t('البيان / الصنف', 'Item / Description')),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                          decoration:
                              InputDecoration(labelText: _t('العدد', 'Qty')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                          decoration:
                              InputDecoration(labelText: _t('السعر', 'Price')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _accounts.any((a) => a.id == accId)
                        ? accId
                        : _accounts.first.id,
                    isExpanded: true,
                    decoration: InputDecoration(
                        labelText:
                            _t('الماكينة / درج الكاش', 'Machine / Cash')),
                    items: _accounts
                        .map((a) => DropdownMenuItem(
                            value: a.id,
                            child:
                                Text(a.name, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setSt(() => accId = v ?? accId),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_t('إلغاء', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final q = int.tryParse(qtyCtrl.text.trim()) ?? 1;
                final p = double.tryParse(priceCtrl.text.trim()) ?? 0;
                if (titleCtrl.text.trim().isEmpty || p <= 0) return;
                final newAcc = _accounts.firstWhere((a) => a.id == accId);
                await _svc.updateEntry(
                  oldEntry: entry,
                  newAccount: newAcc,
                  newEntryType: type,
                  newTitle: titleCtrl.text,
                  newQuantity: q,
                  newUnitPrice: p,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _loadAll(keepShift: _isViewingPastShift ? _shift : null);
              },
              child: Text(_t('حفظ التعديل', 'Save Changes')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteEntry(LedgerEntry entry) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            Text(_t('حذف الحركة واسترجاع الرصيد؟', 'Delete Entry & Revert?')),
        content: Text(_t(
            'سيتم حذف "${entry.title}" بقيمة ${entry.totalAmount.toStringAsFixed(0)} ج وإرجاع الرصيد والكمية للمخزن تلقائياً.',
            'Delete "${entry.title}" (${entry.totalAmount.toStringAsFixed(0)}) and revert balance & stock automatically?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_t('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_t('تأكيد الحذف', 'Confirm Delete')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _svc.deleteEntry(entry);
      _loadAll(keepShift: _isViewingPastShift ? _shift : null);
    }
  }

  Future<void> _showAddAccountDialog() async {
    final nameCtrl = TextEditingController();
    final balCtrl = TextEditingController(text: '0');
    String selectedColor = _paletteHex.first;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(_t('إضافة ماكينة جديدة', 'Add New Machine')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText:
                      _t('اسم الماكينة (فوري، مصاري، أمان...)', 'Machine Name'),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: balCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _t('الرصيد الافتتاحي', 'Opening Balance'),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _t('لون شريط الماكينة:', 'Strip Color:'),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _paletteHex.map((hex) {
                  final c = _parseColor(hex);
                  final isSel = selectedColor == hex;
                  return InkWell(
                    onTap: () => setSt(() => selectedColor = hex),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: c,
                      child: isSel
                          ? const Icon(Icons.check,
                              size: 16, color: Colors.white)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(_t('إلغاء', 'Cancel'))),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await _svc.addAccount(
                  name: nameCtrl.text.trim(),
                  type: 'pos_machine',
                  initialBalance: double.tryParse(balCtrl.text.trim()) ?? 0,
                  monthlyLimit: 0,
                  colorHex: selectedColor,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _loadAll(keepShift: _isViewingPastShift ? _shift : null);
              },
              child: Text(_t('حفظ الماكينة', 'Save Machine')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAccountActions(PaymentAccount acc) async {
    final editBalCtrl =
        TextEditingController(text: acc.currentBalance.toStringAsFixed(0));
    final addAmountCtrl = TextEditingController();
    final returnAmountCtrl = TextEditingController();
    final cashAdjustCtrl = TextEditingController();
    final cashNoteCtrl = TextEditingController();
    String selectedColor = acc.colorHex;
    String chargeMethod = 'delegate';
    bool isDeferred = false; // false = فوري (خصم من الدرج) | true = آجل (للمندوب)
    bool returnReceivedCash =
        true; // true = استلمت كاش في الدرج | false = خصم من الآجل (مقاصة)
    final isCashDrawer = acc.accountType == 'cash';

    final cashAcc = _accounts.firstWhere(
      (a) => a.accountType == 'cash',
      orElse: () => acc,
    );

    bool isDisabled = false;
    try {
      final dynamic dynAcc = acc;
      isDisabled = (dynAcc.isDisabled == true);
    } catch (_) {}

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Row(
            children: [
              CircleAvatar(
                radius: 7,
                backgroundColor:
                    isDisabled ? Colors.grey : _parseColor(selectedColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDisabled ? '${acc.name} (معطلة)' : acc.name,
                  style: TextStyle(
                    color: isDisabled ? Colors.grey.shade700 : null,
                  ),
                ),
              ),
              if (_canManageEntries && !isCashDrawer)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  tooltip: _t('حذف الماكينة', 'Delete Machine'),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: ctx,
                      builder: (c2) => AlertDialog(
                        title:
                            Text(_t('حذف ${acc.name}؟', 'Delete ${acc.name}?')),
                        content: Text(_t(
                          'سيتم حذف هذه الماكينة نهائياً.',
                          'This machine will be permanently deleted.',
                        )),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c2, false),
                            child: Text(_t('إلغاء', 'Cancel')),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white),
                            onPressed: () => Navigator.pop(c2, true),
                            child: Text(_t('تأكيد الحذف', 'Delete')),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      try {
                        await _svc.deleteAccount(acc.id);
                      } catch (_) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(_t(
                                'حدث خطأ أثناء حذف الماكينة',
                                'Error deleting machine',
                              )),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        }
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      _loadAll(keepShift: _isViewingPastShift ? _shift : null);
                    }
                  },
                ),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.receipt_long),
                      label: Text(_t('كشف حساب الماكينة (كل الحركات)',
                          'Machine Statement')),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showAccountStatementDialog(acc);
                      },
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 1) الرصيد الحالي: مقفول للماكينات (لا يُعدّل يدوياً)
                  if (isCashDrawer) ...[
                    Text(
                      _t('الرصيد الحالي لدرج الكاش:', 'Cash Drawer Balance:'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: editBalCtrl,
                            keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                            decoration: InputDecoration(
                              labelText: _t('الرصيد', 'Balance'),
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final newBal =
                                double.tryParse(editBalCtrl.text.trim()) ??
                                    acc.currentBalance;
                            await _svc.updateAccountBalanceOrLimit(
                              acc.id,
                              balance: newBal,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            _loadAll(
                                keepShift: _isViewingPastShift ? _shift : null);
                          },
                          child: Text(_t('حفظ الرصيد', 'Save')),
                        ),
                      ],
                    ),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: Colors.blueGrey.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline,
                              size: 18, color: Colors.blueGrey),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'الرصيد الحالي (ثابت لا يُعدّل يدوياً)',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.grey.shade700),
                                ),
                                Text(
                                  '${acc.currentBalance.toStringAsFixed(0)} ج.م',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // 2) إيداع / سحب مباشر لدرج الكاش مع منع السالب
                  if (isCashDrawer) ...[
                    const SizedBox(height: 14),
                    const Divider(),
                    Text(
                      _t('إيداع / سحب مباشر من درج الكاش:',
                          'Cash Drawer Deposit / Withdraw:'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: cashAdjustCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _t('المبلغ (ج.م)', 'Amount (EGP)'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: cashNoteCtrl,
                      decoration: InputDecoration(
                        labelText: _t('البيان / السبب (اختياري)', 'Reason'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: Text(_t('إيداع للدرج', 'Deposit')),
                            onPressed: () async {
                              final amt = double.tryParse(
                                      cashAdjustCtrl.text.trim()) ??
                                  0;
                              if (amt <= 0 || _shift == null) return;
                              try {
                                await _svc.adjustCashDrawer(
                                  shift: _shift!,
                                  cashAccount: acc,
                                  amount: amt,
                                  isDeposit: true,
                                  notes: cashNoteCtrl.text.trim().isEmpty
                                      ? null
                                      : cashNoteCtrl.text.trim(),
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                _loadAll(
                                    keepShift:
                                        _isViewingPastShift ? _shift : null);
                              } catch (e) {
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(e
                                          .toString()
                                          .replaceFirst('Exception: ', '')),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.shade800,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.remove, size: 18),
                            label: Text(_t('سحب من الدرج', 'Withdraw')),
                            onPressed: () async {
                              final amt = double.tryParse(
                                      cashAdjustCtrl.text.trim()) ??
                                  0;
                              if (amt <= 0 || _shift == null) return;
                              try {
                                await _svc.adjustCashDrawer(
                                  shift: _shift!,
                                  cashAccount: acc,
                                  amount: amt,
                                  isDeposit: false,
                                  notes: cashNoteCtrl.text.trim().isEmpty
                                      ? null
                                      : cashNoteCtrl.text.trim(),
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                _loadAll(
                                    keepShift:
                                        _isViewingPastShift ? _shift : null);
                              } catch (e) {
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(e
                                          .toString()
                                          .replaceFirst('Exception: ', '')),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],

                  // 3) شحن الماكينة (متاح فقط لو مش معطلة)
                  if (!isCashDrawer && !isDisabled) ...[
                    const SizedBox(height: 14),
                    const Divider(),
                    Text(
                      _t('شحن / إضافة رصيد للماكينة:', 'Add Balance (Top-up):'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: addAmountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _t('مبلغ الشحن (ج.م)', 'Amount (EGP)'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: chargeMethod,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: _t('طريقة الشحن', 'Method'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'delegate',
                          child: Text(_t('المندوب', 'Delegate')),
                        ),
                        DropdownMenuItem(
                          value: 'fawry_yellow',
                          child: Text(
                              _t('كارت فوري الأصفر', 'Fawry Yellow Card')),
                        ),
                        DropdownMenuItem(
                          value: 'vodafone_cash',
                          child: Text(_t('فودافون كاش', 'Vodafone Cash')),
                        ),
                      ],
                      onChanged: (v) =>
                          setSt(() => chargeMethod = v ?? 'delegate'),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: false,
                            label: Text('فوري (كاش)',
                                style: TextStyle(fontSize: 12.5)),
                            icon: Icon(Icons.payments_outlined, size: 16),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text('آجل (للمندوب)',
                                style: TextStyle(fontSize: 12.5)),
                            icon: Icon(Icons.schedule, size: 16),
                          ),
                        ],
                        selected: {isDeferred},
                        onSelectionChanged: (s) =>
                            setSt(() => isDeferred = s.first),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDeferred
                              ? Colors.purple
                              : Colors.green.shade700,
                          foregroundColor: Colors.white,
                        ),
                        icon: Icon(isDeferred
                            ? Icons.schedule
                            : Icons.add_circle_outline),
                        label: Text(isDeferred
                            ? _t('تسجيل شحن آجل للمندوب',
                                'Confirm Deferred Top-up')
                            : _t('إضافة الشحن للماكينة (كاش)',
                                'Confirm Cash Top-up')),
                        onPressed: () async {
                          final add =
                              double.tryParse(addAmountCtrl.text.trim()) ?? 0;
                          if (add <= 0 || _shift == null) return;

                          final methodLabel = chargeMethod == 'fawry_yellow'
                              ? 'كارت فوري الأصفر'
                              : (chargeMethod == 'vodafone_cash'
                                  ? 'فودافون كاش'
                                  : 'المندوب');

                          try {
                            await _svc.topUpAccountFromSource(
                              shift: _shift!,
                              targetAccount: acc,
                              amount: add,
                              sourceAccount: isDeferred ? null : cashAcc,
                              isDeferred: isDeferred,
                              notes:
                                  'تغذية ${acc.name} ($methodLabel)${isDeferred ? " - آجل" : ""}',
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            _loadAll(
                                keepShift: _isViewingPastShift ? _shift : null);
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(e
                                      .toString()
                                      .replaceFirst('Exception: ', '')),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),

                    // 4) مرتجع / سحب رصيد للمندوب
                    const SizedBox(height: 14),
                    const Divider(),
                    const Text(
                      'مرتجع / سحب رصيد للمندوب:',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: returnAmountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'مبلغ المرتجع (ج.م)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: true,
                            label: Text('استلمت كاش بالدرج',
                                style: TextStyle(fontSize: 12)),
                            icon: Icon(Icons.savings_outlined, size: 16),
                          ),
                          ButtonSegment(
                            value: false,
                            label: Text('خصم من الآجل',
                                style: TextStyle(fontSize: 12)),
                            icon: Icon(Icons.sync_alt, size: 16),
                          ),
                        ],
                        selected: {returnReceivedCash},
                        onSelectionChanged: (s) =>
                            setSt(() => returnReceivedCash = s.first),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.orange.shade900,
                          side: BorderSide(color: Colors.orange.shade700),
                        ),
                        icon: const Icon(Icons.keyboard_return),
                        label: const Text('تأكيد المرتجع للمندوب'),
                        onPressed: () async {
                          final amt =
                              double.tryParse(returnAmountCtrl.text.trim()) ??
                                  0;
                          if (amt <= 0 || _shift == null) return;
                          try {
                            await _svc.returnToDelegate(
                              shift: _shift!,
                              machineAccount: acc,
                              cashAccount: cashAcc,
                              amount: amt,
                              receivedCash: returnReceivedCash,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            _loadAll(
                                keepShift: _isViewingPastShift ? _shift : null);
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(e
                                      .toString()
                                      .replaceFirst('Exception: ', '')),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ],

                  // 5) تعطيل / تفعيل الماكينة + تصفية رصيدها لدرج الكاش
                  if (!isCashDrawer) ...[
                    const SizedBox(height: 14),
                    const Divider(),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: Icon(isDisabled
                                ? Icons.play_arrow
                                : Icons.pause_circle_outline),
                            label: Text(
                              isDisabled ? 'إعادة تفعيل الماكينة' : 'تعطيل مؤقت',
                            ),
                            onPressed: () async {
                              try {
                                await _svc.toggleAccountDisabled(
                                  accountId: acc.id,
                                  isDisabled: !isDisabled,
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                await _loadAll(keepShift: _isViewingPastShift ? _shift : null);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(!isDisabled ? _t('تم تعطيل الماكينة مؤقتاً', 'Account disabled') : _t('تم إعادة تفعيل الماكينة', 'Account enabled'))));
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
                                }
                              }
                            },
                          ),
                        ),
                        if (isDisabled && acc.currentBalance > 0) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.teal,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.account_balance_wallet,
                                  size: 16),
                              label: const Text('تصفية للدرج',
                                  style: TextStyle(fontSize: 12.5)),
                              onPressed: () async {
                                if (_shift == null) return;
                                await _svc.liquidateDisabledAccountToCash(
                                  shift: _shift!,
                                  disabledAccount: acc,
                                  cashAccount: cashAcc,
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                _loadAll(
                                    keepShift:
                                        _isViewingPastShift ? _shift : null);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],

                  const SizedBox(height: 12),
                  const Divider(),
                  Text(
                    _t('تغيير لون شريط الماكينة:', 'Strip Color:'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _paletteHex.map((hex) {
                      final c = _parseColor(hex);
                      final isSel = selectedColor == hex;
                      return InkWell(
                        onTap: () async {
                          setSt(() => selectedColor = hex);
                          try {
                            await _svc.updateAccountBalanceOrLimit(
                              acc.id,
                              colorHex: hex,
                            );
                          } catch (_) {}
                          final idx =
                              _accounts.indexWhere((a) => a.id == acc.id);
                          if (idx != -1 && mounted) {
                            _loadAll(
                                keepShift: _isViewingPastShift ? _shift : null);
                          }
                        },
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: c,
                          child: isSel
                              ? const Icon(Icons.check,
                                  size: 15, color: Colors.white)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_t('إغلاق', 'Close')),
            ),
          ],
        ),
      ),
    );
  }

  /// تسليم الشفت وتقفيل اليومية — يضم إجمالي الوارد والمصروف وكل أرصدة الماكينات ودرج الكاش
  Future<void> _showCloseShiftDialog() async {
    List<Map<String, dynamic>> pendingDues = [];
    if (_shift == null) return;
    final totalIn = _entries
        .where((e) => e.entryType != 'expense')
        .fold<double>(0, (s, e) => s + e.totalAmount);
    final totalOut = _entries
        .where((e) => e.entryType == 'expense' && !e.title.startsWith('تغذية رصيد') && !e.title.contains('(خصم من الآجل)'))
        .fold<double>(0, (s, e) => s + e.totalAmount);
    final totalProfit = _entries.fold<double>(0, (s, e) => s + e.profit);

    try {
      pendingDues = await _svc.getPendingDelegateDues();
    } catch (_) {}

    final totalPendingDues = pendingDues.fold<double>(
      0,
      (s, d) => s + ((d['amount'] as num?)?.toDouble() ?? 0),
    );

    final cashAcc = _accounts.firstWhere(
      (a) => a.accountType == 'cash',
      orElse: () => _accounts.first,
    );

    int viewMode = 0;

    final ctrls = {
      for (final a in _accounts)
        a.id: TextEditingController(text: a.currentBalance.toStringAsFixed(0))
    };
    final notesCtrl = TextEditingController();

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          // 1) حساب مبيعات الماكينات التلقائية (أي نقص في رصيد ماكينة يتحول تلقائياً لدرج الكاش المتوقع)
          double machineSalesToCash = 0;
          for (final a in _accounts) {
            if (a.accountType != 'cash') {
              final act =
                  double.tryParse(ctrls[a.id]!.text) ?? a.currentBalance;
              final used = a.currentBalance - act;
              if (used > 0) {
                machineSalesToCash += used;
              }
            }
          }

          final expectedCashWithMachines =
              cashAcc.currentBalance + machineSalesToCash;
          final actualCashInput =
              double.tryParse(ctrls[cashAcc.id]!.text) ?? cashAcc.currentBalance;
          final totalDiff = actualCashInput - expectedCashWithMachines;

          final totalActualAll = _accounts.fold<double>(
            0,
            (s, a) =>
                s + (double.tryParse(ctrls[a.id]!.text) ?? a.currentBalance),
          );
          final netShopBalance = totalActualAll - totalPendingDues;

          return AlertDialog(
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_shift!.shiftType == "evening" ? _t("تقفيل اليوم (مسائي)", "Close Day (Evening)") : _t("تسليم الشفت الصباحي", "Handover Morning Shift")} (${_shift!.shiftDate})',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: (MediaQuery.of(ctx).size.width * 0.92).clamp(320.0, 920.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _statChip(_t('إجمالي الوارد', 'Total In'),
                            totalIn.toStringAsFixed(0), Colors.green),
                        _statChip(_t('المصروف / الخارج', 'Total Out'),
                            totalOut.toStringAsFixed(0), Colors.orange),
                        if (_canManageEntries)
                          _statChip(_t('صافي الربح', 'Net Profit'),
                              totalProfit.toStringAsFixed(0), Colors.blue),
                        if (machineSalesToCash > 0)
                          _statChip('مبيعات مكن للدرج',
                              '+${machineSalesToCash.toStringAsFixed(0)}',
                              Colors.teal),
                        if (totalPendingDues > 0)
                          _statChip(_t('أمانة للمندوبين (آجل)', 'Delegate Dues'),
                              totalPendingDues.toStringAsFixed(0), Colors.purple),
                      ],
                    ),

                    if (pendingDues.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.purple.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.purple.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.notifications_active,
                                    color: Colors.purple, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'يوجد ${totalPendingDues.toStringAsFixed(0)} ج.م مستحقة للمندوبين (شحن آجل)',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                      color: Colors.purple,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...pendingDues.map((due) {
                              final dueAmt =
                                  (due['amount'] as num?)?.toDouble() ?? 0;
                              final dueId = (due['id'] ?? '').toString();
                              final machineId =
                                  (due['account_id'] ?? '').toString();
                              final note =
                                  (due['notes'] ?? 'شحن آجل').toString();
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '• $note: ${dueAmt.toStringAsFixed(0)} ج.م',
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.purple,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () async {
                                        try {
                                          await _svc.payDelegateDue(
                                            shift: _shift!,
                                            cashAccount: cashAcc,
                                            dueId: dueId,
                                            machineAccountId: machineId,
                                            amount: dueAmt,
                                            notes: 'سداد $note عند التقفيل',
                                          );
                                          if (ctx.mounted) {
                                            Navigator.pop(ctx);
                                            await _loadAll(
                                                keepShift: _isViewingPastShift
                                                    ? _shift
                                                    : null);
                                            _showCloseShiftDialog();
                                          }
                                        } catch (e) {
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(e
                                                    .toString()
                                                    .replaceFirst(
                                                        'Exception: ', '')),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                          }
                                        }
                                      },
                                      child: const Text('سداد الآن',
                                          style: TextStyle(fontSize: 12)),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),
                    const Divider(),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _t('أرصدة الماكينات ودرج الكاش:',
                                'Machines & Cash Drawer:'),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13.5),
                          ),
                        ),
                        SegmentedButton<int>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                                value: 0,
                                icon: Icon(Icons.grid_view, size: 16),
                                tooltip: 'مربعات'),
                            ButtonSegment(
                                value: 1,
                                icon: Icon(Icons.view_list, size: 16),
                                tooltip: 'صفوف'),
                            ButtonSegment(
                                value: 2,
                                icon: Icon(Icons.view_agenda_outlined, size: 16),
                                tooltip: 'تفصيلي'),
                          ],
                          selected: {viewMode},
                          onSelectionChanged: (s) =>
                              setSt(() => viewMode = s.first),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (viewMode == 0)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _accounts.map((a) {
                          final col = _parseColor(a.colorHex);
                          return InkWell(
                            onTap: () async {
                              await _showAccountActions(a);
                              await _loadAll(
                                  keepShift:
                                      _isViewingPastShift ? _shift : null);
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                _showCloseShiftDialog();
                              }
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: 170,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 10),
                              decoration: BoxDecoration(
                                color: col.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: col.withValues(alpha: 0.45)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                          radius: 5, backgroundColor: col),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          a.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${a.currentBalance.toStringAsFixed(0)} ج.م',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: col,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      )
                    else if (viewMode == 1)
                      Column(
                        children: _accounts.map((a) {
                          final col = _parseColor(a.colorHex);
                          return InkWell(
                            onTap: () async {
                              await _showAccountActions(a);
                              await _loadAll(
                                  keepShift:
                                      _isViewingPastShift ? _shift : null);
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                _showCloseShiftDialog();
                              }
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: col.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: col.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(radius: 5, backgroundColor: col),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      a.name,
                                      style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  Text(
                                    '${a.currentBalance.toStringAsFixed(0)} ج.م',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                      color: col,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      )
                    else
                      const SizedBox.shrink(),

                    const SizedBox(height: 12),
                    const Divider(),

                    Text(
                      _t('راجع واكتب الأرصدة الفعلية وقت التقفيل (نقص الماكينة يُضاف تلقائياً للدرج):',
                          'Verify and enter actual closing balances:'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    ..._accounts.map((a) {
                      final isCash = a.accountType == 'cash';
                      final expectedVal = isCash ? expectedCashWithMachines : a.currentBalance;
                      final actualVal = double.tryParse(ctrls[a.id]!.text) ?? a.currentBalance;
                      final accDiff = actualVal - expectedVal;
                      final isNeg = a.currentBalance < 0;
                      final diffColor = accDiff.abs() < 0.01 ? Colors.green : (accDiff > 0 ? Colors.teal : Colors.red);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: diffColor.withValues(alpha: 0.35)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: ctrls[a.id],
                              keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                              onChanged: (_) => setSt(() {}),
                              decoration: InputDecoration(
                                labelText: '${a.name} (${_t("المتوقع", "Expected")}: ${expectedVal.toStringAsFixed(0)})',
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(isNeg ? _t("رصيد الماكينة سالب (مضبوط)", "Negative balance") : _t("حالة الحساب", "Account status"), style: TextStyle(fontSize: 11.5, color: isNeg ? Colors.amber.shade800 : Colors.grey)),
                                Text(accDiff.abs() < 0.01 ? _t("مطابق", "Matched") : '${_t("الفرق", "Diff")}: ${accDiff > 0 ? "+" : ""}${accDiff.toStringAsFixed(0)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: diffColor)),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),

                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            totalPendingDues > 0
                                ? 'إجمالي الفعلي: ${totalActualAll.toStringAsFixed(0)} | صافي المحل (بعد خصم المندوبين):'
                                : 'إجمالي الفلوس المُسلَّمة (كاش + مكن):',
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${netShopBalance.toStringAsFixed(0)} ج.م',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: totalDiff.abs() < 0.01
                            ? Colors.green.withValues(alpha: 0.12)
                            : Colors.red.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            totalDiff.abs() < 0.01
                                ? Icons.check_circle
                                : Icons.warning_amber,
                            color: totalDiff.abs() < 0.01
                                ? Colors.green
                                : Colors.red,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(totalDiff.abs() < 0.01
                                ? _t('الحسابات مطابقة 100%',
                                    'Balances match 100%')
                                : '${_t("تنبيه خلل: الفرق", "Discrepancy Alert")}: ${totalDiff.toStringAsFixed(2)}'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(
                          labelText: _t('ملاحظات التقفيل', 'Closing Notes')),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(_t('رجوع', 'Back'))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red, foregroundColor: Colors.white),
                onPressed: () async {
                  final actuals = {
                    for (final a in _accounts)
                      a.id:
                          double.tryParse(ctrls[a.id]!.text) ?? a.currentBalance
                  };
                  await _svc.closeShiftAndOpenNext(
                    shift: _shift!,
                    accounts: _accounts,
                    actualBalances: actuals,
                    notes: notesCtrl.text,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _isViewingPastShift = false;
                  _loadAll();
                },
                child: Text(_t('تأكيد التقفيل والترحيل', 'Confirm & Carry Over')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 220,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isDark ? Colors.white : Color(0xFF0F172A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.grey.shade400 : const Color(0xFF64748B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider).valueOrNull;
    if (!kIsWeb &&
        Platform.isWindows &&
        !_printListenerStarted &&
        authState?.tenant?.id != null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _initCloudPrintListener());
    }

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final isMobile = MediaQuery.of(context).size.width < 700;
    final rawDate =
        _shift?.shiftDate ?? DateTime.now().toIso8601String().split('T').first;
    final formattedDate = _formatDateWithDay(rawDate);
    final shiftButtonLabel = _shift?.shiftType == 'evening'
        ? _t('تقفيل اليوم (مسائي)', 'Close Day (Evening)')
        : _t('تسليم الشفت الصباحي', 'Handover Morning Shift');

    final entryAccs = _entryAccounts;

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'رجوع للرئيسية',
          onPressed: () { if (context.canPop()) { context.pop(); } else { context.go(RouteNames.home); } },
        ),
        title: isMobile
            ? Text(_t('دفتر اليومية', 'Daily Ledger'))
            : Row(
                children: [
                  Flexible(
                    child: Text(
                      _t('دفتر اليومية', 'Daily Ledger'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: (_isViewingPastShift ? Colors.orange : Colors.blue)
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _isViewingPastShift
                            ? Colors.orange.shade400
                            : Colors.blue.shade300,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.calendar_today, size: 15),
                        const SizedBox(width: 6),
                        Text(
                          formattedDate,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        actions: [
          if (_isViewingPastShift)
            TextButton.icon(
              onPressed: _backToTodayShift,
              icon: const Icon(Icons.today, size: 18),
              label: Text(_t('الرجوع لليوم', 'Today')),
            ),

          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                _loadAll(keepShift: _isViewingPastShift ? _shift : null),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isViewingPastShift) ...[
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange.shade400),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.history_toggle_off, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _t(
                          'أنت تعرض الآن يومية بتاريخ سابق ($formattedDate) - لن تؤثر على يومية اليوم.',
                          'Viewing past shift ($formattedDate).',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: _backToTodayShift,
                      child: Text(_t('الرجوع لليوم', 'Back to Today')),
                    ),
                  ],
                ),
              ),
            ],
            if (isMobile) ...[
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blue.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.calendar_today,
                            size: 16, color: Colors.blue),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            formattedDate,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _openPastDateShift,
                      icon: const Icon(Icons.edit_calendar, size: 18),
                      label: Text(
                          _t('فتح يومية بتاريخ سابق', 'Open Past Date Shift')),
                    ),
                    const SizedBox(height: 6),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _isViewingPastShift ? null : _showCloseShiftDialog,
                      icon: const Icon(Icons.lock_clock, size: 18),
                      label: Text(
                        shiftButtonLabel,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            Row(
              children: [
                Text(
                  _t('الوصول السريع', 'Quick Actions'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildQuickActionCard(
                  icon: Icons.lock_clock,
                  title: _t('تسليم الشفت', 'Close Shift'),
                  subtitle: _t('تقفيل الصباحي / المسائي', 'Close current shift'),
                  color: const Color(0xFFE11D48),
                  onTap: () => _isViewingPastShift ? null : _showCloseShiftDialog(),
                ),
                _buildQuickActionCard(
                  icon: Icons.history_toggle_off,
                  title: _t('يومية بتاريخ سابق', 'Past Date Shift'),
                  subtitle: _t('مراجعة يومية قديمة', 'View previous date'),
                  color: const Color(0xFFF59E0B),
                  onTap: _openPastDateShift,
                ),
                _buildQuickActionCard(
                  icon: Icons.archive_outlined,
                  title: _t('أرشيف الورديات', 'Shifts Archive'),
                  subtitle: _t('كل الورديات المغلقة', 'Browse closed shifts'),
                  color: const Color(0xFF6366F1),
                  onTap: _showShiftsArchiveDialog,
                ),
                _buildQuickActionCard(
                  icon: Icons.add_card,
                  title: _t('إضافة ماكينة / خط', 'Add Account'),
                  subtitle: _t('فوري / فودافون كاش', 'New machine or line'),
                  color: const Color(0xFF10B981),
                  onTap: _showAddAccountDialog,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_t('تسجيل حركة جديدة في اليومية', 'New Ledger Entry'),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 185,
                          child: DropdownButtonFormField<String>(
                            initialValue: _entryType,
                            isExpanded: true,
                            decoration: InputDecoration(
                                labelText: _t('النوع', 'Type'),
                                border: const OutlineInputBorder(),
                                isDense: true),
                            items: [
                              DropdownMenuItem(
                                  value: 'sale',
                                  child: Text(_t('مبيعات', 'Sales'),
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'maintenance',
                                  child: Text(_t('صيانة', 'Repair'),
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'cash_in',
                                  child: Text(_t('وارد كاش/مكن', 'Cash/POS In'),
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'expense',
                                  child: Text(
                                      _t('مصروف / خارج', 'Expense / Out'),
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'return',
                                  child: Text(_t('مرتجع', 'Return'),
                                      overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: (v) =>
                                setState(() => _entryType = v ?? 'sale'),
                          ),
                        ),
                        SizedBox(
                          width: 240,
                          child: TextField(
                            controller: _titleCtrl,
                            onChanged: _onTitleChanged,
                            decoration: InputDecoration(
                                labelText: _t('الصنف / البيان (نقطة البيع)',
                                    'Item / Desc (POS)'),
                                border: const OutlineInputBorder(),
                                isDense: true),
                          ),
                        ),
                        SizedBox(
                          width: 80,
                          child: TextField(
                            controller: _qtyCtrl,
                            keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                            decoration: InputDecoration(
                                labelText: _t('العدد', 'Qty'),
                                border: const OutlineInputBorder(),
                                isDense: true),
                          ),
                        ),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: _priceCtrl,
                            keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                            decoration: InputDecoration(
                                labelText: _t('السعر', 'Price'),
                                border: const OutlineInputBorder(),
                                isDense: true),
                          ),
                        ),
                        SizedBox(
                          width: 210,
                          child: DropdownButtonFormField<String>(
                            initialValue:
                                entryAccs.any((a) => a.id == _selectedAccountId)
                                    ? _selectedAccountId
                                    : (entryAccs.isNotEmpty
                                        ? entryAccs.first.id
                                        : null),
                            isExpanded: true,
                            decoration: InputDecoration(
                                labelText: _t('الحساب (درج/فودافون/إنستا/بنك)',
                                    'Account'),
                                border: const OutlineInputBorder(),
                                isDense: true),
                            items: entryAccs
                                .map((a) => DropdownMenuItem(
                                    value: a.id,
                                    child: Text(a.name,
                                        overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedAccountId = v),
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14)),
                          onPressed: () => _submitEntry(printAfter: false),
                          icon: const Icon(Icons.add),
                          label: Text(_t('إضافة', 'Add')),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14)),
                          onPressed: () => _submitEntry(printAfter: true),
                          icon: const Icon(Icons.print),
                          label: Text(_t('إضافة + إيصال', 'Add & Print')),
                        ),
                      ],
                    ),
                    if (_suggestions.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        decoration: BoxDecoration(
                            border: Border.all(color: Colors.blue.shade200),
                            borderRadius: BorderRadius.circular(8)),
                        child: Column(
                          children: _suggestions.map((s) {
                            final nm =
                                (s['name_ar'] ?? s['name'] ?? '').toString();
                            final q = (s['quantity'] as num?)?.toInt() ?? 0;
                            final sp =
                                (s['selling_price'] as num?)?.toDouble() ?? 0;
                            final cp =
                                (s['cost_price'] as num?)?.toDouble() ?? 0;
                            return ListTile(
                              dense: true,
                              title: Text(nm),
                              subtitle: Text(
                                  '${_t("متاح", "Stock")}: $q | ${_t("السعر", "Price")}: $sp'),
                              onTap: () => setState(() {
                                _titleCtrl.text = nm;
                                _selectedInvId = s['id'].toString();
                                _priceCtrl.text = sp.toStringAsFixed(0);
                                _selectedCost = cp;
                                _suggestions = [];
                              }),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_accounts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                    Padding(padding: const EdgeInsetsDirectional.only(end: 10, start: 4), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.filter_list, size: 18), const SizedBox(width: 4), Text(_t('عرض حركات:', 'Filter:'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))])), 
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: ChoiceChip(
                          label: Text(_t('الكل', 'All')),
                          selected: _selectedAccountFilter == null,
                          onSelected: (_) => setState(() => _selectedAccountFilter = null),
                        ),
                      ),
                      ..._accounts.map((a) => Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: ChoiceChip(
                          label: Text(a.name),
                          selected: _selectedAccountFilter == a.id,
                          onSelected: (_) => setState(() => _selectedAccountFilter = a.id),
                        ),
                      )),
                    ],
                  ),
                ),
              ),
            Card(
              elevation: 0, color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: [
                    DataColumn(label: Text(_t('الوقت', 'Time'))),
                    DataColumn(label: Text(_t('النوع', 'Type'))),
                    DataColumn(label: Text(_t('البيان / الصنف', 'Item'))),
                    DataColumn(label: Text(_t('العدد', 'Qty'))),
                    if (_canManageEntries)
                      DataColumn(label: Text(_t('تكلفة القطعة', 'Unit Cost'))),
                    DataColumn(label: Text(_t('الإجمالي', 'Total'))),
                    DataColumn(label: Text(_t('الحساب', 'Account'))),
                    DataColumn(label: Text(_t('إجراءات', 'Actions'))),
                  ],
                  rows: (_selectedAccountFilter == null ? _entries : _entries.where((e) => e.accountId == _selectedAccountFilter).toList()).map((e) {
                    final acc =
                        _accounts.where((a) => a.id == e.accountId).firstOrNull;
                    final isReturn = e.title.contains('مرتجع');
                    final typeLabel = isReturn
                        ? _t('مرتجع', 'Return')
                        : ({
                              'sale': _t('مبيعات', 'Sale'),
                              'maintenance': _t('صيانة', 'Repair'),
                              'cash_in': _t('وارد', 'In'),
                              'expense': _t('مصروف', 'Expense'),
                            }[e.entryType] ??
                            e.entryType);
                    final hh =
                        e.createdAt.toLocal().hour.toString().padLeft(2, '0');
                    final mm =
                        e.createdAt.toLocal().minute.toString().padLeft(2, '0');
                    return DataRow(cells: [
                      DataCell(Text('$hh:$mm')),
                      DataCell(Text(typeLabel,
                          style: TextStyle(
                              color: isReturn
                                  ? Colors.deepOrange
                                  : (e.entryType == 'expense'
                                      ? Colors.red
                                      : Colors.green),
                              fontWeight: FontWeight.bold))),
                      DataCell(Text(e.title)),
                      DataCell(Text('${e.quantity}')),
                      if (_canManageEntries)
                        DataCell(Text(
                          e.costPrice > 0
                              ? e.costPrice.toStringAsFixed(0)
                              : '-',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        )),
                      DataCell(Text(e.totalAmount.toStringAsFixed(0))),
                      DataCell(Text(acc?.name ?? '-')),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.print,
                                  color: Colors.blue, size: 20),
                              tooltip: _t('طباعة إيصال', 'Print Receipt'),
                              onPressed: () => _showReceiptPreview(e, acc),
                            ),
                            if (!_entries.any((x) => x.title.contains('مرتجع') && x.title.contains(e.title)) && (e.entryType == 'sale' ||
                                    e.entryType == 'maintenance') &&
                                !isReturn)
                              IconButton(
                                icon: const Icon(Icons.assignment_return,
                                    color: Colors.deepOrange, size: 20),
                                tooltip: _t('مرتجع', 'Return'),
                                onPressed: () => _showReturnDialog(e),
                              ),
                            if (_canManageEntries) ...[
                              IconButton(
                                icon: const Icon(Icons.edit,
                                    color: Colors.orange, size: 20),
                                tooltip: _t('تعديل', 'Edit'),
                                onPressed: () => _showEditEntryDialog(e),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red, size: 20),
                                tooltip: _t('حذف', 'Delete'),
                                onPressed: () => _confirmDeleteEntry(e),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ]);
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statChip(String label, String val, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: c)),
            Text(val,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: c)),
          ],
        ),
      );
}
