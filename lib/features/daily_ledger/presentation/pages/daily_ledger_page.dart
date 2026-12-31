import 'package:flutter/foundation.dart';
// lib/features/daily_ledger/presentation/pages/daily_ledger_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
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
  List<PaymentAccount> get _homeAccounts => _accounts
      .where((a) => a.accountType == 'cash' || a.accountType == 'pos_machine')
      .toList();
  DailyShift? _shift;
  bool _isViewingPastShift = false;
  List<LedgerEntry> _entries = [];
  String _entryType = 'sale';
  String? _selectedAccountId;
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
    setState(() => _loading = true);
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
          _selectedAccountId ??= accs.isNotEmpty ? accs.first.id : null;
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
    final dateStr = picked.toIso8601String().split('T').first;
    final todayStr = now.toIso8601String().split('T').first;
    if (dateStr == todayStr) {
      setState(() => _isViewingPastShift = false);
      await _loadAll();
      return;
    }

    setState(() => _loading = true);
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
          content: Text(_t('أدخل البيان والمبلغ واختر الماكينة/درج الكاش',
              'Enter description, amount and account')),
        ),
      );
      return;
    }
    final acc = _accounts.firstWhere((a) => a.id == _selectedAccountId);
    final total = price * qty;
    if (_entryType != 'expense' &&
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
    final savedEntry = await _svc.addEntry(
      shift: _shift!,
      account: acc,
      entryType: _entryType,
      title: title,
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
      builder: (ctx) => AlertDialog(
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
      ),
    );
  }

  Future<void> _showShiftsArchiveDialog() async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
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
          width: 720,
          height: 450,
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
      ),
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
                          keyboardType: TextInputType.number,
                          decoration:
                              InputDecoration(labelText: _t('العدد', 'Qty')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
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
    String selectedColor = acc.colorHex;
    String chargeMethod = 'delegate';
    final isCashDrawer = acc.accountType == 'cash';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Row(
            children: [
              CircleAvatar(
                  radius: 7, backgroundColor: _parseColor(selectedColor)),
              const SizedBox(width: 8),
              Expanded(child: Text(acc.name)),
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
                        final dynamic svcDyn = _svc;
                        await svcDyn.deleteAccount(acc.id);
                      } catch (_) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(_t(
                                'أضف دالة deleteAccount في daily_ledger_service.dart',
                                'Add deleteAccount in daily_ledger_service.dart',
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
            width: 390,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.receipt_long),
                      label: Text(_t('كشف حساب الماكينة (كل التغذيات)',
                          'Machine Statement')),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showAccountStatementDialog(acc);
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _t('الرصيد الافتتاحي / الحالي:', 'Opening Balance:'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: editBalCtrl,
                          keyboardType: TextInputType.number,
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
                  const SizedBox(height: 14),
                  if (!isCashDrawer) ...[
                    const Divider(),
                    Text(
                      _t('شحن / تغذية الماكينة:', 'Add Balance (Top-up):'),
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
                          child:
                              Text(_t('كارت فوري الأصفر', 'Fawry Yellow Card')),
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
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.add_circle_outline),
                        label:
                            Text(_t('إضافة الشحن للماكينة', 'Confirm Top-up')),
                        onPressed: () async {
                          final add =
                              double.tryParse(addAmountCtrl.text.trim()) ?? 0;
                          if (add <= 0) return;

                          final methodLabel = chargeMethod == 'fawry_yellow'
                              ? 'كارت فوري الأصفر'
                              : (chargeMethod == 'vodafone_cash'
                                  ? 'فودافون كاش'
                                  : 'المندوب');

                          if (_shift != null) {
                            await _svc.addEntry(
                              shift: _shift!,
                              account: acc,
                              entryType: 'cash_in',
                              title: 'تغذية ${acc.name} ($methodLabel)',
                              quantity: 1,
                              unitPrice: add,
                              costPrice: 0,
                            );
                          } else {
                            await _svc.updateAccountBalanceOrLimit(
                              acc.id,
                              balance: acc.currentBalance + add,
                            );
                          }

                          if (ctx.mounted) Navigator.pop(ctx);
                          _loadAll(
                              keepShift: _isViewingPastShift ? _shift : null);
                        },
                      ),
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
                            final dynamic svcDyn = _svc;
                            await svcDyn.updateAccountColor(acc.id, hex);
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

  Future<void> _showCloseShiftDialog() async {
    if (_shift == null) return;
    final ctrls = {
      for (final a in _accounts)
        a.id: TextEditingController(text: a.currentBalance.toStringAsFixed(0))
    };
    final notesCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          double totalDiff = 0;
          for (final a in _accounts) {
            totalDiff +=
                ((double.tryParse(ctrls[a.id]!.text) ?? a.currentBalance) -
                    a.currentBalance);
          }
          return AlertDialog(
            title: Text(
                '${_shift!.shiftType == "evening" ? _t("تقفيل اليوم (مسائي)", "Close Day (Evening)") : _t("تسليم الشفت الصباحي", "Handover Morning Shift")} (${_shift!.shiftDate})'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_t('راجع الأرصدة الفعلية في الدرج والماكينات:',
                        'Verify actual balances:')),
                    const SizedBox(height: 8),
                    ..._accounts.map((a) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TextField(
                            controller: ctrls[a.id],
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setSt(() {}),
                            decoration: InputDecoration(
                              labelText:
                                  '${a.name} (${_t("المتوقع", "Expected")}: ${a.currentBalance.toStringAsFixed(0)})',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        )),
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
                child:
                    Text(_t('تأكيد التقفيل والترحيل', 'Confirm & Carry Over')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAccountCard(PaymentAccount a) {
    final c = _parseColor(a.colorHex);
    return InkWell(
      onTap: () => _showAccountActions(a),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 155,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.withValues(alpha: 0.45), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: c,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(8)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${a.currentBalance.toStringAsFixed(0)} ${_t("ج.م", "EGP")}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: c,
                    ),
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
    if (!kIsWeb && Platform.isWindows &&
        !_printListenerStarted &&
        authState?.tenant?.id != null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _initCloudPrintListener());
    }

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final isMobile = MediaQuery.of(context).size.width < 700;
    final totalIn = _entries
        .where((e) => e.entryType != 'expense')
        .fold<double>(0, (s, e) => s + e.totalAmount);
    final totalOut = _entries
        .where((e) => e.entryType == 'expense')
        .fold<double>(0, (s, e) => s + e.totalAmount);
    final totalProfit = _entries.fold<double>(0, (s, e) => s + e.profit);
    final rawDate =
        _shift?.shiftDate ?? DateTime.now().toIso8601String().split('T').first;
    final formattedDate = _formatDateWithDay(rawDate);
    final shiftButtonLabel = _shift?.shiftType == 'evening'
        ? _t('تقفيل اليوم (مسائي)', 'Close Day (Evening)')
        : _t('تسليم الشفت الصباحي', 'Handover Morning Shift');

    return Scaffold(
      appBar: AppBar(
        title: isMobile
            ? Text(_t('دفتر اليومية', 'Daily Ledger'))
            : Row(
                children: [
                  Flexible(
                    child: Text(
                      _t('دفتر اليومية', 'Daily Ledger'),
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
            )
          else
            IconButton(
              icon: const Icon(Icons.edit_calendar),
              tooltip: _t('فتح يومية بتاريخ سابق', 'Open Past Date Shift'),
              onPressed: _openPastDateShift,
            ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: _t('أرشيف الورديات السابقة', 'Shifts Archive'),
            onPressed: _showShiftsArchiveDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                _loadAll(keepShift: _isViewingPastShift ? _shift : null),
          ),
          if (!isMobile)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white),
                onPressed: _showCloseShiftDialog,
                icon: const Icon(Icons.lock_clock, size: 18),
                label: Text(shiftButtonLabel),
              ),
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
                      onPressed: _showCloseShiftDialog,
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
                  _t('الماكينات ودرج الكاش', 'Machines & Cash Drawer'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                TextButton.icon(
                    onPressed: _showAddAccountDialog,
                    icon: const Icon(Icons.add_card),
                    label: Text(_t('إضافة ماكينة', 'Add Machine'))),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _homeAccounts.map((a) => _buildAccountCard(a)).toList(),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _statChip(_t('إجمالي الوارد', 'Total In'),
                    totalIn.toStringAsFixed(0), Colors.green),
                _statChip(_t('المصروف / الخارج', 'Total Out'),
                    totalOut.toStringAsFixed(0), Colors.orange),
                if (_canManageEntries)
                  _statChip(_t('صافي الربح (للمدير)', 'Net Profit (Admin)'),
                      totalProfit.toStringAsFixed(0), Colors.blue),
              ],
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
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
                                labelText: _t('البيان / الصنف (أول حرفين)',
                                    'Item / Desc (2+ chars)'),
                                border: const OutlineInputBorder(),
                                isDense: true),
                          ),
                        ),
                        SizedBox(
                          width: 80,
                          child: TextField(
                            controller: _qtyCtrl,
                            keyboardType: TextInputType.number,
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
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                                labelText: _t('السعر', 'Price'),
                                border: const OutlineInputBorder(),
                                isDense: true),
                          ),
                        ),
                        SizedBox(
                          width: 210,
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedAccountId,
                            isExpanded: true,
                            decoration: InputDecoration(
                                labelText: _t(
                                    'الماكينة / درج الكاش', 'Machine / Cash'),
                                border: const OutlineInputBorder(),
                                isDense: true),
                            items: _accounts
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
                              backgroundColor: Colors.green.shade700,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14)),
                          onPressed: () => _submitEntry(printAfter: false),
                          icon: const Icon(Icons.add),
                          label: Text(_t('إضافة', 'Add')),
                        ),
                        if (_entryType == 'sale' || _entryType == 'maintenance')
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade700,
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
            Card(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: [
                    DataColumn(label: Text(_t('الوقت', 'Time'))),
                    DataColumn(label: Text(_t('النوع', 'Type'))),
                    DataColumn(label: Text(_t('البيان / الصنف', 'Item'))),
                    DataColumn(label: Text(_t('العدد', 'Qty'))),
                    DataColumn(label: Text(_t('الإجمالي', 'Total'))),
                    DataColumn(label: Text(_t('الحساب', 'Account'))),
                    DataColumn(label: Text(_t('إجراءات', 'Actions'))),
                  ],
                  rows: _entries.map((e) {
                    final acc =
                        _accounts.where((a) => a.id == e.accountId).firstOrNull;
                    final typeLabel = {
                          'sale': _t('مبيعات', 'Sale'),
                          'maintenance': _t('صيانة', 'Repair'),
                          'cash_in': _t('وارد', 'In'),
                          'expense': _t('مصروف', 'Expense'),
                        }[e.entryType] ??
                        e.entryType;
                    final hh =
                        e.createdAt.toLocal().hour.toString().padLeft(2, '0');
                    final mm =
                        e.createdAt.toLocal().minute.toString().padLeft(2, '0');
                    return DataRow(cells: [
                      DataCell(Text('$hh:$mm')),
                      DataCell(Text(typeLabel,
                          style: TextStyle(
                              color: e.entryType == 'expense'
                                  ? Colors.red
                                  : Colors.green,
                              fontWeight: FontWeight.bold))),
                      DataCell(Text(e.title)),
                      DataCell(Text('${e.quantity}')),
                      DataCell(Text(e.totalAmount.toStringAsFixed(0))),
                      DataCell(Text(acc?.name ?? '-')),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (e.entryType != 'expense')
                              IconButton(
                                icon: const Icon(Icons.print,
                                    color: Colors.blue, size: 20),
                                tooltip: _t('طباعة إيصال', 'Print Receipt'),
                                onPressed: () => _showReceiptPreview(e, acc),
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