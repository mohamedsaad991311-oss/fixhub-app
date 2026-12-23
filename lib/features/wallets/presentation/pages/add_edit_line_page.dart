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

  late final TextEditingController _phoneCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _commissionCtrl;
  late final TextEditingController _providerFeePercentCtrl;
  late final TextEditingController _providerFeeFixedCtrl;
  late final TextEditingController _dailyMaxCtrl;
  late final TextEditingController _dailyRemainingCtrl;
  late final TextEditingController _monthlyMaxCtrl;
  late final TextEditingController _monthlyRemainingCtrl;
  late final TextEditingController _initialBalanceCtrl;

  String _provider = 'vodafone_cash';
  bool _saving = false;

  bool get _isEditing => widget.line != null;
  bool get _isLocked => widget.line?.initialSetupDone ?? false;

  static const _providers = [
    (
      id: 'vodafone_cash',
      label: 'فودافون كاش',
      defaultFee: 0.5,
      color: Colors.red
    ),
    (
      id: 'orange_cash',
      label: 'أورانج كاش',
      defaultFee: 0.5,
      color: Colors.deepOrange
    ),
    (
      id: 'etisalat_cash',
      label: 'اتصالات كاش',
      defaultFee: 0.5,
      color: Colors.green
    ),
    (id: 'we_pay', label: 'WE Pay', defaultFee: 0.5, color: Colors.purple),
    (
      id: 'instapay',
      label: 'إنستاباي (InstaPay)',
      defaultFee: 0.0,
      color: Colors.indigo
    ),
  ];

  @override
  void initState() {
    super.initState();
    final l = widget.line;
    _provider = l?.providerName ?? 'vodafone_cash';
    _phoneCtrl = TextEditingController(text: l?.phoneNumber ?? '');
    _nameCtrl = TextEditingController(text: l?.displayName ?? '');
    _commissionCtrl =
        TextEditingController(text: (l?.commissionRate ?? 1.0).toString());
    _providerFeePercentCtrl =
        TextEditingController(text: (l?.providerFeePercent ?? 0.5).toString());
    _providerFeeFixedCtrl =
        TextEditingController(text: (l?.providerFeeFixed ?? 0).toString());
    _dailyMaxCtrl = TextEditingController(
        text: (l?.dailyLimitMax ?? 60000).toStringAsFixed(0));
    _dailyRemainingCtrl = TextEditingController(
      text: (l?.dailyLimitRemaining ?? 60000).toStringAsFixed(0),
    );
    _monthlyMaxCtrl = TextEditingController(
      text: (l?.monthlyLimitMax ?? 200000).toStringAsFixed(0),
    );
    _monthlyRemainingCtrl = TextEditingController(
      text: (l?.monthlyLimitRemaining ?? 200000).toStringAsFixed(0),
    );
    _initialBalanceCtrl = TextEditingController(
      text: (l?.currentBalance ?? 0).toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _commissionCtrl.dispose();
    _providerFeePercentCtrl.dispose();
    _providerFeeFixedCtrl.dispose();
    _dailyMaxCtrl.dispose();
    _dailyRemainingCtrl.dispose();
    _monthlyMaxCtrl.dispose();
    _monthlyRemainingCtrl.dispose();
    _initialBalanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final repo = ref.read(walletRepositoryProvider);
      final commissionRate = double.tryParse(_commissionCtrl.text.trim()) ?? 0;
      final providerFeePercent =
          double.tryParse(_providerFeePercentCtrl.text.trim()) ?? 0;
      final providerFeeFixed =
          double.tryParse(_providerFeeFixedCtrl.text.trim()) ?? 0;
      final dailyMax = double.tryParse(_dailyMaxCtrl.text.trim()) ?? 60000;
      final monthlyMax = double.tryParse(_monthlyMaxCtrl.text.trim()) ?? 200000;

      if (_isEditing) {
        await repo.updateLineSettings(
          lineId: widget.line!.id,
          displayName:
              _nameCtrl.text.trim().isEmpty ? null : _nameCtrl.text.trim(),
          commissionRate: commissionRate,
          providerFeePercent: providerFeePercent,
          providerFeeFixed: providerFeeFixed,
          dailyLimitMax: dailyMax,
          monthlyLimitMax: monthlyMax,
        );
      } else {
        final initialBalance =
            double.tryParse(_initialBalanceCtrl.text.trim()) ?? 0;
        final initialDailyRemaining =
            double.tryParse(_dailyRemainingCtrl.text.trim()) ?? dailyMax;
        final initialMonthlyRemaining =
            double.tryParse(_monthlyRemainingCtrl.text.trim()) ?? monthlyMax;

        await repo.addLine(
          phoneNumber: _phoneCtrl.text.trim(),
          providerName: _provider,
          displayName:
              _nameCtrl.text.trim().isEmpty ? null : _nameCtrl.text.trim(),
          commissionRate: commissionRate,
          providerFeePercent: providerFeePercent,
          providerFeeFixed: providerFeeFixed,
          initialBalance: initialBalance,
          dailyLimitMax: dailyMax,
          initialDailyRemaining: initialDailyRemaining,
          monthlyLimitMax: monthlyMax,
          initialMonthlyRemaining: initialMonthlyRemaining,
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'إعدادات الخط' : 'إضافة خط محفظة جديد'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_isLocked)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade700),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lock, color: Colors.amber),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الرصيد الحالي والمتبقي من الليمت مقفولان بعد أول تسجيل؛ التعديل يتم فقط عبر عمليات السحب والإيداع.',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),

            // اختيار الشركة
            const Text('شركة المحفظة',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _providers.map((p) {
                final selected = _provider == p.id;
                return ChoiceChip(
                  avatar: CircleAvatar(
                    backgroundColor: p.color,
                    radius: 8,
                  ),
                  label: Text(p.label),
                  selected: selected,
                  onSelected: _isEditing
                      ? null
                      : (_) {
                          setState(() {
                            _provider = p.id;
                            _providerFeePercentCtrl.text =
                                p.defaultFee.toString();
                          });
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _phoneCtrl,
              enabled: !_isEditing,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'رقم الخط',
                prefixIcon: Icon(Icons.phone_android),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().length < 10)
                  ? 'أدخل رقم خط صحيح'
                  : null,
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم تعريفي للخط (اختياري)',
                prefixIcon: Icon(Icons.label_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // قسم العمولات
            Text('العمولات', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            TextFormField(
              controller: _commissionCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'عمولتك (ربح المحل %)',
                prefixIcon: Icon(Icons.trending_up),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _providerFeePercentCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'عمولة الشركة في الإيداع (%)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _providerFeeFixedCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'رسم ثابت (ج.م)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // قسم الرصيد الافتتاحي (مقفول بعد أول حفظ)
            Text('الرصيد الحالي للمحفظة', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            TextFormField(
              controller: _initialBalanceCtrl,
              enabled: !_isLocked,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _isLocked
                    ? 'الرصيد الحالي (مقفول)'
                    : 'الرصيد الافتتاحي (أول مرة فقط)',
                prefixIcon:
                    Icon(_isLocked ? Icons.lock : Icons.account_balance_wallet),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // قسم الليمت اليومي والشهري
            Text('الليمت اليومي والشهري', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _dailyMaxCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'الحد اليومي الكلي',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _dailyRemainingCtrl,
                    enabled: !_isLocked,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _isLocked
                          ? 'المتبقي اليومي (مقفول)'
                          : 'المتبقي اليومي الحالي',
                      suffixIcon:
                          _isLocked ? const Icon(Icons.lock, size: 18) : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _monthlyMaxCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'الحد الشهري الكلي',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _monthlyRemainingCtrl,
                    enabled: !_isLocked,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _isLocked
                          ? 'المتبقي الشهري (مقفول)'
                          : 'المتبقي الشهري الحالي',
                      suffixIcon:
                          _isLocked ? const Icon(Icons.lock, size: 18) : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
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
              label: Text(_saving
                  ? 'جاري الحفظ...'
                  : (_isEditing
                      ? 'حفظ التعديلات'
                      : 'حفظ وقفل الرصيد الافتتاحي')),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
