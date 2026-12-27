import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../providers/wallets_provider.dart';

bool _isAr(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

void showAddWalletDialog(BuildContext ctx, WidgetRef ref) {
  final isAr = _isAr(ctx);
  final name = TextEditingController();
  final num = TextEditingController();
  final owner = TextEditingController();
  final bal = TextEditingController(text: '0');
  String prov = 'vodafone_cash';
  showDialog(
    context: ctx,
    builder: (d) => StatefulBuilder(
      builder: (d, setS) => AlertDialog(
        title: Text(isAr ? 'إضافة خط / حساب جديد' : 'Add Line / Account'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: prov,
                items: [
                  DropdownMenuItem(
                    value: 'vodafone_cash',
                    child: Text(isAr ? 'فودافون كاش' : 'Vodafone Cash'),
                  ),
                  DropdownMenuItem(
                    value: 'orange_cash',
                    child: Text(isAr ? 'أورانج كاش' : 'Orange Cash'),
                  ),
                  DropdownMenuItem(
                    value: 'etisalat_cash',
                    child: Text(isAr ? 'اتصالات كاش' : 'Etisalat Cash'),
                  ),
                  const DropdownMenuItem(
                    value: 'we_pay',
                    child: Text('WE Pay'),
                  ),
                  DropdownMenuItem(
                    value: 'instapay',
                    child: Text(isAr ? 'إنستا باي' : 'InstaPay'),
                  ),
                ],
                onChanged: (v) => setS(() => prov = v ?? prov),
              ),
              TextField(
                controller: name,
                decoration: InputDecoration(
                  labelText: isAr ? 'اسم الخط' : 'Line Name',
                ),
              ),
              TextField(
                controller: num,
                decoration: InputDecoration(
                  labelText: isAr ? 'رقم الخط / IPA' : 'Line Number / IPA',
                ),
              ),
              TextField(
                controller: owner,
                decoration: InputDecoration(
                  labelText: isAr ? 'اسم صاحب الخط' : 'Owner Name',
                ),
              ),
              TextField(
                controller: bal,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: isAr ? 'الرصيد الافتتاحي' : 'Initial Balance',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await ref.read(walletServiceProvider).createAccount(
                    name: name.text.trim().isEmpty ? prov : name.text.trim(),
                    provider: prov,
                    accountNumber: num.text.trim(),
                    ownerName: owner.text.trim(),
                    initialBalance: double.tryParse(bal.text) ?? 0,
                  );
              if (d.mounted) Navigator.pop(d);
              ref.read(walletsProvider.notifier).load();
            },
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    ),
  );
}

void showWalletTxSheet(
  BuildContext ctx,
  WidgetRef ref,
  WalletAccount a,
  WalletAccount? cash,
) {
  final isAr = _isAr(ctx);
  final currency = isAr ? 'ج.م' : 'EGP';
  String type = 'transfer_out';
  String payer = 'customer';
  String fundingSource = 'drawer'; // 'drawer' or 'vodafone_cash'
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
          16,
          16,
          16,
          MediaQuery.of(s).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isAr ? 'عملية على ${a.name}' : 'Transaction on ${a.name}',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'transfer_out',
                    label: Text(isAr ? 'تحويل صادر' : 'Transfer Out'),
                  ),
                  ButtonSegment(
                    value: 'cash_in',
                    label: Text(isAr ? 'سحب عميل' : 'Cash In'),
                  ),
                  ButtonSegment(
                    value: 'topup',
                    label: Text(isAr ? 'تغذية خط' : 'Top-up'),
                  ),
                ],
                selected: {type},
                onSelectionChanged: (v) => setS(() => type = v.first),
              ),
              const SizedBox(height: 10),
              if (type == 'topup') ...[
                Text(
                  isAr ? 'مصدر سداد المندوب:' : 'Funding Source:',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'drawer',
                      label: Text(isAr ? 'كاش من الدرج' : 'Cash Drawer'),
                      icon: const Icon(Icons.point_of_sale, size: 16),
                    ),
                    ButtonSegment(
                      value: 'vodafone_cash',
                      label: Text(isAr ? 'فودافون كاش' : 'Vodafone Cash'),
                      icon: const Icon(Icons.phone_android, size: 16),
                    ),
                  ],
                  selected: {fundingSource},
                  onSelectionChanged: (v) =>
                      setS(() => fundingSource = v.first),
                ),
                if (fundingSource == 'vodafone_cash') ...[
                  const SizedBox(height: 8),
                  if (vfAccounts.isEmpty)
                    Text(
                      isAr
                          ? 'لا يوجد خط فودافون كاش مسجل للخصم منه'
                          : 'No Vodafone Cash line available to deduct from',
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: selectedVfId,
                      decoration: InputDecoration(
                        labelText: isAr
                            ? 'اختر خط فودافون كاش للدفع منه'
                            : 'Select Vodafone Cash line',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: vfAccounts
                          .map((vf) => DropdownMenuItem(
                                value: vf.id,
                                child: Text(
                                  '${vf.name} (${vf.currentBalance.toStringAsFixed(0)} $currency)',
                                ),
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
                decoration: InputDecoration(
                  labelText: isAr ? 'المبلغ' : 'Amount',
                ),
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
                      decoration: InputDecoration(
                        labelText: isAr ? 'عمولة المحل' : 'Shop Commission',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: pFee,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: isAr ? 'رسوم الشبكة' : 'Network Fee',
                      ),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                title: Text(
                  isAr ? 'العمولة على العميل' : 'Commission paid by customer',
                ),
                value: payer == 'customer',
                onChanged: (v) => setS(() => payer = v ? 'customer' : 'shop'),
              ),
              TextField(
                controller: phone,
                decoration: InputDecoration(
                  labelText:
                      isAr ? 'رقم العميل / المندوب' : 'Customer / Agent Phone',
                ),
              ),
              TextField(
                controller: refNo,
                decoration: InputDecoration(
                  labelText: isAr ? 'رقم العملية المرجعي' : 'Reference Number',
                ),
              ),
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
                      SnackBar(
                        content: Text(
                          isAr
                              ? 'يرجى إضافة أو اختيار خط فودافون كاش أولاً'
                              : 'Please add or select a Vodafone Cash line first',
                        ),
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
                child: Text(isAr ? 'تنفيذ العملية' : 'Execute Transaction'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void showReconcileDialog(BuildContext ctx, WidgetRef ref, WalletAccount a) {
  final isAr = _isAr(ctx);
  final currency = isAr ? 'ج.م' : 'EGP';
  final actual =
      TextEditingController(text: a.currentBalance.toStringAsFixed(0));
  final notes = TextEditingController();
  showDialog(
    context: ctx,
    builder: (d) => AlertDialog(
      title: Text(isAr ? 'تسوية رصيد ${a.name}' : 'Reconcile ${a.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isAr
                ? 'رصيد النظام: ${a.currentBalance.toStringAsFixed(0)} $currency'
                : 'System Balance: ${a.currentBalance.toStringAsFixed(0)} $currency',
          ),
          TextField(
            controller: actual,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: isAr ? 'الرصيد الفعلي' : 'Actual Balance',
            ),
          ),
          TextField(
            controller: notes,
            decoration: InputDecoration(
              labelText: isAr ? 'ملاحظة' : 'Notes',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(d),
          child: Text(isAr ? 'إلغاء' : 'Cancel'),
        ),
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
          child: Text(isAr ? 'اعتماد' : 'Confirm'),
        ),
      ],
    ),
  );
}

void showEditWalletDialog(BuildContext ctx, WidgetRef ref, WalletAccount a) {
  final isAr = _isAr(ctx);
  final name = TextEditingController(text: a.name);
  final num = TextEditingController(text: a.accountNumber ?? '');
  final owner = TextEditingController(text: a.ownerName ?? '');
  showDialog(
    context: ctx,
    builder: (d) => AlertDialog(
      title: Text(isAr ? 'تعديل / حذف المحفظة أو الخط' : 'Edit / Delete Wallet'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            decoration: InputDecoration(
              labelText: isAr ? 'اسم المحفظة / الخط' : 'Wallet / Line Name',
            ),
          ),
          TextField(
            controller: num,
            decoration: InputDecoration(
              labelText: isAr ? 'رقم الخط / IPA' : 'Line Number / IPA',
            ),
          ),
          TextField(
            controller: owner,
            decoration: InputDecoration(
              labelText: isAr ? 'اسم صاحب الخط' : 'Owner Name',
            ),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: Text(isAr ? 'حذف' : 'Delete'),
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: d,
              builder: (c) => AlertDialog(
                title: Text(isAr ? 'تأكيد الحذف' : 'Confirm Delete'),
                content: Text(
                  isAr
                      ? 'هل أنت متأكد من حذف "${a.name}" نهائياً؟'
                      : 'Are you sure you want to permanently delete "${a.name}"?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(isAr ? 'إلغاء' : 'Cancel'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(isAr ? 'حذف نهائياً' : 'Delete'),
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
          onPressed: () => Navigator.pop(d),
          child: Text(isAr ? 'إلغاء' : 'Cancel'),
        ),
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
          child: Text(isAr ? 'حفظ التعديل' : 'Save Changes'),
        ),
      ],
    ),
  );
}