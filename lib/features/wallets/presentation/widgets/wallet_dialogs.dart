import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../providers/wallets_provider.dart';

Map<String, dynamic> _providerDefaults(String provider) {
  switch (provider) {
    case 'vodafone_cash':
      return {
        'label': 'فودافون كاش',
        'color': '#D32F2F',
        'shopPct': '1.0',
        'minComm': '5',
        'companyPct': '0.5',
      };
    case 'orange_cash':
      return {
        'label': 'أورنج كاش',
        'color': '#F57C00',
        'shopPct': '1.0',
        'minComm': '5',
        'companyPct': '0.5',
      };
    case 'etisalat_cash':
      return {
        'label': 'اتصالات كاش',
        'color': '#388E3C',
        'shopPct': '1.0',
        'minComm': '5',
        'companyPct': '0.5',
      };
    case 'we_pay':
      return {
        'label': 'وي باي',
        'color': '#7B1FA2',
        'shopPct': '1.0',
        'minComm': '5',
        'companyPct': '0.5',
      };
    case 'instapay':
      return {
        'label': 'إنستا باي',
        'color': '#1976D2',
        'shopPct': '0.5',
        'minComm': '5',
        'companyPct': '0.0',
      };
    default:
      return {
        'label': provider,
        'color': '#455A64',
        'shopPct': '1.0',
        'minComm': '5',
        'companyPct': '0.5',
      };
  }
}

void showAddWalletDialog(BuildContext ctx, WidgetRef ref) {
  final name = TextEditingController();
  final num = TextEditingController();
  final owner = TextEditingController();
  final bal = TextEditingController(text: '0');
  final commPct = TextEditingController(text: '1.0');
  final minComm = TextEditingController(text: '5');
  String prov = 'vodafone_cash';
  bool saving = false;

  showDialog(
    context: ctx,
    builder: (d) => StatefulBuilder(
      builder: (d, setS) => AlertDialog(
        title: const Text('إضافة خط / حساب جديد'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: prov,
                decoration: const InputDecoration(labelText: 'الشركة'),
                items: const [
                  DropdownMenuItem(
                      value: 'vodafone_cash', child: Text('فودافون كاش')),
                  DropdownMenuItem(
                      value: 'orange_cash', child: Text('أورنج كاش')),
                  DropdownMenuItem(
                      value: 'etisalat_cash', child: Text('اتصالات كاش')),
                  DropdownMenuItem(value: 'we_pay', child: Text('وي باي')),
                  DropdownMenuItem(value: 'instapay', child: Text('إنستا باي')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  final defs = _providerDefaults(v);
                  setS(() {
                    prov = v;
                    commPct.text = defs['shopPct'] as String;
                    minComm.text = defs['minComm'] as String;
                  });
                },
              ),
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'اسم الخط'),
              ),
              TextField(
                controller: num,
                decoration: const InputDecoration(labelText: 'رقم الخط / IPA'),
              ),
              TextField(
                controller: owner,
                decoration: const InputDecoration(labelText: 'اسم صاحب الخط'),
              ),
              TextField(
                controller: bal,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'الرصيد الافتتاحي'),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: commPct,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'عمولة المحل %',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: minComm,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'الحد الأدنى (ج.م)',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(d),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    setS(() => saving = true);
                    final defs = _providerDefaults(prov);
                    try {
                      await ref.read(walletServiceProvider).createAccount(
                            name: name.text.trim().isEmpty
                                ? (defs['label'] as String)
                                : name.text.trim(),
                            provider: prov,
                            accountNumber: num.text.trim(),
                            ownerName: owner.text.trim(),
                            initialBalance: double.tryParse(bal.text) ?? 0,
                            defaultCommissionPct:
                                double.tryParse(commPct.text) ?? 1.0,
                            minCommission: double.tryParse(minComm.text) ?? 5.0,
                            colorHex: defs['color'] as String,
                          );
                      if (d.mounted) Navigator.pop(d);
                      await ref.read(walletsProvider.notifier).load();
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('تم حفظ الخط بنجاح ✅'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      setS(() => saving = false);
                      if (d.mounted) {
                        ScaffoldMessenger.of(d).showSnackBar(
                          SnackBar(
                            content: Text('فشل حفظ الخط: $e'),
                            backgroundColor: Colors.red,
                            duration: const Duration(seconds: 8),
                          ),
                        );
                      }
                    }
                  },
            child: saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('حفظ'),
          ),
        ],
      ),
    ),
  );
}

