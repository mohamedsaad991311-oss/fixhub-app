import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../data/models/wallet_line.dart';
import '../providers/wallet_provider.dart';
import 'add_edit_line_page.dart';
import 'new_transaction_page.dart';

enum WalletViewMode { largeCards, compactGrid, fastList }

class WalletsHomePage extends ConsumerStatefulWidget {
  const WalletsHomePage({super.key});

  @override
  ConsumerState<WalletsHomePage> createState() => _WalletsHomePageState();
}

class _WalletsHomePageState extends ConsumerState<WalletsHomePage> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  final Set<String> _pinnedIds = {};
  final Set<String> _manuallyArchivedIds = {};
  WalletViewMode _viewMode = WalletViewMode.largeCards;
  bool _showArchivedTab = false;

  String _fmt(double value) => NumberFormat('#,##0', 'en_US').format(value);
  String _fmtBal(double value) =>
      NumberFormat('#,##0.00', 'en_US').format(value);

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _isArchived(WalletLine line) {
    return line.monthlyLimitRemaining <= 0 ||
        _manuallyArchivedIds.contains(line.id);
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

  void _toggleArchive(WalletLine line) {
    setState(() {
      if (_manuallyArchivedIds.contains(line.id)) {
        _manuallyArchivedIds.remove(line.id);
      } else {
        _manuallyArchivedIds.add(line.id);
        _pinnedIds.remove(line.id);
      }
    });
  }

  void _cycleViewMode() {
    setState(() {
      switch (_viewMode) {
        case WalletViewMode.largeCards:
          _viewMode = WalletViewMode.compactGrid;
          break;
        case WalletViewMode.compactGrid:
          _viewMode = WalletViewMode.fastList;
          break;
        case WalletViewMode.fastList:
          _viewMode = WalletViewMode.largeCards;
          break;
      }
    });
  }

  IconData _viewModeIcon() {
    switch (_viewMode) {
      case WalletViewMode.largeCards:
        return Icons.view_agenda_outlined;
      case WalletViewMode.compactGrid:
        return Icons.grid_view_rounded;
      case WalletViewMode.fastList:
        return Icons.view_list_rounded;
    }
  }

  String _viewModeTooltip() {
    switch (_viewMode) {
      case WalletViewMode.largeCards:
        return 'تبديل العرض (حالي: كروت كبيرة)';
      case WalletViewMode.compactGrid:
        return 'تبديل العرض (حالي: كروت مصغرة)';
      case WalletViewMode.fastList:
        return 'تبديل العرض (حالي: قائمة سريعة)';
    }
  }

  List<WalletLine> _filterAndSort(List<WalletLine> allLines) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = allLines.where((line) {
      final archived = _isArchived(line);
      if (archived != _showArchivedTab) return false;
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
      return a.providerName.compareTo(b.providerName);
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

  Future<void> _openTx(WalletLine line, String txType) async {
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
  }

  Future<void> _confirmAndDelete(WalletLine line) async {
    final name = (line.displayName != null && line.displayName!.isNotEmpty)
        ? '${line.providerName} - ${line.displayName}'
        : line.providerName;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد حذف المحفظة'),
          content: Text(
            'هل أنت متأكد من حذف "$name" (${line.phoneNumber}) نهائياً؟\nسيتم حذف سجل العمليات المرتبط بها أيضاً.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف نهائياً'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(walletRepositoryProvider).deleteLine(line.id);
      _pinnedIds.remove(line.id);
      _manuallyArchivedIds.remove(line.id);
      ref.invalidate(walletLinesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف المحفظة بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حذف المحفظة: $e'),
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
          title: const Text('محافظ تكة الإلكترونية'),
          centerTitle: false,
          actions: [
            IconButton(
              icon: Icon(_viewModeIcon()),
              tooltip: _viewModeTooltip(),
              onPressed: _cycleViewMode,
            ),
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
            data: (allLines) {
              final activeCount = allLines.where((l) => !_isArchived(l)).length;
              final archivedCount =
                  allLines.where((l) => _isArchived(l)).length;
              final lines = _filterAndSort(allLines);

              return Column(
                children: [
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          decoration: InputDecoration(
                            hintText: 'ابحث بالاسم أو رقم الخط أو الشركة...',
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
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: Center(
                                  child: Text('النشطة ($activeCount)'),
                                ),
                                selected: !_showArchivedTab,
                                onSelected: (_) =>
                                    setState(() => _showArchivedTab = false),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ChoiceChip(
                                label: Center(
                                  child: Text('مؤرشفة ($archivedCount)'),
                                ),
                                selected: _showArchivedTab,
                                onSelected: (_) =>
                                    setState(() => _showArchivedTab = true),
                              ),
                            ),
                          ],
                        ),
                      ],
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
                                    _showArchivedTab
                                        ? Icons.archive_outlined
                                        : Icons.account_balance_wallet_outlined,
                                    size: 56,
                                    color: Colors.grey.shade500,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _searchQuery.isNotEmpty
                                        ? 'لا توجد نتائج مطابقة للبحث'
                                        : (_showArchivedTab
                                            ? 'لا توجد محافظ مؤرشفة حالياً'
                                            : 'مفيش خطوط محافظ مضافة لسه'),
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
                            child: _buildLinesView(lines),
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

  Widget _buildLinesView(List<WalletLine> lines) {
    switch (_viewMode) {
      case WalletViewMode.largeCards:
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
          itemCount: lines.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final line = lines[index];
            return _WalletLineCard(
              line: line,
              fmt: _fmt,
              fmtBal: _fmtBal,
              isPinned: _pinnedIds.contains(line.id),
              isArchived: _isArchived(line),
              onTogglePin: () => _togglePin(line.id),
              onToggleArchive: () => _toggleArchive(line),
              onEdit: () => _openEdit(line),
              onDelete: () => _confirmAndDelete(line),
              onTx: (txType) => _openTx(line, txType),
            );
          },
        );
      case WalletViewMode.compactGrid:
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.85,
          ),
          itemCount: lines.length,
          itemBuilder: (context, index) {
            final line = lines[index];
            return _CompactWalletTile(
              line: line,
              fmt: _fmt,
              fmtBal: _fmtBal,
              isPinned: _pinnedIds.contains(line.id),
              onTogglePin: () => _togglePin(line.id),
              onEdit: () => _openEdit(line),
              onDelete: () => _confirmAndDelete(line),
              onTx: (txType) => _openTx(line, txType),
            );
          },
        );
      case WalletViewMode.fastList:
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
          itemCount: lines.length,
          separatorBuilder: (_, __) => const SizedBox(height: 6),
          itemBuilder: (context, index) {
            final line = lines[index];
            return _FastWalletRow(
              line: line,
              fmtBal: _fmtBal,
              isPinned: _pinnedIds.contains(line.id),
              isArchived: _isArchived(line),
              onTogglePin: () => _togglePin(line.id),
              onToggleArchive: () => _toggleArchive(line),
              onEdit: () => _openEdit(line),
              onDelete: () => _confirmAndDelete(line),
              onTx: (txType) => _openTx(line, txType),
            );
          },
        );
    }
  }
}

class _WalletLineCard extends StatelessWidget {
  final WalletLine line;
  final String Function(double) fmt;
  final String Function(double) fmtBal;
  final bool isPinned;
  final bool isArchived;
  final VoidCallback onTogglePin;
  final VoidCallback onToggleArchive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(String txType) onTx;

  const _WalletLineCard({
    required this.line,
    required this.fmt,
    required this.fmtBal,
    required this.isPinned,
    required this.isArchived,
    required this.onTogglePin,
    required this.onToggleArchive,
    required this.onEdit,
    required this.onDelete,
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
        side: BorderSide(
          color: isPinned ? Colors.amber.shade600 : Colors.grey.shade200,
          width: isPinned ? 1.6 : 1,
        ),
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
                  icon: Icon(
                    isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                    color: isPinned ? Colors.amber.shade800 : Colors.grey,
                  ),
                  tooltip: isPinned ? 'إلغاء التثبيت' : 'تثبيت في الأعلى',
                  onPressed: onTogglePin,
                ),
                IconButton(
                  icon: Icon(
                    isArchived ? Icons.unarchive_outlined : Icons.archive_outlined,
                    color: Colors.blueGrey,
                  ),
                  tooltip: isArchived ? 'إرجاع للنشطة' : 'أرشفة مؤقتة',
                  onPressed: onToggleArchive,
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'تعديل الاسم والرقم والإعدادات',
                  onPressed: onEdit,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  tooltip: 'حذف المحفظة',
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 10),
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

class _CompactWalletTile extends StatelessWidget {
  final WalletLine line;
  final String Function(double) fmt;
  final String Function(double) fmtBal;
  final bool isPinned;
  final VoidCallback onTogglePin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(String txType) onTx;

  const _CompactWalletTile({
    required this.line,
    required this.fmt,
    required this.fmtBal,
    required this.isPinned,
    required this.onTogglePin,
    required this.onEdit,
    required this.onDelete,
    required this.onTx,
  });

  @override
  Widget build(BuildContext context) {
    final name = (line.displayName != null && line.displayName!.isNotEmpty)
        ? line.displayName!
        : line.providerName;
    final hasBalance = line.currentBalance > 0;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isPinned ? Colors.amber.shade600 : Colors.grey.shade200,
          width: isPinned ? 1.6 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                InkWell(
                  onTap: onTogglePin,
                  child: Icon(
                    isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                    size: 16,
                    color: isPinned ? Colors.amber.shade800 : Colors.grey,
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: onEdit,
                  child: const Icon(Icons.edit_outlined, size: 16),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: onDelete,
                  child: const Icon(
                    Icons.delete_outline,
                    size: 16,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            Text(
              line.phoneNumber,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            Text(
              '${fmtBal(line.currentBalance)} ج.م',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: hasBalance ? Colors.green.shade800 : Colors.red.shade800,
              ),
            ),
            Text(
              'يومي: ${fmt(line.dailyLimitRemaining)} | شهري: ${fmt(line.monthlyLimitRemaining)}',
              style: const TextStyle(fontSize: 10),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      minimumSize: Size.zero,
                    ),
                    onPressed: () => onTx('withdraw'),
                    child: const Text('سحب', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      minimumSize: Size.zero,
                    ),
                    onPressed: () => onTx('deposit'),
                    child: const Text('إيداع', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FastWalletRow extends StatelessWidget {
  final WalletLine line;
  final String Function(double) fmtBal;
  final bool isPinned;
  final bool isArchived;
  final VoidCallback onTogglePin;
  final VoidCallback onToggleArchive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(String txType) onTx;

  const _FastWalletRow({
    required this.line,
    required this.fmtBal,
    required this.isPinned,
    required this.isArchived,
    required this.onTogglePin,
    required this.onToggleArchive,
    required this.onEdit,
    required this.onDelete,
    required this.onTx,
  });

  @override
  Widget build(BuildContext context) {
    final name = (line.displayName != null && line.displayName!.isNotEmpty)
        ? line.displayName!
        : line.providerName;
    final hasBalance = line.currentBalance > 0;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isPinned ? Colors.amber.shade600 : Colors.grey.shade200,
        ),
      ),
      child: ListTile(
        dense: true,
        leading: IconButton(
          icon: Icon(
            isPinned ? Icons.push_pin : Icons.push_pin_outlined,
            size: 20,
            color: isPinned ? Colors.amber.shade800 : Colors.grey,
          ),
          onPressed: onTogglePin,
        ),
        title: Text(
          '$name (${line.phoneNumber})',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        subtitle: Text(
          'الرصيد: ${fmtBal(line.currentBalance)} ج.م',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: hasBalance ? Colors.green.shade800 : Colors.red.shade800,
          ),
        ),
        trailing: Wrap(
          spacing: 0,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_downward, color: Colors.teal, size: 20),
              tooltip: 'سحب',
              onPressed: () => onTx('withdraw'),
            ),
            IconButton(
              icon: const Icon(Icons.arrow_upward, color: Colors.indigo, size: 20),
              tooltip: 'إيداع',
              onPressed: () => onTx('deposit'),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 20),
              tooltip: 'خيارات إضافية',
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'archive') {
                  onToggleArchive();
                } else if (value == 'delete') {
                  onDelete();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('تعديل'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'archive',
                  child: Row(
                    children: [
                      Icon(
                        isArchived
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(isArchived ? 'إرجاع للنشطة' : 'أرشفة مؤقتة'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Colors.red, size: 18),
                      SizedBox(width: 8),
                      Text('حذف', style: TextStyle(color: Colors.red)),
                    ],
                  ),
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