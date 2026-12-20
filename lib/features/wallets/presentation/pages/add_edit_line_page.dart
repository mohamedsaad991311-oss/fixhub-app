import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/wallet_line.dart';
import '../providers/wallet_provider.dart';

class AddEditLinePage extends ConsumerStatefulWidget {
  final WalletLine? existingLine;

  const AddEditLinePage({super.key, this.existingLine});

  @override
  ConsumerState<AddEditLinePage> createState() => _AddEditLinePageState();
}

class _AddEditLinePageState extends ConsumerState<AddEditLinePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _commissionCtrl;

  String _provider = 'فودافون كاش';
  double _dailyLimit = 60000;
  double _monthlyLimit = 200000;
  bool _saving = false;

  final List<String> _providers = const [
    'فودافون كاش',
    'أورانج كاش',
    'إي آند كاش',
    'وي باي',
    'انستاباي',
  ];

  @override
  void initState() {
    super.initState();
    final line = widget.existingLine;
    _phoneCtrl = TextEditingController(text: line?.phoneNumber ?? '');
    _nameCtrl = TextEditingController(text: line?.displayName ?? '');
    _commissionCtrl = TextEditingController(
      text: (line?.commissionRate ?? 1.0).toString(),
    );
    if (line != null) {
      _provider = line.providerName;
      _dailyLimit = line.dailyLimitMax;
      _monthlyLimit = line.monthlyLimitMax;
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _commissionCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final repo = ref.read(walletRepositoryProvider);
      final commission = double.parse(_commissionCtrl.text.trim());

      if (widget.existingLine == null) {
        await repo.addLine(
          phoneNumber: _phoneCtrl.text.trim(),
          providerName: _provider,
          displayName: _nameCtrl.text.trim().isEmpty
              ? null
              : _nameCtrl.text.trim(),
          commissionRate: commission,
          dailyLimitMax: _dailyLimit,
          monthlyLimitMax: _monthlyLimit,
        );
      } else {
        await repo.updateLineSettings(
          lineId: widget.existingLine!.id,
          displayName: _nameCtrl.text.trim().isEmpty
              ? null
              : _nameCtrl.text.trim(),
          commissionRate: commission,
          dailyLimitMax: _dailyLimit,
          monthlyLimitMax: _monthlyLimit,
        );
      }

      ref.invalidate(walletLinesProvider);
      if (mounted) Navigator.pop(context, true);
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
    final isEdit = widget.existingLine != null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEdit ? 'تعديل إعدادات الخط' : 'إضافة خط محفظة جديد'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _provider,
                    decoration: const InputDecoration(
                      labelText: 'الشركة / المحفظة',
                      border: OutlineInputBorder(),
                    ),
                    items: _providers
                        .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                        .toList(),
                    onChanged: isEdit
                        ? null
                        : (v) => setState(() => _provider = v!),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _phoneCtrl,
                    enabled: !isEdit,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم الخط',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().length < 8)
                        ? 'أدخل رقم خط صحيح'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم تعريفي (اختياري)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _commissionCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'نسبة العمولة الخاصة بهذا الخط (%)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final parsed = double.tryParse(v?.trim() ?? '');
                      if (parsed == null || parsed < 0)
                        return 'أدخل نسبة صحيحة';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'الليمت اليومي',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [10000.0, 60000.0].map((val) {
                      return ChoiceChip(
                        label: Text('${val.toInt()} ج'),
                        selected: _dailyLimit == val,
                        onSelected: (_) => setState(() => _dailyLimit = val),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'الليمت الشهري',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [60000.0, 200000.0].map((val) {
                      return ChoiceChip(
                        label: Text('${val.toInt()} ج'),
                        selected: _monthlyLimit == val,
                        onSelected: (_) => setState(() => _monthlyLimit = val),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(isEdit ? 'حفظ التعديلات' : 'إضافة الخط'),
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
