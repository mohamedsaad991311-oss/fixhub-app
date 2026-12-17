import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/wallet_models.dart';
import '../providers/wallets_provider.dart';
import '../widgets/wallet_dialogs.dart';
class WalletsPage extends ConsumerWidget {
  const WalletsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(walletsProvider);
    final nt = ref.read(walletsProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('المحافظ والإنستا باي'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: nt.load)]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => showAddWalletDialog(context, ref), icon: const Icon(Icons.add), label: const Text('إضافة خط')),
      body: st.isLoading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(onRefresh: nt.load, child: ListView(padding: const EdgeInsets.all(12), children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          _kpi('المحافظ', '${st.totalWalletsBalance.toStringAsFixed(0)} ج.م', Colors.red),
          _kpi('إنستا باي', '${st.totalInstapayBalance.toStringAsFixed(0)} ج.م', Colors.purple),
          _kpi('ربح العمولات', '${st.todayCommissionProfit.toStringAsFixed(0)} ج.م', Colors.green),
          _kpi('قريب الليمت', '${st.nearLimitCount} خط', Colors.orange),
        ]),
        const SizedBox(height: 10),
        TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'بحث بالاسم أو الرقم...', isDense: true, border: OutlineInputBorder()), onChanged: nt.setQuery),
        const SizedBox(height: 8),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: ['all','vodafone_cash','orange_cash','etisalat_cash','we_pay','instapay','near_limit'].map((f) => Padding(padding: const EdgeInsets.only(left: 6), child: ChoiceChip(label: Text(f), selected: st.filter == f, onSelected: (_) => nt.setFilter(f)))).toList())),
        const SizedBox(height: 10),
        ...st.filteredAccounts.map((a) => _card(context, ref, a, st.cashDrawer)),
      ])),
    );
  }
  Widget _kpi(String t, String v, MaterialColor c) => Container(width: 160, padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: TextStyle(fontSize: 12, color: c.shade800)), Text(v, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: c.shade900))]));
  Widget _card(BuildContext ctx, WidgetRef ref, WalletAccount a, WalletAccount? cash) => Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Expanded(child: Text('${a.name} ${a.accountNumber ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))), Text('${a.currentBalance.toStringAsFixed(0)} ج.م', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal))]),
    const SizedBox(height: 6),
    Text('يومي: ${a.dailyOutUsed.toStringAsFixed(0)} / ${a.dailyOutLimit.toStringAsFixed(0)} (متبقي ${a.dailyOutRemaining.toStringAsFixed(0)})', style: const TextStyle(fontSize: 12)),
    LinearProgressIndicator(value: a.dailyOutRatio, color: a.dailyOutRatio >= 0.8 ? Colors.orange : Colors.green),
    const SizedBox(height: 6),
    Text('شهري: ${a.monthlyOutUsed.toStringAsFixed(0)} / ${a.monthlyOutLimit.toStringAsFixed(0)} (متبقي ${a.monthlyOutRemaining.toStringAsFixed(0)})', style: const TextStyle(fontSize: 12)),
    LinearProgressIndicator(value: a.monthlyOutRatio, color: a.monthlyOutRatio >= 0.8 ? Colors.red : Colors.blue),
    const SizedBox(height: 8),
    Row(children: [FilledButton.icon(onPressed: () => showWalletTxSheet(ctx, ref, a, cash), icon: const Icon(Icons.swap_horiz, size: 18), label: const Text('تحويل / سحب')), const SizedBox(width: 8), OutlinedButton.icon(onPressed: () => showReconcileDialog(ctx, ref, a), icon: const Icon(Icons.fact_check_outlined, size: 18), label: const Text('تسوية')), IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'تعديل الاسم والرقم', onPressed: () => showEditWalletDialog(ctx, ref, a))]),
  ])));
}