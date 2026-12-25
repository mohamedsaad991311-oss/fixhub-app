import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../providers/wallets_provider.dart';
import '../widgets/wallet_dialogs.dart';

class WalletsPage extends ConsumerWidget {
  const WalletsPage({super.key});

  String _txTypeLabel(String type) {
    switch (type) {
      case 'transfer_out':
        return 'تحويل صادر';
      case 'cash_in':
        return 'سحب عميل';
      case 'topup':
        return 'تغذية رصيد';
      default:
        return type;
    }
  }

  String _filterLabel(String filter) {
    switch (filter) {
      case 'all':
        return 'الكل';
      case 'vodafone_cash':
        return 'فودافون كاش';
      case 'orange_cash':
        return 'أورانج كاش';
      case 'etisalat_cash':
        return 'اتصالات كاش';
      case 'we_pay':
        return 'WE Pay';
      case 'instapay':
        return 'إنستا باي';
      case 'near_limit':
        return 'قريب الليمت';
      default:
        return filter;
    }
  }

  Future<void> _confirmAndDeleteTx(
    BuildContext ctx,
    WidgetRef ref,
    WalletTransactionItem tx,
  ) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (d) => AlertDialog(
        title: const Text('تأكيد حذف العملية'),
        content: Text(
          'هل أنت متأكد من حذف عملية "${_txTypeLabel(tx.txType)}" بمبلغ ${tx.amount.toStringAsFixed(0)} ج.م نهائياً؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('حذف نهائياً'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref.read(walletServiceProvider).deleteTransaction(tx.id);
    await ref.read(walletsProvider.notifier).load();

    if (ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(
          content: Text('تم حذف العملية بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(walletsProvider);
    final nt = ref.read(walletsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('المحافظ الإلكترونية وإنستا باي'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: nt.load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddWalletDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('إضافة خط / محفظة'),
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
                        'المحافظ',
                        '${st.totalWalletsBalance.toStringAsFixed(0)} ج.م',
                        Colors.red,
                      ),
                      _kpi(
                        'إنستا باي',
                        '${st.totalInstapayBalance.toStringAsFixed(0)} ج.م',
                        Colors.purple,
                      ),
                      _kpi(
                        'ربح العمولات',
                        '${st.todayCommissionProfit.toStringAsFixed(0)} ج.م',
                        Colors.green,
                      ),
                      _kpi(
                        'قريب الليمت',
                        '${st.nearLimitCount} خط',
                        Colors.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'بحث بالاسم أو الرقم...',
                      isDense: true,
                      border: OutlineInputBorder(),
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
                              padding: const EdgeInsets.only(left: 6),
                              child: ChoiceChip(
                                label: Text(_filterLabel(f)),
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
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'لا توجد محافظ أو خطوط مضافة بعد — اضغط "إضافة خط / محفظة" للبدء',
                          style: TextStyle(color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ...st.filteredAccounts
                        .map((a) => _card(context, ref, a, st.cashDrawer)),
                  const SizedBox(height: 16),
                  const Divider(),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'أحدث العمليات المسجلة',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (st.transactions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(
                        child: Text(
                          'لا توجد عمليات مسجلة بعد',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ...st.transactions.map((tx) => _txCard(context, ref, tx)),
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
  ) =>
      Card(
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
                    '${a.currentBalance.toStringAsFixed(0)} ج.م',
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
                'يومي: ${a.dailyOutUsed.toStringAsFixed(0)} / ${a.dailyOutLimit.toStringAsFixed(0)} (متبقي ${a.dailyOutRemaining.toStringAsFixed(0)})',
                style: const TextStyle(fontSize: 12),
              ),
              LinearProgressIndicator(
                value: a.dailyOutRatio,
                color: a.dailyOutRatio >= 0.8 ? Colors.orange : Colors.green,
              ),
              const SizedBox(height: 6),
              Text(
                'شهري: ${a.monthlyOutUsed.toStringAsFixed(0)} / ${a.monthlyOutLimit.toStringAsFixed(0)} (متبقي ${a.monthlyOutRemaining.toStringAsFixed(0)})',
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
                    label: const Text('تحويل / سحب'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => showReconcileDialog(ctx, ref, a),
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: const Text('تسوية'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'تعديل / حذف المحفظة',
                    onPressed: () => showEditWalletDialog(ctx, ref, a),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _txCard(BuildContext ctx, WidgetRef ref, WalletTransactionItem tx) =>
      Card(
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
            '${_txTypeLabel(tx.txType)} — ${tx.amount.toStringAsFixed(0)} ج.م',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          subtitle: Text(
            'عمولة: ${tx.shopCommission.toStringAsFixed(0)} ج.م • ${tx.createdAt.year}/${tx.createdAt.month}/${tx.createdAt.day}',
            style: const TextStyle(fontSize: 11),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
            tooltip: 'حذف العملية',
            onPressed: () => _confirmAndDeleteTx(ctx, ref, tx),
          ),
        ),
      );
}
