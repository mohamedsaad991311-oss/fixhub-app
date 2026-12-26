import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../providers/wallets_provider.dart';

void showAddWalletDialog(BuildContext ctx, WidgetRef ref) {
  final name = TextEditingController();
  final num = TextEditingController();
  final owner = TextEditingController();
  final bal = TextEditingController(text: '0');
  String prov = 'vodafone_cash';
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
                onChanged: (v) => setS(() => prov = v ?? prov),
              ),
              TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'اسم الخط')),
              TextField(
                  controller: num,
                  decoration:
                      const InputDecoration(labelText: 'رقم الخط / IPA')),
              TextField(
                  controller: owner,
                  decoration:
                      const InputDecoration(labelText: 'اسم صاحب الخط')),
              TextField(
                  controller: bal,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'الرصيد الافتتاحي')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () async {
              try {
                await ref.read(walletServiceProvider).createAccount(
                      name: name.text.trim().isEmpty ? prov : name.text.trim(),
                      provider: prov,
                      accountNumber: num.text.trim(),
                      ownerName: owner.text.trim(),
                      initialBalance: double.tryParse(bal.text) ?? 0,
                    );
                if (d.mounted) Navigator.pop(d);
                await ref.read(walletsProvider.notifier).load();
              } catch (e) {
                if (d.mounted) {
                  debugPrint('CREATE_WALLET_ERR: $e'); if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('فشل حفظ الخط: ' + e.toString()), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('حفظ'),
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

  final walletsState = ref.read(walletsProvider);
  final List<WalletAccount> vfAccounts = walletsState.accounts
      .where((w) => w.provider == 'vodafone_cash' && w.id != a.id)
      .toList();
  if (vfAccounts.isNotEmpty) {
    selectedVfId = vfAccounts.first.id;
  }

  final amt = TextEditingController();
  final comm = TextEditingController(text: '10');
  final pFee = TextEditingController(text: '1');
  final phone = TextEditingController();
  final refNo = TextEditingController();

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
                      value: 'transfer_out', label: Text('تحويل صادر')),
                  ButtonSegment(value: 'cash_in', label: Text('سحب عميل')),
                  ButtonSegment(value: 'topup', label: Text('تغذية خط')),
                ],
                selected: {type},
                onSelectionChanged: (v) => setS(() => type = v.first),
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
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'المبلغ'),
                onChanged: (v) {
                  final x = double.tryParse(v) ?? 0;
                  final c = x * a.defaultCommissionPct / 100;
                  comm.text =
                      (c < a.minCommission && x > 0 ? a.minCommission : c)
                          .toStringAsFixed(0);
                },
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: comm,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'عمولة المحل'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: pFee,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'رسوم الشبكة'),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                title: const Text('العمولة على العميل'),
                value: payer == 'customer',
                onChanged: (v) => setS(() => payer = v ? 'customer' : 'shop'),
              ),
              TextField(
                  controller: phone,
                  decoration:
                      const InputDecoration(labelText: 'رقم العميل / المندوب')),
              TextField(
                  controller: refNo,
                  decoration:
                      const InputDecoration(labelText: 'رقم العملية المرجعي')),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  final v = double.tryParse(amt.text) ?? 0;
                  if (v <= 0) return;

                  final sourceId =
                      (type == 'topup' && fundingSource == 'vodafone_cash')
                          ? selectedVfId
                          : cash?.id;

                  if (type == 'topup' &&
                      fundingSource == 'vodafone_cash' &&
                      sourceId == null) {
                    ScaffoldMessenger.of(s).showSnackBar(
                      const SnackBar(
                        content:
                            Text('يرجى إضافة أو اختيار خط فودافون كاش أولاً'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  await ref.read(walletServiceProvider).recordTransaction(
                        accountId: a.id,
                        cashAccountId: sourceId,
                        txType: type,
                        amount: v,
                        providerFee: double.tryParse(pFee.text) ?? 0,
                        shopCommission: double.tryParse(comm.text) ?? 0,
                        feePayer: payer,
                        clientPhone: phone.text.trim(),
                        referenceNo: refNo.text.trim(),
                      );
                  if (s.mounted) Navigator.pop(s);
                  ref.read(walletsProvider.notifier).load();
                },
                child: const Text('تنفيذ العملية'),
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
