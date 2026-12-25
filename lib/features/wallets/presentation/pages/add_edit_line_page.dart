import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/wallet_line.dart';
import '../providers/wallet_provider.dart';

class AddEditLinePage extends ConsumerStatefulWidget {
  final WalletLine? line;

  const AddEditLinePage({super.key, this.line});

  @override
  ConsumerState<AddEditLinePage> createState() => _AddEditLinePageState();
}

class _AddEditLinePageState extends ConsumerState<AddEditLinePage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _initialBalanceCtrl;

  bool _saving = false;

  bool get _isEditing => widget.line != null;
  bool get _isLocked => widget.line?.initialSetupDone ?? false;

  @override
  void initState() {
    super.initState();
    final l = widget.line;
    _nameCtrl = TextEditingController(
      text: (l?.displayName != null && l!.displayName!.isNotEmpty)
          ? l.displayName!
          : (l?.providerName ?? ''),
    );
    _initialBalanceCtrl = TextEditingController(
      text: (l?.currentBalance ?? 0).toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _initialBalanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final repo = ref.read(walletRepositoryProvider);
      final machineName = _nameCtrl.text.trim();
      final initialBalance =
          double.tryParse(_initialBalanceCtrl.text.trim()) ?? 0;

      if (_isEditing) {
        await repo.updateLineSettings(
          lineId: widget.line!.id,
          displayName: machineName,
          commissionRate: widget.line!.commissionRate,
          providerFeePercent: widget.line!.providerFeePercent,
          providerFeeFixed: widget.line!.providerFeeFixed,
          dailyLimitMax: widget.line!.dailyLimitMax,
          monthlyLimitMax: widget.line!.monthlyLimitMax,
        );
      } else {
        // نولّد رقم مرجعي داخلي فريد للماكينة لتوافق قاعدة البيانات
        final autoPhone =
            'M-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';

        await repo.addLine(
          phoneNumber: autoPhone,
          providerName: 'vodafone_cash',
          displayName: machineName,
          commissionRate: 0,
          providerFeePercent: 0,
          providerFeeFixed: 0,
          initialBalance: initialBalance,
          dailyLimitMax: 0,
          initialDailyRemaining: 0,
          monthlyLimitMax: 0,
          initialMonthlyRemaining: 0,
        );
      }

      ref.invalidate(walletLinesProvider);
      if (!mounted) return;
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'تعديل المكنة' : 'إضافة مكنة جديدة'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم المكنة',
                  hintText: 'مثال: فوري 1، أمان، مصاري...',
                  prefixIcon: Icon(Icons.point_of_sale_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'اكتب اسم المكنة' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _initialBalanceCtrl,
                enabled: !_isLocked,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: _isLocked
                      ? 'الرصيد الحالي (مقفول - يُعدّل عبر الشحن)'
                      : 'الرصيد الافتتاحي (ج.م)',
                  prefixIcon: Icon(
                    _isLocked ? Icons.lock : Icons.account_balance_wallet,
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _saving
                      ? 'جاري الحفظ...'
                      : (_isEditing ? 'حفظ التعديلات' : 'إضافة المكنة'),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
