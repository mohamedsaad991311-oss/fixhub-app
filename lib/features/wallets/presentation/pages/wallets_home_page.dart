import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../data/models/wallet_line.dart';
import '../providers/wallet_provider.dart';
import 'add_edit_line_page.dart';
import 'new_transaction_page.dart';

class WalletsHomePage extends ConsumerWidget {
  const WalletsHomePage({super.key});

  String _fmt(double value) => NumberFormat('#,##0', 'en_US').format(value);
  String _fmtBal(double value) =>
      NumberFormat('#,##0.00', 'en_US').format(value);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linesAsync = ref.watch(walletLinesProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7F9),
        appBar: AppBar(
          title: const Text('محافظ تكة الإلكترونية'),
          centerTitle: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث',
              onPressed: () => ref.invalidate(walletLinesProvider),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddEditLinePage()),
            );
            ref.invalidate(walletLinesProvider);
          },
          icon: const Icon(Icons.add),
          label: const Text('إضافة خط'),
        ),
        body: SafeArea(
          child: linesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'حصل خطأ في تحميل الخطوط:\n$err',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => ref.invalidate(walletLinesProvider),
                      icon: const Icon(Icons.refresh),
                      label: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            ),
            data: (lines) {
              if (lines.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 64,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'مفيش خطوط محافظ مضافة لسه',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text('اضغط على زر "إضافة خط" للبدء'),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(walletLinesProvider);
                  await ref.read(walletLinesProvider.future);
                },
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: lines.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final line = lines[index];
                    return _WalletLineCard(
                      line: line,
                      fmt: _fmt,
                      fmtBal: _fmtBal,
                      onEdit: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddEditLinePage(line: line),
                          ),
                        );
                        ref.invalidate(walletLinesProvider);
                      },
                      onTx: (txType) async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NewTransactionPage(
                              initialLine: line,
                              initialTxType: txType,
                            ),
                          ),
                        );
                        ref.invalidate(walletLinesProvider);
                      },
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WalletLineCard extends StatelessWidget {
  final WalletLine line;
  final String Function(double) fmt;
  final String Function(double) fmtBal;
  final VoidCallback onEdit;
  final void Function(String txType) onTx;

  const _WalletLineCard({
    required this.line,
    required this.fmt,
    required this.fmtBal,
    required this.onEdit,
    required this.onTx,
  });

  @override
  Widget build(BuildContext context) {
    final title = (line.displayName != null && line.displayName!.isNotEmpty)
        ? '${line.providerName} - ${line.displayName}'
        : line.providerName;
    final hasBalance = line.currentBalance > 0;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${line.phoneNumber}  •  عمولة ${line.commissionRate}%',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'تعديل الإعدادات',
                  onPressed: onEdit,
                ),
              ],
            ),
            const SizedBox(height: 10),
            // شارة عرض الرصيد الحالي للمحفظة
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: hasBalance
                    ? Colors.green.withValues(alpha: 0.08)
                    : Colors.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasBalance
                      ? Colors.green.withValues(alpha: 0.3)
                      : Colors.red.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet,
                        size: 18,
                        color: hasBalance
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'الرصيد الحالي:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${fmtBal(line.currentBalance)} ج.م',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: hasBalance
                          ? Colors.green.shade800
                          : Colors.red.shade800,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 20),
            _LimitBar(
              label: 'الليمت اليومي المتاح',
              remainingText:
                  '${fmt(line.dailyLimitRemaining)} / ${fmt(line.dailyLimitMax)} ج',
              progress: line.dailyProgress,
              color: line.dailyProgress < 0.2 ? Colors.red : Colors.teal,
            ),
            const SizedBox(height: 10),
            _LimitBar(
              label: 'الليمت الشهري المتاح',
              remainingText:
                  '${fmt(line.monthlyLimitRemaining)} / ${fmt(line.monthlyLimitMax)} ج',
              progress: line.monthlyProgress,
              color: line.monthlyProgress < 0.2 ? Colors.orange : Colors.indigo,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => onTx('withdraw'),
                  icon: const Icon(Icons.arrow_downward, size: 18),
                  label: const Text('سحب'),
                ),
                OutlinedButton.icon(
                  onPressed: () => onTx('deposit'),
                  icon: const Icon(Icons.arrow_upward, size: 18),
                  label: const Text('إيداع'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LimitBar extends StatelessWidget {
  final String label;
  final String remainingText;
  final double progress;
  final Color color;

  const _LimitBar({
    required this.label,
    required this.remainingText,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            Text(
              remainingText,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
