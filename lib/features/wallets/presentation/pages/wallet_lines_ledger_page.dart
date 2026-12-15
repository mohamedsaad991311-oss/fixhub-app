import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

enum WalletChannel { vodafoneCash, instapay }

enum WalletTxType { withdraw, deposit }

enum CommissionTarget { wallet, cashDrawer }

class WalletLine {
  final String id;
  final WalletChannel channel;
  final String label;
  final String numberOrHandle;
  double balance;
  double monthlyLimit;
  double usedLimit;
  double walletCommissionTotal;
  double cashDrawerCommissionTotal;

  WalletLine({
    required this.id,
    required this.channel,
    required this.label,
    required this.numberOrHandle,
    required this.balance,
    required this.monthlyLimit,
    this.usedLimit = 0,
    this.walletCommissionTotal = 0,
    this.cashDrawerCommissionTotal = 0,
  });

  double get remainingLimit =>
      (monthlyLimit - usedLimit) < 0 ? 0 : (monthlyLimit - usedLimit);

  Map<String, dynamic> toJson() => {
        'id': id,
        'channel': channel.name,
        'label': label,
        'numberOrHandle': numberOrHandle,
        'balance': balance,
        'monthlyLimit': monthlyLimit,
        'usedLimit': usedLimit,
        'walletCommissionTotal': walletCommissionTotal,
        'cashDrawerCommissionTotal': cashDrawerCommissionTotal,
      };

  factory WalletLine.fromJson(Map<String, dynamic> j) => WalletLine(
        id: '${j['id'] ?? ''}',
        channel: j['channel'] == 'instapay'
            ? WalletChannel.instapay
            : WalletChannel.vodafoneCash,
        label: '${j['label'] ?? ''}',
        numberOrHandle: '${j['numberOrHandle'] ?? ''}',
        balance: (j['balance'] as num?)?.toDouble() ?? 0,
        monthlyLimit: (j['monthlyLimit'] as num?)?.toDouble() ?? 200000,
        usedLimit: (j['usedLimit'] as num?)?.toDouble() ?? 0,
        walletCommissionTotal:
            (j['walletCommissionTotal'] as num?)?.toDouble() ?? 0,
        cashDrawerCommissionTotal:
            (j['cashDrawerCommissionTotal'] as num?)?.toDouble() ?? 0,
      );
}

class WalletTxRecord {
  final String id;
  final String lineId;
  final WalletTxType type;
  final double amount;
  final double commission;
  final CommissionTarget commissionTarget;
  final double balanceAfter;
  final double remainingLimitAfter;
  final String note;
  final DateTime createdAt;

