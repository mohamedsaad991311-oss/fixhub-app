import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../providers/wallets_provider.dart';
void showAddWalletDialog(BuildContext ctx, WidgetRef ref) {
  final name = TextEditingController(); final num = TextEditingController(); final owner = TextEditingController(); final bal = TextEditingController(text: '0');
  String prov = 'vodafone_cash';
  showDialog(context: ctx, builder: (d) => StatefulBuilder(builder: (d, setS) => AlertDialog(
    title: const Text('إضافة خط / حساب جديد'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(initialValue: prov, items: const [DropdownMenuItem(value: 'vodafone_cash', child: Text('فودافون كاش')), DropdownMenuItem(value: 'orange_cash', child: Text('أورنج كاش')), DropdownMenuItem(value: 'etisalat_cash', child: Text('اتصالات كاش')), DropdownMenuItem(value: 'we_pay', child: Text('وي باي')), DropdownMenuItem(value: 'instapay', child: Text('إنستا باي'))], onChanged: (v) => setS(() => prov = v ?? prov)),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الخط')),
      TextField(controller: num, decoration: const InputDecoration(labelText: 'رقم الخط / IPA')),
      TextField(controller: owner, decoration: const InputDecoration(labelText: 'اسم صاحب الخط')),
      TextField(controller: bal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد الافتتاحي')),
    ])),
    actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')), FilledButton(onPressed: () async { await ref.read(walletServiceProvider).createAccount(name: name.text.trim().isEmpty ? prov : name.text.trim(), provider: prov, accountNumber: num.text.trim(), ownerName: owner.text.trim(), initialBalance: double.tryParse(bal.text) ?? 0); if (d.mounted) Navigator.pop(d); ref.read(walletsProvider.notifier).load(); }, child: const Text('حفظ'))],
  )));
}
void showWalletTxSheet(BuildContext ctx, WidgetRef ref, WalletAccount a, WalletAccount? cash) {
  String type = 'transfer_out'; String payer = 'customer';
  final amt = TextEditingController(); final comm = TextEditingController(text: '10'); final pFee = TextEditingController(text: '1'); final phone = TextEditingController(); final refNo = TextEditingController();
  showModalBottomSheet(context: ctx, isScrollControlled: true, builder: (s) => StatefulBuilder(builder: (s, setS) => Padding(
    padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(s).viewInsets.bottom + 16),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('عملية على ${a.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      SegmentedButton<String>(segments: const [ButtonSegment(value: 'transfer_out', label: Text('تحويل صادر')), ButtonSegment(value: 'cash_in', label: Text('سحب عميل')), ButtonSegment(value: 'topup', label: Text('تغذية خط'))], selected: {type}, onSelectionChanged: (v) => setS(() => type = v.first)),
      TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ'), onChanged: (v) { final x = double.tryParse(v) ?? 0; final c = x * a.defaultCommissionPct / 100; comm.text = (c < a.minCommission && x > 0 ? a.minCommission : c).toStringAsFixed(0); }),
      Row(children: [Expanded(child: TextField(controller: comm, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عمولة المحل'))), const SizedBox(width: 8), Expanded(child: TextField(controller: pFee, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'رسوم الشبكة')))]),
      SwitchListTile(title: const Text('العمولة على العميل'), value: payer == 'customer', onChanged: (v) => setS(() => payer = v ? 'customer' : 'shop')),
      TextField(controller: phone, decoration: const InputDecoration(labelText: 'رقم العميل')),
      TextField(controller: refNo, decoration: const InputDecoration(labelText: 'رقم العملية المرجعي')),
      const SizedBox(height: 8),
      FilledButton(onPressed: () async { final v = double.tryParse(amt.text) ?? 0; if (v <= 0) return; await ref.read(walletServiceProvider).recordTransaction(accountId: a.id, cashAccountId: cash?.id, txType: type, amount: v, providerFee: double.tryParse(pFee.text) ?? 0, shopCommission: double.tryParse(comm.text) ?? 0, feePayer: payer, clientPhone: phone.text.trim(), referenceNo: refNo.text.trim()); if (s.mounted) Navigator.pop(s); ref.read(walletsProvider.notifier).load(); }, child: const Text('تنفيذ العملية')),
    ]),
  )));
}
void showReconcileDialog(BuildContext ctx, WidgetRef ref, WalletAccount a) {
  final actual = TextEditingController(text: a.currentBalance.toStringAsFixed(0)); final notes = TextEditingController();
  showDialog(context: ctx, builder: (d) => AlertDialog(
    title: Text('تسوية رصيد ${a.name}'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [Text('رصيد النظام: ${a.currentBalance.toStringAsFixed(0)} ج.م'), TextField(controller: actual, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرصيد الفعلي')), TextField(controller: notes, decoration: const InputDecoration(labelText: 'ملاحظة'))]),
    actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')), FilledButton(onPressed: () async { await ref.read(walletServiceProvider).reconcileAccount(accountId: a.id, systemBalance: a.currentBalance, actualBalance: double.tryParse(actual.text) ?? a.currentBalance, notes: notes.text.trim()); if (d.mounted) Navigator.pop(d); ref.read(walletsProvider.notifier).load(); }, child: const Text('اعتماد'))],
  ));
}

void showEditWalletDialog(BuildContext ctx, WidgetRef ref, WalletAccount a) {
  final name = TextEditingController(text: a.name);
  final num = TextEditingController(text: a.accountNumber ?? '');
  final owner = TextEditingController(text: a.ownerName ?? '');
  showDialog(context: ctx, builder: (d) => AlertDialog(
    title: const Text('تعديل المحفظة'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المحفظة / الخط')),
      TextField(controller: num, decoration: const InputDecoration(labelText: 'رقم الخط / IPA')),
      TextField(controller: owner, decoration: const InputDecoration(labelText: 'اسم صاحب الخط')),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
      FilledButton(onPressed: () async { await ref.read(walletServiceProvider).updateAccount(id: a.id, name: name.text.trim().isEmpty ? a.name : name.text.trim(), accountNumber: num.text.trim(), ownerName: owner.text.trim()); if (d.mounted) Navigator.pop(d); ref.read(walletsProvider.notifier).load(); }, child: const Text('حفظ التعديل')),
    ],
  ));
}
