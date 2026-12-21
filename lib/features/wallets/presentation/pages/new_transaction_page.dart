import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/wallet_line.dart';
import '../providers/wallet_provider.dart';

class NewTransactionPage extends ConsumerStatefulWidget {
  final WalletLine? initialLine;
  final String initialTxType; // 'deposit' أو 'withdraw'

  const NewTransactionPage({
    super.key,
    this.initialLine,
    this.initialTxType = 'deposit',
  });

  @override
  ConsumerState<NewTransactionPage> createState() => _NewTransactionPageState();
}

class _NewTransactionPageState extends ConsumerState<NewTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _providerFeeCtrl = TextEditingController(text: '0');
  final _shopCommissionCtrl = TextEditingController(text: '0');
  final _noteCtrl = TextEditingController();

  String _txType = 'deposit';
  String? _selectedLineId;
  bool _saving = false;
  bool _providerFeeEditedManually = false;
  bool _commissionEditedManually = false;

  @override
  void initState() {
    super.initState();
    _txType = widget.initialTxType;
    _selectedLineId = widget.initialLine?.id;
    _amountCtrl.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onAmountChanged);
    _amountCtrl.dispose();
    _providerFeeCtrl.dispose();
    _shopCommissionCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  double get _amount => double.tryParse(_amountCtrl.text.trim()) ?? 0.0;

  double get _providerFee {
    if (_txType != 'deposit') return 0.0;
    return double.tryParse(_providerFeeCtrl.text.trim()) ?? 0.0;
  }

  double _calcAutoProviderFee(WalletLine line) {
    if (_txType != 'deposit' || _amount <= 0) return 0.0;
    return (_amount * line.providerFeePercent / 100.0) + line.providerFeeFixed;
  }

  void _onAmountChanged() {
    setState(() {
      final lines = ref.read(walletLinesProvider).value ?? [];
      final line = _findLine(lines);

      if (!_providerFeeEditedManually) {
        if (line != null && _txType == 'deposit' && _amount > 0) {
          _providerFeeCtrl.text = _calcAutoProviderFee(line).toStringAsFixed(2);
        } else {
          _providerFeeCtrl.text = '0';
        }
      }

      if (!_commissionEditedManually) {
        if (line != null && _amount > 0) {
          // تلقائي 1% (10 جنيه على الألف) إن لم تكن للخط نسبة محددة
          final rate = line.commissionRate > 0 ? line.commissionRate : 1.0;
          final autoCommission = (_amount * rate / 100.0);
          _shopCommissionCtrl.text = autoCommission.toStringAsFixed(2);
        } else {
          _shopCommissionCtrl.text = '0';
        }
      }
    });
  }

  WalletLine? _findLine(List<WalletLine> lines) {
    if (lines.isEmpty) return null;
    if (_selectedLineId != null) {
      for (final l in lines) {
        if (l.id == _selectedLineId) return l;
      }
    }
    if (widget.initialLine != null) {
      for (final l in lines) {
        if (l.id == widget.initialLine!.id) return l;
      }
    }
    return lines.first;
  }

  ({String label, Color color, IconData icon}) _providerStyle(String provider) {
    switch (provider) {
      case 'vodafone_cash':
        return (
          label: 'فودافون كاش',
          color: Colors.red,
          icon: Icons.account_balance_wallet,
        );
      case 'orange_cash':
        return (
          label: 'أورانج كاش',
          color: Colors.deepOrange,
          icon: Icons.account_balance_wallet,
        );
      case 'etisalat_cash':
        return (
          label: 'اتصالات كاش',
          color: Colors.green,
          icon: Icons.account_balance_wallet,
        );
      case 'we_pay':
        return (
          label: 'WE Pay',
          color: Colors.purple,
          icon: Icons.account_balance_wallet,
        );
      default:
        return (
          label: provider,
          color: Colors.blueGrey,
          icon: Icons.account_balance_wallet,
        );
    }
  }

  Future<void> _submit(WalletLine line) async {
    if (!_formKey.currentState!.validate()) return;

    final providerFee = _providerFee;
    final totalWalletDeduction = _amount + providerFee;
    final shopCommission =
        double.tryParse(_shopCommissionCtrl.text.trim()) ?? 0.0;

    if (_txType == 'deposit' && totalWalletDeduction > line.currentBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'رصيد المحفظة غير كافٍ! المطلوب: ${totalWalletDeduction.toStringAsFixed(2)} ج.م',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final rawNote = _noteCtrl.text.trim();
    String? finalNote;
    if (_txType == 'deposit' && providerFee > 0) {
      final feeTag = 'رسوم الشركة: ${providerFee.toStringAsFixed(2)} ج.م';
      finalNote = rawNote.isEmpty ? feeTag : '$rawNote | $feeTag';
    } else {
      finalNote = rawNote.isEmpty ? null : rawNote;
    }

    setState(() => _saving = true);
    try {
      final repo = ref.read(walletRepositoryProvider);
      final res = await repo.recordTransaction(
        lineId: line.id,
        txType: _txType,
        amount: _amount,
        shopCommission: shopCommission,
        providerFee: _txType == 'deposit' ? providerFee : 0.0,
        note: finalNote,
      );

      ref.invalidate(walletLinesProvider);

      if (!mounted) return;
      final newBal = (res['new_balance'] as num?)?.toDouble() ?? 0.0;
      final deductedFee =
          (res['provider_fee'] as num?)?.toDouble() ?? providerFee;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _txType == 'deposit'
                ? 'تم الإيداع ✅ | عمولة الشركة: ${deductedFee.toStringAsFixed(2)} | الرصيد الجديد: ${newBal.toStringAsFixed(2)}'
                : 'تم السحب ✅ | الرصيد الجديد: ${newBal.toStringAsFixed(2)}',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final linesAsync = ref.watch(walletLinesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تسجيل عملية سحب / إيداع'),
      ),
      body: linesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ في تحميل الخطوط: $e')),
        data: (lines) {
          if (lines.isEmpty) {
            return const Center(child: Text('لا توجد خطوط مضافة بعد'));
          }

          final selectedLine = _findLine(lines)!;
          final style = _providerStyle(selectedLine.providerName);
          final providerFee = _providerFee;
          final totalDeduction = _amount + providerFee;
          final shopCommission =
              double.tryParse(_shopCommissionCtrl.text.trim()) ?? 0.0;
          final displayRate = selectedLine.commissionRate > 0
              ? selectedLine.commissionRate
              : 1.0;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'deposit',
                      label: Text('إيداع (تحويل للعميل)'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                    ButtonSegment(
                      value: 'withdraw',
                      label: Text('سحب (من العميل)'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                  ],
                  selected: {_txType},
                  onSelectionChanged: (val) {
                    setState(() {
                      _txType = val.first;
                      _providerFeeEditedManually = false;
                      _commissionEditedManually = false;
                      _onAmountChanged();
                    });
                  },
                ),
                const SizedBox(height: 16),

                // اختيار الخط مربوط بالـ id الثابت مع key يمنع التلخبط
                DropdownButtonFormField<String>(
                  key: ValueKey(selectedLine.id),
                  initialValue: selectedLine.id,
                  decoration: const InputDecoration(
                    labelText: 'اختر خط المحفظة',
                    border: OutlineInputBorder(),
                  ),
                  items: lines.map((l) {
                    final s = _providerStyle(l.providerName);
                    return DropdownMenuItem(
                      value: l.id,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: s.color,
                            child: Icon(s.icon, size: 12, color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${s.label} - ${l.displayName ?? l.phoneNumber}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedLineId = val;
                        _providerFeeEditedManually = false;
                        _commissionEditedManually = false;
                        _onAmountChanged();
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: style.color.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${style.label} (${selectedLine.phoneNumber})',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: style.color,
                            ),
                          ),
                          Text(
                            'الرصيد: ${selectedLine.currentBalance.toStringAsFixed(2)} ج.م',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'المتبقي يومياً: ${selectedLine.dailyLimitRemaining.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'المتبقي شهرياً: ${selectedLine.monthlyLimitRemaining.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'المبلغ (ج.م)',
                    prefixIcon: Icon(Icons.payments_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final num = double.tryParse(v?.trim() ?? '');
                    if (num == null || num <= 0) {
                      return 'أدخل مبلغ صحيح أكبر من 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                if (_txType == 'deposit') ...[
                  TextFormField(
                    controller: _providerFeeCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {
                      _providerFeeEditedManually = true;
                    }),
                    decoration: InputDecoration(
                      labelText:
                          'رسوم الشركة (يدوي / تلقائي ${selectedLine.providerFeePercent}% + ${selectedLine.providerFeeFixed})',
                      prefixIcon: const Icon(Icons.account_balance_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final num = double.tryParse(v?.trim() ?? '0');
                      if (num == null || num < 0) {
                        return 'أدخل رقم صحيح 0 أو أكبر';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                ],

                TextFormField(
                  controller: _shopCommissionCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => _commissionEditedManually = true,
                  decoration: InputDecoration(
                    labelText: 'عمولتك (ربح المحل) - تلقائي $displayRate%',
                    prefixIcon: const Icon(Icons.trending_up),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة / رقم العميل (اختياري)',
                    prefixIcon: Icon(Icons.note_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                Card(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('مبلغ العملية:'),
                            Text('${_amount.toStringAsFixed(2)} ج.م'),
                          ],
                        ),
                        if (_txType == 'deposit') ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'عمولة الشركة (المخصومة):',
                                style: TextStyle(color: style.color),
                              ),
                              Text(
                                '${providerFee.toStringAsFixed(2)} ج.م',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: style.color,
                                ),
                              ),
                            ],
                          ),
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'المخصوم فعلياً من المحفظة:',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${totalDeduction.toStringAsFixed(2)} ج.م',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('ربح المحل (عمولتك):'),
                            Text(
                              '${shopCommission.toStringAsFixed(2)} ج.م',
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: _saving ? null : () => _submit(selectedLine),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(_saving
                      ? 'جاري التنفيذ...'
                      : (_txType == 'deposit'
                          ? 'تأكيد الإيداع'
                          : 'تأكيد السحب')),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