  WalletTxRecord({
    required this.id,
    required this.lineId,
    required this.type,
    required this.amount,
    required this.commission,
    required this.commissionTarget,
    required this.balanceAfter,
    required this.remainingLimitAfter,
    required this.note,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'lineId': lineId,
        'type': type.name,
        'amount': amount,
        'commission': commission,
        'commissionTarget': commissionTarget.name,
        'balanceAfter': balanceAfter,
        'remainingLimitAfter': remainingLimitAfter,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  factory WalletTxRecord.fromJson(Map<String, dynamic> j) => WalletTxRecord(
        id: '${j['id'] ?? ''}',
        lineId: '${j['lineId'] ?? ''}',
        type: j['type'] == 'deposit'
            ? WalletTxType.deposit
            : WalletTxType.withdraw,
        amount: (j['amount'] as num?)?.toDouble() ?? 0,
        commission: (j['commission'] as num?)?.toDouble() ?? 0,
        commissionTarget: j['commissionTarget'] == 'cashDrawer'
            ? CommissionTarget.cashDrawer
            : CommissionTarget.wallet,
        balanceAfter: (j['balanceAfter'] as num?)?.toDouble() ?? 0,
        remainingLimitAfter:
            (j['remainingLimitAfter'] as num?)?.toDouble() ?? 0,
        note: '${j['note'] ?? ''}',
        createdAt:
            DateTime.tryParse('${j['createdAt'] ?? ''}') ?? DateTime.now(),
      );
}

class WalletLinesLedgerPage extends StatefulWidget {
  const WalletLinesLedgerPage({super.key});
  @override
  State<WalletLinesLedgerPage> createState() => _WalletLinesLedgerPageState();
}

class _WalletLinesLedgerPageState extends State<WalletLinesLedgerPage> {
  static const _boxName = 'wallet_lines_box';
  Box? _box;
  WalletChannel? _filterChannel;
  String? _selectedLineId;
  WalletTxType _txType = WalletTxType.withdraw;
  CommissionTarget _commTarget = CommissionTarget.wallet;

  final _amountCtrl = TextEditingController();
  final _commCtrl = TextEditingController(text: '0');
  final _noteCtrl = TextEditingController();

  final List<WalletLine> _lines = [
    WalletLine(
      id: 'l1',
      channel: WalletChannel.vodafoneCash,
      label: 'خط فودافون 1',
      numberOrHandle: '01000000001',
      balance: 15000,
      monthlyLimit: 200000,
    ),
    WalletLine(
      id: 'l2',
      channel: WalletChannel.instapay,
      label: 'حساب إنستا باي',
      numberOrHandle: 'shop@instapay',
      balance: 25000,
      monthlyLimit: 60000,
    ),
  ];
  final List<WalletTxRecord> _txs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _commCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final b = Hive.isBoxOpen(_boxName)
        ? Hive.box(_boxName)
        : await Hive.openBox(_boxName);
    final rl = b.get('lines') as String?;
    final rt = b.get('txs') as String?;
    if (!mounted) return;
    setState(() {
      _box = b;
      if (rl != null && rl.isNotEmpty) {
        _lines
          ..clear()
          ..addAll((jsonDecode(rl) as List).map(
              (e) => WalletLine.fromJson(Map<String, dynamic>.from(e as Map))));
      }
      if (rt != null && rt.isNotEmpty) {
        _txs
          ..clear()
          ..addAll((jsonDecode(rt) as List).map((e) =>
              WalletTxRecord.fromJson(Map<String, dynamic>.from(e as Map))));
      }
    });
  }

  Future<void> _save() async {
    final b = _box;
    if (b == null) return;
    await b.put('lines', jsonEncode(_lines.map((e) => e.toJson()).toList()));
    await b.put('txs', jsonEncode(_txs.map((e) => e.toJson()).toList()));
  }

  List<WalletLine> get _visible => _filterChannel == null
      ? _lines
      : _lines.where((l) => l.channel == _filterChannel).toList();

  WalletLine? get _active {
    final list = _visible;
    if (list.isEmpty) return null;
    return list.firstWhere(
      (l) => l.id == _selectedLineId,
      orElse: () => list.first,
    );
  }

  void _msg(String m, {Color? bg}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m), backgroundColor: bg));
  }

  Future<void> _applyTx() async {
    final line = _active;
    if (line == null) return;
    final amt = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    final comm = double.tryParse(_commCtrl.text.trim()) ?? 0;
    if (amt <= 0 || comm < 0) {
      _msg('أدخل مبلغاً صحيحاً', bg: Colors.red);
      return;
    }
    if (amt > line.remainingLimit) {
      _msg(
        'المبلغ يتجاوز الليمت المتبقي (${line.remainingLimit.toStringAsFixed(0)})',
        bg: Colors.orange,
      );
      return;
    }
    setState(() {
      line.usedLimit += amt;
      if (_txType == WalletTxType.withdraw) {
        line.balance += amt;
      } else {
        line.balance -= amt;
      }
      if (_commTarget == CommissionTarget.wallet) {
        line.walletCommissionTotal += comm;
        line.balance += comm;
      } else {
        line.cashDrawerCommissionTotal += comm;
      }
      _txs.insert(
        0,
        WalletTxRecord(
          id: '${DateTime.now().microsecondsSinceEpoch}',
          lineId: line.id,
          type: _txType,
          amount: amt,
          commission: comm,
          commissionTarget: _commTarget,
          balanceAfter: line.balance,
          remainingLimitAfter: line.remainingLimit,
          note: _noteCtrl.text.trim(),
          createdAt: DateTime.now(),
        ),
      );
    });
    _amountCtrl.clear();
    _commCtrl.text = '0';
    _noteCtrl.clear();
    await _save();
    _msg('تم تحديث الرصيد والليمت والعمولة', bg: Colors.green);
  }

  Future<void> _resetMonthly() async {
    final line = _active;
    if (line == null) return;
    setState(() {
      line.usedLimit = 0;
    });
    await _save();
    _msg('تم تصفير العداد الشهري للخط');
  }

  Future<void> _addLineDialog() async {
    final lbl = TextEditingController();
    final numC = TextEditingController();
    final balC = TextEditingController(text: '0');
    final limC = TextEditingController(text: '200000');
    var ch = _filterChannel ?? WalletChannel.vodafoneCash;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('إضافة خط / حساب'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<WalletChannel>(
                  initialValue: ch,
                  items: const [
                    DropdownMenuItem(
                        value: WalletChannel.vodafoneCash,
                        child: Text('فودافون كاش')),
                    DropdownMenuItem(
                        value: WalletChannel.instapay,
                        child: Text('إنستا باي')),
                  ],
                  onChanged: (v) => setS(() => ch = v ?? ch),
                ),
                TextField(
                    controller: lbl,
                    decoration: const InputDecoration(labelText: 'اسم الخط')),
                TextField(
                    controller: numC,
                    decoration:
                        const InputDecoration(labelText: 'الرقم أو الحساب')),
                TextField(
                    controller: balC,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'الرصيد الحالي')),
                TextField(
                    controller: limC,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'الليمت الشهري')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final b = double.tryParse(balC.text.trim()) ?? 0;
                final l = double.tryParse(limC.text.trim()) ?? 200000;
                if (lbl.text.trim().isEmpty || numC.text.trim().isEmpty) return;
                final nl = WalletLine(
                  id: '${DateTime.now().microsecondsSinceEpoch}',
                  channel: ch,
                  label: lbl.text.trim(),
                  numberOrHandle: numC.text.trim(),
                  balance: b,
                  monthlyLimit: l,
                );
                setState(() {
                  _lines.add(nl);
                  _selectedLineId = nl.id;
                });
                await _save();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    lbl.dispose();
    numC.dispose();
    balC.dispose();
    limC.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = _active;
    final rows = line == null
        ? <WalletTxRecord>[]
        : _txs.where((t) => t.lineId == line.id).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('المحافظ والخطوط'),
        actions: [
          IconButton(
              onPressed: _addLineDialog,
              icon: const Icon(Icons.add_card),
              tooltip: 'إضافة خط'),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                    label: const Text('الكل'),
                    selected: _filterChannel == null,
                    onSelected: (_) => setState(() => _filterChannel = null)),
                ChoiceChip(
                    label: const Text('فودافون كاش'),
                    selected: _filterChannel == WalletChannel.vodafoneCash,
                    onSelected: (_) => setState(
                        () => _filterChannel = WalletChannel.vodafoneCash)),
                ChoiceChip(
                    label: const Text('إنستا باي'),
                    selected: _filterChannel == WalletChannel.instapay,
                    onSelected: (_) => setState(
                        () => _filterChannel = WalletChannel.instapay)),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _visible.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final item = _visible[i];
                  final sel = line?.id == item.id;
                  return InkWell(
                    onTap: () => setState(() => _selectedLineId = item.id),
                    child: Container(
                      width: 230,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: sel
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.shade400,
                          width: sel ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${item.label} (${item.channel == WalletChannel.vodafoneCash ? "فودافون كاش" : "إنستا باي"})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text('الرصيد: ${item.balance.toStringAsFixed(0)}'),
                          Text(
                              'الليمت المتبقي: ${item.remainingLimit.toStringAsFixed(0)} / ${item.monthlyLimit.toStringAsFixed(0)}'),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            if (line != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'حركة على: ${line.label} (${line.numberOrHandle})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextButton.icon(
                            onPressed: _resetMonthly,
                            icon: const Icon(Icons.restart_alt),
                            label: const Text('تصفير العداد الشهري'),
                          ),
                        ],
                      ),
                      Text(
                        'الرصيد الحالي: ${line.balance.toStringAsFixed(0)} | الليمت المتبقي: ${line.remainingLimit.toStringAsFixed(0)} | عمولة محفظة: ${line.walletCommissionTotal.toStringAsFixed(0)} | عمولة درج الكاش: ${line.cashDrawerCommissionTotal.toStringAsFixed(0)}',
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<WalletTxType>(
                        segments: const [
                          ButtonSegment(
                              value: WalletTxType.withdraw, label: Text('سحب')),
                          ButtonSegment(
                              value: WalletTxType.deposit,
                              label: Text('إيداع')),
                        ],
                        selected: {_txType},
                        onSelectionChanged: (s) =>
                            setState(() => _txType = s.first),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _amountCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'المبلغ',
                                  border: OutlineInputBorder()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _commCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'العمولة',
                                  border: OutlineInputBorder()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<CommissionTarget>(
                        segments: const [
                          ButtonSegment(
                              value: CommissionTarget.wallet,
                              label: Text('العمولة على المحفظة')),
                          ButtonSegment(
                              value: CommissionTarget.cashDrawer,
                              label: Text('العمولة في درج الكاش')),
                        ],
                        selected: {_commTarget},
                        onSelectionChanged: (s) =>
                            setState(() => _commTarget = s.first),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _noteCtrl,
                        decoration: const InputDecoration(
                            labelText: 'ملاحظة (اختياري)',
                            border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: _applyTx,
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('تحديث'),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            const Text(
              'كشف حساب الخط (جدول الحركات)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('النوع')),
                  DataColumn(label: Text('المبلغ')),
                  DataColumn(label: Text('العمولة')),
                  DataColumn(label: Text('مكان العمولة')),
                  DataColumn(label: Text('الليمت المتبقي')),
                  DataColumn(label: Text('الرصيد بعد')),
                  DataColumn(label: Text('ملاحظة')),
                ],
                rows: rows
                    .map(
                      (r) => DataRow(
                        cells: [
                          DataCell(Text(r.type == WalletTxType.withdraw
                              ? 'سحب'
                              : 'إيداع')),
                          DataCell(Text(r.amount.toStringAsFixed(0))),
                          DataCell(Text(r.commission.toStringAsFixed(0))),
                          DataCell(Text(
                              r.commissionTarget == CommissionTarget.wallet
                                  ? 'على المحفظة'
                                  : 'درج الكاش')),
                          DataCell(
                              Text(r.remainingLimitAfter.toStringAsFixed(0))),
                          DataCell(Text(r.balanceAfter.toStringAsFixed(0))),
                          DataCell(Text(r.note)),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
