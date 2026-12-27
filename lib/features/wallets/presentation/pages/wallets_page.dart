import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../providers/wallets_provider.dart';
import '../widgets/wallet_dialogs.dart';

class WalletsPage extends ConsumerWidget {
  const WalletsPage({super.key});

  bool _isAr(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar';

  String _txTypeLabel(String type, bool isAr) {
    switch (type) {
      case 'transfer_out':
        return isAr ? 'تحويل صادر' : 'Outgoing Transfer';
      case 'cash_in':
        return isAr ? 'سحب عميل' : 'Cash In';
      case 'topup':
        return isAr ? 'تغذية رصيد' : 'Top-up';
      default:
        return type;
    }
  }

  String _filterLabel(String filter, bool isAr) {
    switch (filter) {
      case 'all':
        return isAr ? 'الكل' : 'All';
      case 'vodafone_cash':
        return isAr ? 'فودافون كاش' : 'Vodafone Cash';
      case 'orange_cash':
        return isAr ? 'أورانج كاش' : 'Orange Cash';
      case 'etisalat_cash':
        return isAr ? 'اتصالات كاش' : 'Etisalat Cash';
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
              ? 'هل أنت متأكد من حذف عملية "${_txTypeLabel(tx.txType, true)}" بمبلغ ${tx.amount.toStringAsFixed(0)} $currency نهائياً؟'
              : 'Are you sure you want to permanently delete "${_txTypeLabel(tx.txType, false)}" of ${tx.amount.toStringAsFixed(0)} $currency?',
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

    await ref.read(walletServiceProvider).deleteTransaction(tx.id);
    await ref.read(walletsProvider.notifier).load();

    if (ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'تم حذف العملية بنجاح' : 'Transaction deleted successfully',
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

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
        label: Text(isAr ? 'إضافة خط / محفظة' : 'Add Line / Wallet'),
      ),
      body: st.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: nt.load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _kpi(
                        isAr ? 'المحافظ' : 'Wallets',
                        '${st.totalWalletsBalance.toStringAsFixed(0)} $currency',
                        Colors.red,
                      ),
                      _kpi(
                        isAr ? 'إنستا باي' : 'InstaPay',
                        '${st.totalInstapayBalance.toStringAsFixed(0)} $currency',
                        Colors.purple,
                      ),
                      _kpi(
                        isAr ? 'ربح العمولات' : 'Commissions',
                        '${st.todayCommissionProfit.toStringAsFixed(0)} $currency',
                        Colors.green,
                      ),
                      _kpi(
                        isAr ? 'قريب الليمت' : 'Near Limit',
                        isAr
                            ? '${st.nearLimitCount} خط'
                            : '${st.nearLimitCount} lines',
                        Colors.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: isAr
                          ? 'بحث بالاسم أو الرقم...'
                          : 'Search by name or number...',
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: nt.setQuery,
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
                                label: Text(_filterLabel(f, isAr)),
                                selected: st.filter == f,
                                onSelected: (_) => nt.setFilter(f),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (st.filteredAccounts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          isAr
                              ? 'لا توجد محافظ أو خطوط مضافة بعد — اضغط "إضافة خط / محفظة" للبدء'
                              : 'No wallets or lines yet — tap "Add Line / Wallet" to start',
                          style: const TextStyle(color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ...st.filteredAccounts.map(
                      (a) => _card(context, ref, a, st.cashDrawer, isAr),
                    ),
                  const SizedBox(height: 16),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      isAr ? 'أحدث العمليات المسجلة' : 'Recent Transactions',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (st.transactions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: Text(
                          isAr
                              ? 'لا توجد عمليات مسجلة بعد'
                              : 'No transactions recorded yet',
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

  Widget _kpi(String t, String v, MaterialColor c) => Container(
        width: 160,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t, style: TextStyle(fontSize: 12, color: c.shade800)),
            Text(
              v,
              style: TextStyle(
                fontSize: 16,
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
    bool isAr,
  ) {
    final currency = isAr ? 'ج.م' : 'EGP';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${a.name} ${a.accountNumber ?? ''}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Text(
                  '${a.currentBalance.toStringAsFixed(0)} $currency',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.teal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isAr
                  ? 'يومي: ${a.dailyOutUsed.toStringAsFixed(0)} / ${a.dailyOutLimit.toStringAsFixed(0)} (متبقي ${a.dailyOutRemaining.toStringAsFixed(0)})'
                  : 'Daily: ${a.dailyOutUsed.toStringAsFixed(0)} / ${a.dailyOutLimit.toStringAsFixed(0)} (rem ${a.dailyOutRemaining.toStringAsFixed(0)})',
              style: const TextStyle(fontSize: 12),
            ),
            LinearProgressIndicator(
              value: a.dailyOutRatio,
              color: a.dailyOutRatio >= 0.8 ? Colors.orange : Colors.green,
            ),
            const SizedBox(height: 6),
            Text(
              isAr
                  ? 'شهري: ${a.monthlyOutUsed.toStringAsFixed(0)} / ${a.monthlyOutLimit.toStringAsFixed(0)} (متبقي ${a.monthlyOutRemaining.toStringAsFixed(0)})'
                  : 'Monthly: ${a.monthlyOutUsed.toStringAsFixed(0)} / ${a.monthlyOutLimit.toStringAsFixed(0)} (rem ${a.monthlyOutRemaining.toStringAsFixed(0)})',
              style: const TextStyle(fontSize: 12),
            ),
            LinearProgressIndicator(
              value: a.monthlyOutRatio,
              color: a.monthlyOutRatio >= 0.8 ? Colors.red : Colors.blue,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () => showWalletTxSheet(ctx, ref, a, cash),
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: Text(isAr ? 'تحويل / سحب' : 'Transfer / Cash In'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => showReconcileDialog(ctx, ref, a),
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: Text(isAr ? 'تسوية' : 'Reconcile'),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: isAr ? 'تعديل / حذف المحفظة' : 'Edit / Delete Wallet',
                  onPressed: () => showEditWalletDialog(ctx, ref, a),
                ),
              ],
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
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          backgroundColor: tx.txType == 'topup'
              ? Colors.blue.withValues(alpha: 0.12)
              : (tx.txType == 'cash_in'
                  ? Colors.green.withValues(alpha: 0.12)
                  : Colors.orange.withValues(alpha: 0.12)),
          child: Icon(
            tx.txType == 'topup'
                ? Icons.add_circle_outline
                : (tx.txType == 'cash_in'
                    ? Icons.arrow_downward
                    : Icons.arrow_upward),
            size: 18,
            color: tx.txType == 'topup'
                ? Colors.blue
                : (tx.txType == 'cash_in' ? Colors.green : Colors.orange),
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
          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
          tooltip: isAr ? 'حذف العملية' : 'Delete transaction',
          onPressed: () => _confirmAndDeleteTx(ctx, ref, tx, isAr),
        ),
      ),
    );
  }
}