import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../data/models/wallet_line.dart';
import '../providers/wallet_provider.dart';
import 'add_edit_line_page.dart';
import 'new_transaction_page.dart';

class WalletsHomePage extends ConsumerStatefulWidget {
  const WalletsHomePage({super.key});

  @override
  ConsumerState<WalletsHomePage> createState() => _WalletsHomePageState();
}

class _WalletsHomePageState extends ConsumerState<WalletsHomePage> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  final Set<String> _pinnedIds = {};

  String _fmtBal(double value) =>
      NumberFormat('#,##0.00', 'en_US').format(value);

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _togglePin(String lineId) {
    setState(() {
      if (_pinnedIds.contains(lineId)) {
        _pinnedIds.remove(lineId);
      } else {
        _pinnedIds.add(lineId);
      }
    });
  }

  List<WalletLine> _filterAndSort(List<WalletLine> allLines) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = allLines.where((line) {
      if (q.isEmpty) return true;
      final name = (line.displayName ?? '').toLowerCase();
      final phone = line.phoneNumber.toLowerCase();
      final provider = line.providerName.toLowerCase();
      return name.contains(q) || phone.contains(q) || provider.contains(q);
    }).toList();

    filtered.sort((a, b) {
      final aPinned = _pinnedIds.contains(a.id);
      final bPinned = _pinnedIds.contains(b.id);
      if (aPinned && !bPinned) return -1;
      if (!aPinned && bPinned) return 1;
      return (a.displayName ?? a.providerName)
          .compareTo(b.displayName ?? b.providerName);
    });

    return filtered;
  }

  Future<void> _openEdit(WalletLine line) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddEditLinePage(line: line)),
    );
    ref.invalidate(walletLinesProvider);
  }

  Future<void> _openTopUpDialog(WalletLine line) async {
    final amountCtrl = TextEditingController();
    String selectedSource = 'المندوب';

    final sources = [
      'المندوب',
      'الكارت الأصفر (فوري)',
      'فودافون كاش (سحب)',
    ];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(
              'زيادة رصيد: ${(line.displayName?.isNotEmpty ?? false) ? line.displayName : line.providerName}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'المبلغ المضاف (ج.م)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'مصدر الرصيد:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                ...sources.map(
                  (src) => RadioListTile<String>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(src, style: const TextStyle(fontSize: 14)),
                    value: src,
                    groupValue: selectedSource,
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() => selectedSource = v);
                      }
                    },
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('متابعة الشحن'),
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NewTransactionPage(
          initialLine: line,
          initialTxType: 'deposit',
        ),
      ),
    );
    ref.invalidate(walletLinesProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم فتح شحن المكنة (المصدر: $selectedSource)'),
        ),
      );
    }
  }

  Future<void> _confirmAndDelete(WalletLine line) async {
    final name = (line.displayName != null && line.displayName!.isNotEmpty)
        ? line.displayName!
        : line.providerName;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد حذف المكنة'),
          content: Text('هل أنت متأكد من حذف "$name" نهائياً؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(walletRepositoryProvider).deleteLine(line.id);
      _pinnedIds.remove(line.id);
      ref.invalidate(walletLinesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف المكنة بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حذف المكنة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final linesAsync = ref.watch(walletLinesProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7F9),
        appBar: AppBar(
          title: const Text('الماكينات'),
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
          label: const Text('إضافة مكنة'),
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
                      'حصل خطأ في تحميل الماكينات:\n$err',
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
            data: (allLines) {
              final lines = _filterAndSort(allLines);

              return Column(
                children: [
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'ابحث باسم المكنة...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: const Color(0xFFF3F4F6),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: lines.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.point_of_sale_outlined,
                                    size: 56,
                                    color: Colors.grey.shade500,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _searchQuery.isNotEmpty
                                        ? 'لا توجد ماكينات مطابقة للبحث'
                                        : 'مفيش ماكينات مضافة لسه',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () async {
                              ref.invalidate(walletLinesProvider);
                              await ref.read(walletLinesProvider.future);
                            },
                            child: ListView.separated(
                              padding:
                                  const EdgeInsets.fromLTRB(12, 10, 12, 90),
                              itemCount: lines.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 6),
                              itemBuilder: (context, index) {
                                final line = lines[index];
                                final name = (line.displayName != null &&
                                        line.displayName!.isNotEmpty)
                                    ? line.displayName!
                                    : line.providerName;
                                final isPinned = _pinnedIds.contains(line.id);
                                final hasBalance = line.currentBalance > 0;

                                return Card(
                                  elevation: 0,
                                  color: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(
                                      color: isPinned
                                          ? Colors.amber.shade600
                                          : Colors.grey.shade200,
                                      width: isPinned ? 1.5 : 1,
                                    ),
                                  ),
                                  child: ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    leading: IconButton(
                                      icon: Icon(
                                        isPinned
                                            ? Icons.push_pin
                                            : Icons.push_pin_outlined,
                                        size: 20,
                                        color: isPinned
                                            ? Colors.amber.shade800
                                            : Colors.grey,
                                      ),
                                      tooltip: isPinned
                                          ? 'إلغاء التثبيت'
                                          : 'تثبيت المكنة',
                                      onPressed: () => _togglePin(line.id),
                                    ),
                                    title: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    subtitle: Text(
                                      'الرصيد: ${_fmtBal(line.currentBalance)} ج.م',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: hasBalance
                                            ? Colors.green.shade800
                                            : Colors.red.shade800,
                                      ),
                                    ),
                                    trailing: Wrap(
                                      spacing: 2,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        FilledButton.tonalIcon(
                                          style: FilledButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            minimumSize: Size.zero,
                                          ),
                                          onPressed: () =>
                                              _openTopUpDialog(line),
                                          icon: const Icon(
                                            Icons.add_card_outlined,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'شحن',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 20,
                                          ),
                                          tooltip: 'تعديل المكنة',
                                          onPressed: () => _openEdit(line),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                            size: 20,
                                          ),
                                          tooltip: 'حذف المكنة',
                                          onPressed: () =>
                                              _confirmAndDelete(line),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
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
}
