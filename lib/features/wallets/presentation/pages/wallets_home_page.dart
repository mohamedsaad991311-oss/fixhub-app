import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';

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
  static const _pinnedKey = 'pinned_wallet_line_id';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _pinnedLineId;
  bool _showExhaustedOnly = false;

  String _fmt(double value) => NumberFormat('#,##0.##', 'en_US').format(value);

  @override
  void initState() {
    super.initState();
    _loadPinnedLine();
  }

  Future<void> _loadPinnedLine() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _pinnedLineId = prefs.getString(_pinnedKey));
    }
  }

  Future<void> _togglePin(String lineId) async {
    final prefs = await SharedPreferences.getInstance();
    final newId = _pinnedLineId == lineId ? null : lineId;
    if (newId == null) {
      await prefs.remove(_pinnedKey);
    } else {
      await prefs.setString(_pinnedKey, newId);
    }
    if (mounted) {
      setState(() => _pinnedLineId = newId);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

              final totalBalance = lines.fold<double>(
                0,
                (sum, line) => sum + line.currentBalance,
              );

              // تقسيم الخطوط: متاحة (فيها ليمت شهري) / منتهية (خلصت الليمت الشهري)
              final activeLines = lines
                  .where((line) => line.monthlyLimitRemaining > 0)
                  .toList();
              final exhaustedLines = lines
                  .where((line) => line.monthlyLimitRemaining <= 0)
                  .toList();

              // فك التثبيت تلقائياً لو الخط المثبّت خلص ليميته الشهري
              if (_pinnedLineId != null &&
                  exhaustedLines.any((l) => l.id == _pinnedLineId)) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _togglePin(_pinnedLineId!);
                });
              }

              final baseList =
                  _showExhaustedOnly ? exhaustedLines : activeLines;

              // تصفية حسب البحث
              final q = _searchQuery.trim().toLowerCase();
              final filteredLines = q.isEmpty
                  ? List<WalletLine>.from(baseList)
                  : baseList.where((line) {
                      final phone = line.phoneNumber.toLowerCase();
                      final provider = line.providerName.toLowerCase();
                      final display = (line.displayName ?? '').toLowerCase();
                      return phone.contains(q) ||
                          provider.contains(q) ||
                          display.contains(q);
                    }).toList();

              // وضع الخط المثبّت في أول القائمة دائماً
              if (!_showExhaustedOnly && _pinnedLineId != null) {
                filteredLines.sort((a, b) {
                  if (a.id == _pinnedLineId) return -1;
                  if (b.id == _pinnedLineId) return 1;
                  return 0;
                });
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(walletLinesProvider);
                  await ref.read(walletLinesProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  children: [
                    _TotalBalanceCard(
                      totalBalance: totalBalance,
                      linesCount: lines.length,
                      fmt: _fmt,
                    ),
                    const SizedBox(height: 12),
                    // شريط البحث
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                      decoration: InputDecoration(
                        hintText: 'ابحث برقم الخط، الاسم، أو الشركة...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                tooltip: 'مسح البحث',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // تبويب سريع: خطوط متاحة / منتهية الليمت
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: Text('متاحة (${activeLines.length})'),
                            selected: !_showExhaustedOnly,
                            onSelected: (_) =>
                                setState(() => _showExhaustedOnly = false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label:
                                Text('منتهية الليمت (${exhaustedLines.length})'),
                            selected: _showExhaustedOnly,
                            onSelected: (_) =>
                                setState(() => _showExhaustedOnly = true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (filteredLines.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          children: [
                            Icon(
                              _showExhaustedOnly
                                  ? Icons.check_circle_outline
                                  : Icons.search_off,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'مفيش خط مطابق لـ "$_searchQuery"'
                                  : _showExhaustedOnly
                                      ? 'مفيش خطوط خلصت ليميتها الشهري'
                                      : 'كل الخطوط خلصت الليمت الشهري',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...List.generate(filteredLines.length, (index) {
                        final line = filteredLines[index];
                        final isPinned = line.id == _pinnedLineId;
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: index == filteredLines.length - 1 ? 0 : 12,
                          ),
                          child: _WalletLineCard(
                            line: line,
                            isPinned: isPinned,
                            isExhausted: line.monthlyLimitRemaining <= 0,
                            onTogglePin: line.monthlyLimitRemaining > 0
                                ? () => _togglePin(line.id)
                                : null,
                            fmt: _fmt,
                            onEdit: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      AddEditLinePage(existingLine: line),
                                ),
                              );
                              ref.invalidate(walletLinesProvider);
                            },
                            onTx: (txType) async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => NewTransactionPage(
                                    line: line,
                                    initialType: txType,
                                  ),
                                ),
                              );
                              ref.invalidate(walletLinesProvider);
                            },
                          ),
                        );
                      }),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TotalBalanceCard extends StatelessWidget {
  final double totalBalance;
  final int linesCount;
  final String Function(double) fmt;

  const _TotalBalanceCard({
    required this.totalBalance,
    required this.linesCount,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            colorScheme.primary.withOpacity(0.82),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.account_balance_wallet,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الرصيد الإجمالي للمحافظ ($linesCount خطوط)',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${fmt(totalBalance)} ج.م',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletLineCard extends StatelessWidget {
  final WalletLine line;
  final bool isPinned;
  final bool isExhausted;
  final VoidCallback? onTogglePin;
  final String Function(double) fmt;
  final VoidCallback onEdit;
  final void Function(String txType) onTx;

  const _WalletLineCard({
    required this.line,
    required this.isPinned,
    required this.isExhausted,
    required this.onTogglePin,
    required this.fmt,
    required this.onEdit,
    required this.onTx,
  });

  @override
  Widget build(BuildContext context) {
    final title = (line.displayName != null && line.displayName!.isNotEmpty)
        ? '${line.providerName} - ${line.displayName}'
        : line.providerName;

    final balanceColor =
        line.currentBalance < 0 ? Colors.red.shade700 : Colors.teal.shade800;

    return Card(
      elevation: isPinned ? 2 : 0,
      color: isPinned ? Colors.amber.shade50 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isPinned
              ? Colors.amber.shade600
              : isExhausted
                  ? Colors.red.shade200
                  : Colors.grey.shade200,
          width: isPinned ? 1.5 : 1,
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
                      Row(
                        children: [
                          if (isPinned) ...[
                            Icon(
                              Icons.push_pin,
                              size: 16,
                              color: Colors.amber.shade900,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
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
                if (onTogglePin != null)
                  IconButton(
                    icon: Icon(
                      isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                      color: isPinned ? Colors.amber.shade800 : null,
                    ),
                    tooltip: isPinned ? 'إلغاء التثبيت' : 'تثبيت في الأعلى',
                    onPressed: onTogglePin,
                  ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'تعديل الإعدادات',
                  onPressed: onEdit,
                ),
              ],
            ),
            if (isExhausted) ...[
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'خلص الليمت الشهري — يتفتح تلقائياً أول الشهر',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.red.shade800,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: balanceColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: balanceColor.withOpacity(0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'رصيد المحفظة الحالي',
                    style: TextStyle(
                      fontSize: 13,
                      color: balanceColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${fmt(line.currentBalance)} ج.م',
                    style: TextStyle(
                      fontSize: 16,
                      color: balanceColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 22),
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