void showWalletTxSheet(
    BuildContext ctx, WidgetRef ref, WalletAccount a, WalletAccount? cash) {
  String type = 'transfer_out';
  String payer = 'customer';
  String fundingSource = 'drawer'; // 'drawer' أو 'vodafone_cash'
  String? selectedVfId;
  bool saving = false;

  final walletsState = ref.read(walletsProvider);
  final List<WalletAccount> vfAccounts = walletsState.accounts
      .where((w) => w.provider == 'vodafone_cash' && w.id != a.id)
      .toList();
  if (vfAccounts.isNotEmpty) {
    selectedVfId = vfAccounts.first.id;
  }

  final defs = _providerDefaults(a.provider);
  final amt = TextEditingController();
  final shopPct =
      TextEditingController(text: a.defaultCommissionPct.toString());
  final comm = TextEditingController(text: '0');
  final companyPct = TextEditingController(text: defs['companyPct'] as String);
  final pFee = TextEditingController(text: '0');
  final phone = TextEditingController();
  final refNo = TextEditingController();

  void recalcFees() {
    final x = double.tryParse(amt.text) ?? 0;
    final sPct = double.tryParse(shopPct.text) ?? 0;
    final cPct = double.tryParse(companyPct.text) ?? 0;

    if (x <= 0) {
      comm.text = '0';
      pFee.text = '0';
      return;
    }

    // عمولة المحل (في السحب والإيداع - تدخل الدرج)
    final calcShop = x * sPct / 100;
    comm.text = (calcShop < a.minCommission ? a.minCommission : calcShop)
        .toStringAsFixed(0);

    // عمولة الشركة (في الإيداع/التحويل الصادر فقط - تتخصم من المحفظة)
    if (type == 'transfer_out') {
      final calcCompany = x * cPct / 100;
      pFee.text = calcCompany.toStringAsFixed(2);
    } else {
      pFee.text = '0';
    }
  }

  showModalBottomSheet(
    context: ctx,
    isScrollControlled: true,
    builder: (s) => StatefulBuilder(
      builder: (s, setS) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.of(s).viewInsets.bottom + 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'عملية على ${a.name}',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: 'transfer_out', label: Text('إيداع / تحويل صادر')),
                  ButtonSegment(value: 'cash_in', label: Text('سحب عميل')),
                  ButtonSegment(value: 'topup', label: Text('تغذية خط')),
                ],
                selected: {type},
                onSelectionChanged: (v) {
                  setS(() {
                    type = v.first;
                    recalcFees();
                  });
                },
              ),
              const SizedBox(height: 10),
              if (type == 'topup') ...[
                const Text(
                  'مصدر سداد المندوب:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'drawer',
                      label: Text('كاش من الدرج'),
                      icon: Icon(Icons.point_of_sale, size: 16),
                    ),
                    ButtonSegment(
                      value: 'vodafone_cash',
                      label: Text('فودافون كاش'),
                      icon: Icon(Icons.phone_android, size: 16),
                    ),
                  ],
                  selected: {fundingSource},
                  onSelectionChanged: (v) =>
                      setS(() => fundingSource = v.first),
                ),
                if (fundingSource == 'vodafone_cash') ...[
                  const SizedBox(height: 8),
                  if (vfAccounts.isEmpty)
                    const Text(
                      'لا يوجد خط فودافون كاش مسجل للخصم منه',
                      style: TextStyle(color: Colors.red, fontSize: 12),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: selectedVfId,
                      decoration: const InputDecoration(
                        labelText: 'اختر خط فودافون كاش للدفع منه',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: vfAccounts
                          .map((vf) => DropdownMenuItem(
                                value: vf.id,
                                child: Text(
                                    '${vf.name} (${vf.currentBalance.toStringAsFixed(0)} ج.م)'),
                              ))
                          .toList(),
                      onChanged: (v) => setS(() => selectedVfId = v),
                    ),
                ],
                const SizedBox(height: 8),
              ],
              TextField(
                controller: amt,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'المبلغ'),
                onChanged: (_) => setS(recalcFees),
              ),
              const SizedBox(height: 8),
              if (type != 'topup') ...[
                // عمولة المحل (نسبة + مبلغ يدوي)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: shopPct,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'نسبة المحل %'),
                        onChanged: (_) => setS(recalcFees),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: comm,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'عمولة المحل (للدرج)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              if (type == 'transfer_out') ...[
                // عمولة الشركة (نسبة + مبلغ يدوي - تتخصم من المحفظة)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: companyPct,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'نسبة الشركة %'),
                        onChanged: (_) => setS(recalcFees),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: pFee,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'عمولة الشركة (من المحفظة)'),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  title: const Text('العمولة على العميل'),
                  value: payer == 'customer',
                  onChanged: (v) => setS(() => payer = v ? 'customer' : 'shop'),
                ),
              ],
              TextField(
                controller: phone,
                decoration:
                    const InputDecoration(labelText: 'رقم العميل / المندوب'),
              ),
              TextField(
                controller: refNo,
                decoration:
                    const InputDecoration(labelText: 'رقم العملية المرجعي'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final v = double.tryParse(amt.text) ?? 0;
                        if (v <= 0) return;

                        final sourceId = (type == 'topup' &&
                                fundingSource == 'vodafone_cash')
                            ? selectedVfId
                            : cash?.id;

                        if (type == 'topup' &&
                            fundingSource == 'vodafone_cash' &&
                            sourceId == null) {
                          ScaffoldMessenger.of(s).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'يرجى إضافة أو اختيار خط فودافون كاش أولاً'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        setS(() => saving = true);
                        try {
                          await ref
                              .read(walletServiceProvider)
                              .recordTransaction(
                                accountId: a.id,
                                cashAccountId: sourceId,
                                txType: type,
                                amount: v,
                                providerFee: type == 'transfer_out'
                                    ? (double.tryParse(pFee.text) ?? 0)
                                    : 0,
                                shopCommission: type == 'topup'
                                    ? 0
                                    : (double.tryParse(comm.text) ?? 0),
                                feePayer: payer,
                                clientPhone: phone.text.trim(),
                                referenceNo: refNo.text.trim(),
                              );
                          if (s.mounted) Navigator.pop(s);
                          await ref.read(walletsProvider.notifier).load();
                        } catch (e) {
                          setS(() => saving = false);
                          if (s.mounted) {
                            ScaffoldMessenger.of(s).showSnackBar(
                              SnackBar(
                                content: Text('فشل تنفيذ العملية: $e'),
                                backgroundColor: Colors.red,
                                duration: const Duration(seconds: 8),
                              ),
                            );
                          }
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('تنفيذ العملية'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void showReconcileDialog(BuildContext ctx, WidgetRef ref, WalletAccount a) {
  final actual =
      TextEditingController(text: a.currentBalance.toStringAsFixed(0));
  final notes = TextEditingController();
  showDialog(
    context: ctx,
    builder: (d) => AlertDialog(
      title: Text('تسوية رصيد ${a.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('رصيد النظام: ${a.currentBalance.toStringAsFixed(0)} ج.م'),
          TextField(
            controller: actual,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'الرصيد الفعلي'),
          ),
          TextField(
            controller: notes,
            decoration: const InputDecoration(labelText: 'ملاحظة'),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () async {
            await ref.read(walletServiceProvider).reconcileAccount(
                  accountId: a.id,
                  systemBalance: a.currentBalance,
                  actualBalance:
                      double.tryParse(actual.text) ?? a.currentBalance,
                  notes: notes.text.trim(),
                );
            if (d.mounted) Navigator.pop(d);
            ref.read(walletsProvider.notifier).load();
          },
          child: const Text('اعتماد'),
        ),
      ],
    ),
  );
}

void showEditWalletDialog(BuildContext ctx, WidgetRef ref, WalletAccount a) {
  final name = TextEditingController(text: a.name);
  final num = TextEditingController(text: a.accountNumber ?? '');
  final owner = TextEditingController(text: a.ownerName ?? '');
  showDialog(
    context: ctx,
    builder: (d) => AlertDialog(
      title: const Text('تعديل / حذف المحفظة أو المكنة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
              controller: name,
              decoration:
                  const InputDecoration(labelText: 'اسم المحفظة / الخط')),
          TextField(
              controller: num,
              decoration: const InputDecoration(labelText: 'رقم الخط / IPA')),
          TextField(
              controller: owner,
              decoration: const InputDecoration(labelText: 'اسم صاحب الخط')),
        ],
      ),
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: const Text('حذف'),
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: d,
              builder: (c) => AlertDialog(
                title: const Text('تأكيد الحذف'),
                content: Text('هل أنت متأكد من حذف "${a.name}" نهائياً؟'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('إلغاء')),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('حذف نهائياً'),
                  ),
                ],
              ),
            );
            if (confirm == true) {
              await ref.read(walletServiceProvider).deleteAccount(a.id);
              if (d.mounted) Navigator.pop(d);
              ref.read(walletsProvider.notifier).load();
            }
          },
        ),
        TextButton(
            onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () async {
            await ref.read(walletServiceProvider).updateAccount(
                  id: a.id,
                  name: name.text.trim().isEmpty ? a.name : name.text.trim(),
                  accountNumber: num.text.trim(),
                  ownerName: owner.text.trim(),
                );
            if (d.mounted) Navigator.pop(d);
            ref.read(walletsProvider.notifier).load();
          },
          child: const Text('حفظ التعديل'),
        ),
      ],
    ),
  );
}
