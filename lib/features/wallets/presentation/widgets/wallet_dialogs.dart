import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../providers/wallets_provider.dart';
import 'wallet_brand.dart';

bool _isAr(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

void showAddWalletDialog(BuildContext ctx, WidgetRef ref) {
  final isAr = _isAr(ctx);
  final name = TextEditingController();
  final num = TextEditingController();
  final owner = TextEditingController();
  final bal = TextEditingController(text: '0');
  String prov = 'vodafone_cash';
  String limitPreset = 'standard';
  bool isSaving = false;

  const providers = [
    'vodafone_cash',
    'orange_cash',
    'etisalat_cash',
    'we_pay',
    'instapay',
  ];

  showDialog(
    context: ctx,
    barrierDismissible: false,
    builder: (d) => StatefulBuilder(
      builder: (d, setS) {
        final isInsta = prov == 'instapay';
        return AlertDialog(
          title: Row(
            children: [
              WalletBrandBadge(provider: prov, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(isAr ? 'إضافة خط جديد' : 'Add New Line'),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: prov,
                  decoration: InputDecoration(
                    labelText: isAr ? 'الشركة / المزوّد' : 'Provider',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: providers.map((p) {
                    final b = WalletBrand.of(p);
                    return DropdownMenuItem(
                      value: p,
                      child: Row(
                        children: [
                          WalletBrandBadge(provider: p, size: 24),
                          const SizedBox(width: 8),
                          Text(isAr ? b.arName : b.enName),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged:
                      isSaving ? null : (v) => setS(() => prov = v ?? prov),
                ),
                const SizedBox(height: 10),
                if (isInsta)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: WalletBrand.of('instapay')
                          .color
                          .withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isAr
                          ? 'إنستا باي بدون ليميت يومي أو شهري'
                          : 'InstaPay has no daily/monthly limits',
                      style: TextStyle(
                        color: WalletBrand.of('instapay').color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: limitPreset,
                    decoration: InputDecoration(
                      labelText: isAr ? 'حدود الخط (الليميت)' : 'Line Limit',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'standard',
                        child: Text(
                          isAr
                              ? '10,000 يومي / 60,000 شهري'
                              : '10,000 Daily / 60,000 Monthly',
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'business',
                        child: Text(
                          isAr
                              ? '60,000 يومي / 200,000 شهري'
                              : '60,000 Daily / 200,000 Monthly',
                        ),
                      ),
                    ],
                    onChanged: isSaving
                        ? null
                        : (v) => setS(() => limitPreset = v ?? limitPreset),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: name,
                  enabled: !isSaving,
                  decoration: InputDecoration(
                    labelText: isAr ? 'اسم الخط' : 'Line Name',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: num,
                  enabled: !isSaving,
                  decoration: InputDecoration(
                    labelText: isAr ? 'رقم الخط / IPA' : 'Line Number / IPA',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: owner,
                        enabled: !isSaving,
                        decoration: InputDecoration(
                          labelText: isAr ? 'صاحب الخط' : 'Owner',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: bal,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isAr ? 'الرصيد' : 'Balance',
                          isDense: true,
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
              onPressed: isSaving ? null : () => Navigator.pop(d),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setS(() => isSaving = true);
                      final double dLimit = isInsta
                          ? 0
                          : (limitPreset == 'standard' ? 10000 : 60000);
                      final double mLimit = isInsta
                          ? 0
                          : (limitPreset == 'standard' ? 60000 : 200000);
                      try {
                        await ref.read(walletServiceProvider).createAccount(
                              name: name.text.trim().isEmpty
                                  ? WalletBrand.of(prov).arName
                                  : name.text.trim(),
                              provider: prov,
                              accountNumber: num.text.trim(),
                              ownerName: owner.text.trim(),
                              initialBalance: double.tryParse(bal.text) ?? 0,
                              dailyInLimit: dLimit,
                              dailyOutLimit: dLimit,
                              monthlyInLimit: mLimit,
                              monthlyOutLimit: mLimit,
                            );
                        if (d.mounted) Navigator.pop(d);
                        await ref.read(walletsProvider.notifier).load();
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr
                                    ? 'تم حفظ الخط بنجاح'
                                    : 'Wallet saved successfully',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        setS(() => isSaving = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr
                                    ? 'فشل حفظ الخط: $e'
                                    : 'Failed to save wallet: $e',
                              ),
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 8),
                            ),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        );
      },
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
  final isInsta = a.provider == 'instapay';
  final brand = WalletBrand.of(a.provider);
  String type = 'transfer_out';
  String payer = 'customer';
  String fundingSource = 'drawer';
  String? selectedVfId;
  bool isSaving = false;

  final walletsState = ref.read(walletsProvider);
  final List<WalletAccount> vfAccounts = walletsState.accounts
      .where((w) => w.provider == 'vodafone_cash' && w.id != a.id)
      .toList();
  if (vfAccounts.isNotEmpty) {
    selectedVfId = vfAccounts.first.id;
  }

  final amt = TextEditingController();
  final commPct = TextEditingController(
    text: a.defaultCommissionPct.toStringAsFixed(1).replaceAll('.0', ''),
  );
  final comm = TextEditingController(text: '0');
  final pFee = TextEditingController();
  final phone = TextEditingController();
  final refNo = TextEditingController();

  showModalBottomSheet(
    context: ctx,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (s) => DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (s, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: Theme.of(s).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: StatefulBuilder(
          builder: (s, setS) {
            final enteredAmt = double.tryParse(amt.text) ?? 0;
            final dailyRem = a.dailyOutRemaining;
            final monthlyRem = a.monthlyOutRemaining;
            final actionColor = type == 'transfer_out'
                ? Colors.green.shade700
                : (type == 'cash_in'
                    ? Colors.orange.shade800
                    : Colors.blue.shade700);

            return ListView(
              controller: scrollCtrl,
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                MediaQuery.of(s).viewInsets.bottom + 18,
              ),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                // الهيدر: صف علوي (اللوجو + الاسم/الرقم + الرصيد) وصف سفلي للمتبقي
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: brand.softBg,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: brand.color.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          WalletBrandBadge(provider: a.provider, size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if ((a.accountNumber ?? '').isNotEmpty)
                                  Text(
                                    a.accountNumber!,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${a.currentBalance.toStringAsFixed(0)} $currency',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                              color: brand.color,
                            ),
                          ),
                        ],
                      ),
                      if (!isInsta) ...[
                        const SizedBox(height: 8),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isAr
                                  ? 'متبقي يومي: ${(dailyRem - (type == 'topup' ? 0 : enteredAmt)).clamp(0.0, double.infinity).toStringAsFixed(0)}'
                                  : 'Daily rem: ${(dailyRem - (type == 'topup' ? 0 : enteredAmt)).clamp(0.0, double.infinity).toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              isAr
                                  ? 'متبقي شهري: ${(monthlyRem - (type == 'topup' ? 0 : enteredAmt)).clamp(0.0, double.infinity).toStringAsFixed(0)}'
                                  : 'Monthly rem: ${(monthlyRem - (type == 'topup' ? 0 : enteredAmt)).clamp(0.0, double.infinity).toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // الصف 1: نوع العملية
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'transfer_out',
                      label: Text(isAr ? 'سحب' : 'Withdraw'),
                      icon: const Icon(Icons.arrow_downward, size: 16),
                    ),
                    ButtonSegment(
                      value: 'cash_in',
                      label: Text(isAr ? 'إيداع' : 'Deposit'),
                      icon: const Icon(Icons.arrow_upward, size: 16),
                    ),
                    ButtonSegment(
                      value: 'topup',
                      label: Text(isAr ? 'تغذية' : 'Top-up'),
                      icon: const Icon(Icons.add_circle_outline, size: 16),
                    ),
                  ],
                  selected: {type},
                  onSelectionChanged: (v) => setS(() => type = v.first),
                ),
                if (type == 'topup') ...[
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'drawer',
                        label: Text(isAr ? 'من الدرج' : 'Cash Drawer'),
                      ),
                      ButtonSegment(
                        value: 'vodafone_cash',
                        label: Text(isAr ? 'فودافون كاش' : 'Vodafone Cash'),
                      ),
                    ],
                    selected: {fundingSource},
                    onSelectionChanged: (v) =>
                        setS(() => fundingSource = v.first),
                  ),
                  if (fundingSource == 'vodafone_cash' &&
                      vfAccounts.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedVfId,
                      decoration: InputDecoration(
                        labelText:
                            isAr ? 'خط فودافون كاش' : 'Vodafone Cash Line',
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
                ],
                const SizedBox(height: 12),
                // الصف 2: المبلغ
                TextField(
                  controller: amt,
                  enabled: !isSaving,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    labelText:
                        isAr ? 'المبلغ ($currency)' : 'Amount ($currency)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    final x = double.tryParse(v) ?? 0;
                    final pct =
                        double.tryParse(commPct.text) ?? a.defaultCommissionPct;
                    final c = x * pct / 100;
                    comm.text =
                        (c < a.minCommission && x > 0 ? a.minCommission : c)
                            .toStringAsFixed(0);
                    setS(() {});
                  },
                ),
                const SizedBox(height: 10),
                // نسبة % | العمولة | الرسوم
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: commPct,
                        enabled: !isSaving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: isAr ? 'نسبة %' : 'Comm %',
                          hintText: '1',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (v) {
                          final x = double.tryParse(amt.text) ?? 0;
                          final pct = double.tryParse(v) ?? 0;
                          final c = x * pct / 100;
                          comm.text = (c < a.minCommission && x > 0
                                  ? a.minCommission
                                  : c)
                              .toStringAsFixed(0);
                          setS(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: comm,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isAr ? 'العمولة' : 'Commission',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: pFee,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isAr ? 'الرسوم' : 'Fee',
                          hintText: '0',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // الصف 3: رقم العميل (عرض كامل على الموبايل)
                TextField(
                  controller: phone,
                  enabled: !isSaving,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText:
                        isAr ? 'رقم العميل (اختياري)' : 'Customer Phone (opt)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                // الصف 4: رقم المرجع (عرض كامل على الموبايل)
                TextField(
                  controller: refNo,
                  enabled: !isSaving,
                  decoration: InputDecoration(
                    labelText:
                        isAr ? 'رقم المرجع (اختياري)' : 'Reference No (opt)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    isAr ? 'العمولة على العميل' : 'Commission paid by customer',
                    style: const TextStyle(fontSize: 13),
                  ),
                  value: payer == 'customer',
                  onChanged: (v) => setS(() => payer = v ? 'customer' : 'shop'),
                ),
                const SizedBox(height: 6),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: actionColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final v = double.tryParse(amt.text) ?? 0;
                          if (v <= 0) return;

                          final sourceId = (type == 'topup' &&
                                  fundingSource == 'vodafone_cash')
                              ? selectedVfId
                              : cash?.id;

                          setS(() => isSaving = true);
                          try {
                            await ref
                                .read(walletServiceProvider)
                                .recordTransaction(
                                  accountId: a.id,
                                  cashAccountId: sourceId,
                                  txType: type,
                                  amount: v,
                                  providerFee: double.tryParse(pFee.text) ?? 0,
                                  shopCommission:
                                      double.tryParse(comm.text) ?? 0,
                                  feePayer: payer,
                                  clientPhone: phone.text.trim(),
                                  referenceNo: refNo.text.trim(),
                                );
                            if (s.mounted) Navigator.pop(s);
                            await ref.read(walletsProvider.notifier).load();
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isAr
                                        ? 'تم تنفيذ العملية بنجاح'
                                        : 'Transaction recorded successfully',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } catch (e) {
                            setS(() => isSaving = false);
                            if (s.mounted) {
                              ScaffoldMessenger.of(s).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isAr
                                        ? 'فشل تسجيل العملية: $e'
                                        : 'Failed to record transaction: $e',
                                  ),
                                  backgroundColor: Colors.red,
                                  duration: const Duration(seconds: 8),
                                ),
                              );
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          type == 'transfer_out'
                              ? (isAr ? 'تنفيذ السحب' : 'Execute Withdraw')
                              : (type == 'cash_in'
                                  ? (isAr ? 'تنفيذ الإيداع' : 'Execute Deposit')
                                  : (isAr
                                      ? 'تنفيذ التغذية'
                                      : 'Execute Top-up')),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ],
            );
          },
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
  bool isSaving = false;

  showDialog(
    context: ctx,
    builder: (d) => StatefulBuilder(
      builder: (d, setS) => AlertDialog(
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
              enabled: !isSaving,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: isAr ? 'الرصيد الفعلي' : 'Actual Balance',
              ),
            ),
            TextField(
              controller: notes,
              enabled: !isSaving,
              decoration: InputDecoration(
                labelText: isAr ? 'ملاحظة' : 'Notes',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.pop(d),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: isSaving
                ? null
                : () async {
                    setS(() => isSaving = true);
                    try {
                      await ref.read(walletServiceProvider).reconcileAccount(
                            accountId: a.id,
                            systemBalance: a.currentBalance,
                            actualBalance: double.tryParse(actual.text) ??
                                a.currentBalance,
                            notes: notes.text.trim(),
                          );
                      if (d.mounted) Navigator.pop(d);
                      await ref.read(walletsProvider.notifier).load();
                    } catch (e) {
                      setS(() => isSaving = false);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              isAr ? 'فشل التسوية: $e' : 'Reconcile failed: $e',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
            child: Text(isAr ? 'اعتماد' : 'Confirm'),
          ),
        ],
      ),
    ),
  );
}

void showEditWalletDialog(BuildContext ctx, WidgetRef ref, WalletAccount a) {
  final isAr = _isAr(ctx);
  final name = TextEditingController(text: a.name);
  final num = TextEditingController(text: a.accountNumber ?? '');
  final owner = TextEditingController(text: a.ownerName ?? '');
  bool isSaving = false;

  showDialog(
    context: ctx,
    builder: (d) => StatefulBuilder(
      builder: (d, setS) => AlertDialog(
        title: Text(isAr ? 'تعديل المحفظة' : 'Edit Wallet'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              enabled: !isSaving,
              decoration: InputDecoration(
                labelText: isAr ? 'اسم المحفظة / الخط' : 'Wallet / Line Name',
              ),
            ),
            TextField(
              controller: num,
              enabled: !isSaving,
              decoration: InputDecoration(
                labelText: isAr ? 'رقم الخط / IPA' : 'Line Number / IPA',
              ),
            ),
            TextField(
              controller: owner,
              enabled: !isSaving,
              decoration: InputDecoration(
                labelText: isAr ? 'اسم صاحب الخط' : 'Owner Name',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.pop(d),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: isSaving
                ? null
                : () async {
                    setS(() => isSaving = true);
                    try {
                      await ref.read(walletServiceProvider).updateAccount(
                            id: a.id,
                            name: name.text.trim().isEmpty
                                ? a.name
                                : name.text.trim(),
                            accountNumber: num.text.trim(),
                            ownerName: owner.text.trim(),
                          );
                      if (d.mounted) Navigator.pop(d);
                      await ref.read(walletsProvider.notifier).load();
                    } catch (e) {
                      setS(() => isSaving = false);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              isAr ? 'فشل التعديل: $e' : 'Update failed: $e',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
            child: Text(isAr ? 'حفظ التعديل' : 'Save Changes'),
          ),
        ],
      ),
    ),
  );
}
