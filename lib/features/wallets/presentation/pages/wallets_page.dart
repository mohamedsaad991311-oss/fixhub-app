import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../providers/wallets_provider.dart';
import '../widgets/wallet_brand.dart';
import '../widgets/wallet_dialogs.dart';

class WalletsPage extends ConsumerWidget {
  const WalletsPage({super.key});

  bool _isAr(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar';

  String _txTypeLabel(String type, bool isAr) {
    switch (type) {
      case 'transfer_out':
        return isAr ? 'سحب' : 'Withdraw';
      case 'cash_in':
        return isAr ? 'إيداع' : 'Deposit';
      case 'topup':
        return isAr ? 'تغذية' : 'Top-up';
      default:
        return type;
    }
  }

  String _filterLabel(String filter, bool isAr) {
    switch (filter) {
      case 'all':
        return isAr ? 'الكل' : 'All';
      case 'vodafone_cash':
        return isAr ? 'فودافون' : 'Vodafone';
      case 'orange_cash':
        return isAr ? 'أورانج' : 'Orange';
      case 'etisalat_cash':
        return isAr ? 'اتصالات' : 'Etisalat';
      case 'we_pay':
        return 'WE Pay';
      case 'instapay':
        return isAr ? 'إنستا باي' : 'InstaPay';
      case 'near_limit':
        return isAr ? 'قريب الليمت' : 'Near Limit';
      default:
        return filter;
    }
  }

  Future<void> _confirmAndDeleteWallet(
    BuildContext ctx,
    WidgetRef ref,
    WalletAccount a,
    bool isAr,
  ) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (d) => AlertDialog(
        title: Text(isAr ? 'تأكيد حذف المحفظة' : 'Confirm Delete'),
        content: Text(
          isAr
              ? 'هل أنت متأكد من حذف "${a.name}" نهائياً؟'
              : 'Are you sure you want to permanently delete "${a.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(d, true),
            child: Text(isAr ? 'حذف نهائياً' : 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(walletServiceProvider).deleteAccount(a.id);
      await ref.read(walletsProvider.notifier).load();
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text(
              isAr ? 'تم حذف المحفظة بنجاح' : 'Wallet deleted successfully',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'فشل الحذف: $e' : 'Delete failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _confirmAndDeleteTx(
    BuildContext ctx,
    WidgetRef ref,
    WalletTransactionItem tx,
    bool isAr,
  ) async {
    final currency = isAr ? 'ج.م' : 'EGP';
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (d) => AlertDialog(
        title: Text(isAr ? 'تأكيد حذف العملية' : 'Confirm Delete'),
        content: Text(
          isAr
              ? 'هل أنت متأكد من حذف "${_txTypeLabel(tx.txType, true)}" بمبلغ ${tx.amount.toStringAsFixed(0)} $currency؟'
              : 'Delete "${_txTypeLabel(tx.txType, false)}" of ${tx.amount.toStringAsFixed(0)} $currency?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(d, true),
            child: Text(isAr ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await ref.read(walletServiceProvider).deleteTransaction(tx.id);
    await ref.read(walletsProvider.notifier).load();
  }

  Widget _numberBadge(String number, Color brandColor) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: brandColor.withValues(alpha: 0.08),
          border: Border.all(color: brandColor.withValues(alpha: 0.25)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          number,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: brandColor,
            letterSpacing: 0.4,
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = _isAr(context);
    final currency = isAr ? 'ج.م' : 'EGP';
    final st = ref.watch(walletsProvider);
    final nt = ref.read(walletsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'المحافظ الإلكترونية' : 'E-Wallets'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: nt.load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddWalletDialog(context, ref),
        icon: const Icon(Icons.add),
        label: Text(isAr ? 'إضافة خط' : 'Add Line'),
      ),
      body: st.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: nt.load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 84),
                children: [
                  if (st.error != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        border: Border.all(color: Colors.red.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        st.error!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _kpi(isAr ? 'المحافظ' : 'Wallets',
                            '${st.totalWalletsBalance.toStringAsFixed(0)} $currency', Colors.red),
                        const SizedBox(width: 8),
                        _kpi(isAr ? 'إنستا باي' : 'InstaPay',
                            '${st.totalInstapayBalance.toStringAsFixed(0)} $currency', Colors.indigo),
                        const SizedBox(width: 8),
                        _kpi(isAr ? 'ربح اليوم' : 'Today Profit',
                            '${st.todayCommissionProfit.toStringAsFixed(0)} $currency', Colors.green),
                        const SizedBox(width: 8),
                        _kpi(isAr ? 'قريب الليمت' : 'Near Limit',
                            '${st.nearLimitCount}', Colors.orange),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search, size: 20),
                            hintText: isAr
                                ? 'بحث بالاسم أو الرقم...'
                                : 'Search name or number...',
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 8),
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: nt.setQuery,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SegmentedButton<WalletsViewMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: WalletsViewMode.list,
                            icon: Icon(Icons.view_agenda_outlined, size: 18),
                          ),
                          ButtonSegment(
                            value: WalletsViewMode.grid,
                            icon: Icon(Icons.grid_view_outlined, size: 18),
                          ),
                          ButtonSegment(
                            value: WalletsViewMode.table,
                            icon: Icon(Icons.table_rows_outlined, size: 18),
                          ),
                        ],
                        selected: {st.viewMode},
                        onSelectionChanged: (v) => nt.setViewMode(v.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        'all',
                        'vodafone_cash',
                        'orange_cash',
                        'etisalat_cash',
                        'we_pay',
                        'instapay',
                        'near_limit',
                      ]
                          .map(
                            (f) => Padding(
                              padding: EdgeInsets.only(
                                left: isAr ? 6 : 0,
                                right: isAr ? 0 : 6,
                              ),
                              child: ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(_filterLabel(f, isAr),
                                    style: const TextStyle(fontSize: 12)),
                                selected: st.filter == f,
                                onSelected: (_) => nt.setFilter(f),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (st.filteredAccounts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          isAr
                              ? 'لا توجد محافظ — اضغط "إضافة خط" للبدء'
                              : 'No wallets yet — tap "Add Line"',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else if (st.viewMode == WalletsViewMode.list)
                    ...st.filteredAccounts.map(
                      (a) => _card(
                        context,
                        ref,
                        a,
                        st.cashDrawer,
                        st.isPinned(a.id),
                        nt,
                        isAr,
                      ),
                    )
                  else if (st.viewMode == WalletsViewMode.grid)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: st.filteredAccounts
                          .map(
                            (a) => SizedBox(
                              width: 300,
                              child: _card(
                                context,
                                ref,
                                a,
                                st.cashDrawer,
                                st.isPinned(a.id),
                                nt,
                                isAr,
                              ),
                            ),
                          )
                          .toList(),
                    )
                  else
                    _tableView(context, ref, st, nt, isAr),
                  const SizedBox(height: 14),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      isAr ? 'أحدث العمليات' : 'Recent Transactions',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (st.transactions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Center(
                        child: Text(
                          isAr ? 'لا توجد عمليات بعد' : 'No transactions yet',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ...st.transactions
                        .map((tx) => _txCard(context, ref, tx, isAr)),
                ],
              ),
            ),
    );
  }

  Widget _tableView(
    BuildContext ctx,
    WidgetRef ref,
    WalletsState st,
    WalletsNotifier nt,
    bool isAr,
  ) {
    final currency = isAr ? 'ج.م' : 'EGP';
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 14,
        dataRowMinHeight: 44,
        dataRowMaxHeight: 50,
        columns: [
          DataColumn(label: Text(isAr ? 'تثبيت' : 'Pin')),
          DataColumn(label: Text(isAr ? 'الخط' : 'Line')),
          DataColumn(label: Text(isAr ? 'الرقم' : 'Number')),
          DataColumn(label: Text(isAr ? 'الرصيد' : 'Balance')),
          DataColumn(label: Text(isAr ? 'متبقي يومي' : 'Daily')),
          DataColumn(label: Text(isAr ? 'متبقي شهري' : 'Monthly')),
          DataColumn(label: Text(isAr ? 'إجراءات' : 'Actions')),
        ],
        rows: st.filteredAccounts.map((a) {
          final isPinned = st.isPinned(a.id);
          final isInsta = a.provider == 'instapay';
          final brand = WalletBrand.of(a.provider);
          return DataRow(
            cells: [
              DataCell(
                IconButton(
                  icon: Icon(
                    isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                    size: 18,
                    color: isPinned ? Colors.amber.shade800 : Colors.grey,
                  ),
                  onPressed: () => nt.togglePin(a.id),
                ),
              ),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WalletBrandBadge(provider: a.provider, size: 24),
                    const SizedBox(width: 8),
                    Text(a.name,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              DataCell(
                (a.accountNumber ?? '').isNotEmpty
                    ? _numberBadge(a.accountNumber!, brand.color)
                    : const Text('-'),
              ),
              DataCell(Text(
                '${a.currentBalance.toStringAsFixed(0)} $currency',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: brand.color),
              )),
              DataCell(Text(isInsta
                  ? (isAr ? 'مفتوح' : '∞')
                  : a.dailyOutRemaining.toStringAsFixed(0))),
              DataCell(Text(isInsta
                  ? (isAr ? 'مفتوح' : '∞')
                  : a.monthlyOutRemaining.toStringAsFixed(0))),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.swap_horiz,
                          color: brand.color, size: 20),
                      onPressed: () =>
                          showWalletTxSheet(ctx, ref, a, st.cashDrawer),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: () => showEditWalletDialog(ctx, ref, a),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.red, size: 18),
                      onPressed: () =>
                          _confirmAndDeleteWallet(ctx, ref, a, isAr),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _kpi(String t, String v, MaterialColor c) => Container(
        constraints: const BoxConstraints(minWidth: 110),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t, style: TextStyle(fontSize: 11, color: c.shade800)),
            Text(
              v,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: c.shade900,
              ),
            ),
          ],
        ),
      );

  Widget _card(
    BuildContext ctx,
    WidgetRef ref,
    WalletAccount a,
    WalletAccount? cash,
    bool isPinned,
    WalletsNotifier nt,
    bool isAr,
  ) {
    final currency = isAr ? 'ج.م' : 'EGP';
    final isInsta = a.provider == 'instapay';
    final brand = WalletBrand.of(a.provider);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: isPinned
            ? BorderSide(color: Colors.amber.shade600, width: 1.5)
            : BorderSide(color: Colors.grey.shade200),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // شريط لوني جانبي بلون الشركة
            Container(width: 5, color: brand.color),
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // السطر 1: دبوس + لوجو الشركة + اسم + مربع الرقم + الرصيد
                    Row(
                      children: [
                        InkWell(
                          onTap: () => nt.togglePin(a.id),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              isPinned
                                  ? Icons.push_pin
                                  : Icons.push_pin_outlined,
                              size: 18,
                              color: isPinned
                                  ? Colors.amber.shade800
                                  : Colors.grey,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        WalletBrandBadge(provider: a.provider, size: 30),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                a.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              if ((a.accountNumber ?? '').isNotEmpty)
                                _numberBadge(a.accountNumber!, brand.color),
                            ],
                          ),
                        ),
                        Text(
                          '${a.currentBalance.toStringAsFixed(0)} $currency',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: brand.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // السطر 2: شريطين رفيعين جنب بعض لليومي والشهري
                    if (isInsta)
                      Text(
                        isAr
                            ? 'إنستا باي — بدون ليميت'
                            : 'InstaPay — Unlimited',
                        style: TextStyle(
                          fontSize: 11,
                          color: brand.color,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr
                                      ? 'يومي: ${a.dailyOutRemaining.toStringAsFixed(0)}'
                                      : 'Daily: ${a.dailyOutRemaining.toStringAsFixed(0)}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                const SizedBox(height: 2),
                                LinearProgressIndicator(
                                  value: a.dailyOutRatio,
                                  minHeight: 4,
                                  color: a.dailyOutRatio >= 0.8
                                      ? Colors.orange
                                      : Colors.green,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr
                                      ? 'شهري: ${a.monthlyOutRemaining.toStringAsFixed(0)}'
                                      : 'Monthly: ${a.monthlyOutRemaining.toStringAsFixed(0)}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                const SizedBox(height: 2),
                                LinearProgressIndicator(
                                  value: a.monthlyOutRatio,
                                  minHeight: 4,
                                  color: a.monthlyOutRatio >= 0.8
                                      ? Colors.red
                                      : Colors.blue,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 6),
                    // السطر 3: زر سحب / إيداع + أيقونات واضحة (تسوية / تعديل / حذف أحمر)
                    Row(
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: brand.color,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () =>
                              showWalletTxSheet(ctx, ref, a, cash),
                          icon: const Icon(Icons.swap_horiz, size: 16),
                          label: Text(
                            isAr ? 'سحب / إيداع' : 'Transact',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon:
                              const Icon(Icons.fact_check_outlined, size: 18),
                          tooltip: isAr ? 'تسوية' : 'Reconcile',
                          onPressed: () => showReconcileDialog(ctx, ref, a),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          tooltip: isAr ? 'تعديل' : 'Edit',
                          onPressed: () => showEditWalletDialog(ctx, ref, a),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 18),
                          tooltip: isAr ? 'حذف' : 'Delete',
                          onPressed: () =>
                              _confirmAndDeleteWallet(ctx, ref, a, isAr),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _txCard(
    BuildContext ctx,
    WidgetRef ref,
    WalletTransactionItem tx,
    bool isAr,
  ) {
    final currency = isAr ? 'ج.م' : 'EGP';
    return Card(
      margin: const EdgeInsets.only(bottom: 5),
      child: ListTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        leading: CircleAvatar(
          radius: 15,
          backgroundColor: tx.txType == 'topup'
              ? Colors.blue.withValues(alpha: 0.12)
              : (tx.txType == 'cash_in'
                  ? Colors.orange.withValues(alpha: 0.12)
                  : Colors.green.withValues(alpha: 0.12)),
          child: Icon(
            tx.txType == 'topup'
                ? Icons.add_circle_outline
                : (tx.txType == 'cash_in'
                    ? Icons.arrow_upward
                    : Icons.arrow_downward),
            size: 16,
            color: tx.txType == 'topup'
                ? Colors.blue
                : (tx.txType == 'cash_in' ? Colors.orange : Colors.green),
          ),
        ),
        title: Text(
          '${_txTypeLabel(tx.txType, isAr)} — ${tx.amount.toStringAsFixed(0)} $currency',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        subtitle: Text(
          isAr
              ? 'عمولة: ${tx.shopCommission.toStringAsFixed(0)} $currency • ${tx.createdAt.year}/${tx.createdAt.month}/${tx.createdAt.day}'
              : 'Commission: ${tx.shopCommission.toStringAsFixed(0)} $currency • ${tx.createdAt.year}/${tx.createdAt.month}/${tx.createdAt.day}',
          style: const TextStyle(fontSize: 11),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
          tooltip: isAr ? 'حذف' : 'Delete',
          onPressed: () => _confirmAndDeleteTx(ctx, ref, tx, isAr),
        ),
      ),
    );
  }
}