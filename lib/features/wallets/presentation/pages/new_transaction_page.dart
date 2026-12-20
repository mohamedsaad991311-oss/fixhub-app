import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../data/models/wallet_line.dart';
import '../providers/wallet_provider.dart';

class NewTransactionPage extends ConsumerStatefulWidget {
  final WalletLine line;
  final String initialType; // 'withdraw' أو 'deposit'

  const NewTransactionPage({
    super.key,
    required this.line,
    required this.initialType,
  });

  @override
  ConsumerState<NewTransactionPage> createState() => _NewTransactionPageState();
}

class _NewTransactionPageState extends ConsumerState<NewTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  late String _txType;
  bool _saving = false;
  double _enteredAmount = 0;

  @override
  void initState() {
    super.initState();
    _txType = widget.initialType;
    _amountCtrl.addListener(() {
      setState(() {
        _enteredAmount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
      });
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _fmt(double v) => NumberFormat('#,##0.##', 'en_US').format(v);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final repo = ref.read(walletRepositoryProvider);
      await repo.recordTransaction(
        lineId: widget.line.id,
        txType: _txType,
        amount: double.parse(_amountCtrl.text.trim()),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );

      ref.invalidate(walletLinesProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم تسجيل العملية بنجاح')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('حصل خطأ: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final commission = (_enteredAmount * line.commissionRate) / 100;
    final total = _enteredAmount + commission;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _txType == 'withdraw' ? 'عملية سحب جديدة' : 'عملية إيداع جديدة',
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    elevation: 0,
                    color: Colors.grey.shade100,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${line.providerName} - ${line.phoneNumber}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'المتاح يومياً: ${_fmt(line.dailyLimitRemaining)} ج',
                          ),
                          Text(
                            'المتاح شهرياً: ${_fmt(line.monthlyLimitRemaining)} ج',
                          ),
                          Text('نسبة العمولة: ${line.commissionRate}%'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    children: [
                      ChoiceChip(
                        label: const Text('سحب'),
                        selected: _txType == 'withdraw',
                        onSelected: (_) => setState(() => _txType = 'withdraw'),
                      ),
                      ChoiceChip(
                        label: const Text('إيداع'),
                        selected: _txType == 'deposit',
                        onSelected: (_) => setState(() => _txType = 'deposit'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'المبلغ (جنيه)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final val = double.tryParse(v?.trim() ?? '');
                      if (val == null || val <= 0) return 'أدخل مبلغ صحيح';
                      if (val > line.dailyLimitRemaining) {
                        return 'المبلغ أكبر من الليمت اليومي المتاح';
                      }
                      if (val > line.monthlyLimitRemaining) {
                        return 'المبلغ أكبر من الليمت الشهري المتاح';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات (اختياري)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_enteredAmount > 0)
                    Card(
                      elevation: 0,
                      color: Colors.teal.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('العمولة المحسوبة:'),
                                Text(
                                  '${_fmt(commission)} ج',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('الإجمالي بالعمولة:'),
                                Text(
                                  '${_fmt(total)} ج',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('تأكيد وتنفيذ العملية'),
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
