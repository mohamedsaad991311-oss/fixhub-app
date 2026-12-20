// lib/features/staff/presentation/pages/staff_detail_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../auth/data/models/app_user.dart' show UserRole, UserRoleX;
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/staff_member.dart';
import '../providers/staff_detail_provider.dart';
import '../widgets/role_badge.dart';

class StaffDetailPage extends ConsumerStatefulWidget {
  const StaffDetailPage({super.key, required this.staffId});

  final String staffId;

  @override
  ConsumerState<StaffDetailPage> createState() => _StaffDetailPageState();
}

class _StaffDetailPageState extends ConsumerState<StaffDetailPage> {
  var _txList = <dynamic>[];
  bool _txLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _txLoading = true);
    try {
      final rows = await Supabase.instance.client
          .from('staff_transactions')
          .select()
          .eq('staff_id', widget.staffId)
          .order('tx_date', ascending: false)
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _txList = rows as List;
          _txLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _txLoading = false);
    }
  }

  Future<void> _addTransaction(
    StaffMember member, {
    required String txType,
    required String title,
    double? defaultAmount,
    bool showQuantity = false,
  }) async {
    final amountCtrl = TextEditingController(
      text: (defaultAmount != null && defaultAmount > 0)
          ? defaultAmount.toStringAsFixed(0)
          : '',
    );
    final qtyCtrl = TextEditingController(text: '1');
    final noteCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$title â€” ${member.displayName()}'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showQuantity) ...[
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Ø§Ù„Ø¹Ø¯Ø¯ (Ø£ÙŠØ§Ù… / Ù‚Ø·Ø¹)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: showQuantity
                      ? 'Ø³Ø¹Ø± Ø§Ù„ÙˆØ­Ø¯Ø© Ø§Ù„ÙˆØ§Ø­Ø¯Ø© (Ø¬.Ù…)'
                      : 'Ø§Ù„Ù…Ø¨Ù„Øº (Ø¬.Ù…)',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ù…Ù„Ø§Ø­Ø¸Ø© / Ø¨ÙŠØ§Ù† (Ø§Ø®ØªÙŠØ§Ø±ÙŠ)',
                  hintText:
                      'Ù…Ø«Ø§Ù„: Ø³Ù„ÙØ©ØŒ ÙŠÙˆÙ…ÙŠØ© Ø§Ù„Ø«Ù„Ø§Ø«Ø§Ø¡ØŒ Ø¬Ù‡Ø§Ø² Ø¢ÙŠÙÙˆÙ† 13...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Ø¥Ù„ØºØ§Ø¡'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ø­ÙØ¸ Ø§Ù„Ø­Ø±ÙƒØ©'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    final unitAmount = double.tryParse(amountCtrl.text.trim()) ?? 0;
    final qty =
        showQuantity ? (double.tryParse(qtyCtrl.text.trim()) ?? 1) : 1.0;
    final totalAmount = unitAmount * qty;
    if (totalAmount <= 0) return;

    final tenantId = await ref.read(authServiceProvider).getUserTenantId();
    if (tenantId == null) return;

    await Supabase.instance.client.from('staff_transactions').insert({
      'tenant_id': tenantId,
      'staff_id': member.id,
      'tx_type': txType,
      'amount': totalAmount,
      'quantity': qty,
      'note': noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
      'tx_date': DateTime.now().toIso8601String().split('T').first,
    });

    await _loadTransactions();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'ØªÙ… ØªØ³Ø¬ÙŠÙ„ $title (${totalAmount.toStringAsFixed(0)} Ø¬) âœ…'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    }
  }

  Future<void> _deleteTransaction(String txId) async {
    await Supabase.instance.client
        .from('staff_transactions')
        .delete()
        .eq('id', txId);
    await _loadTransactions();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = ref.watch(staffDetailProvider(widget.staffId));
    final currentUser = ref.watch(authProvider).valueOrNull?.user;
    final isOwner = currentUser?.role == UserRole.owner;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Text(
          state.member?.displayName() ?? 'ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ù…ÙˆØ¸Ù',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (state.member != null)
            IconButton(
              tooltip: 'ØªØ¹Ø¯ÙŠÙ„',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                await context.push(
                  RouteNames.staffEdit,
                  extra: state.member,
                );
                if (mounted) {
                  ref
                      .read(staffDetailProvider(widget.staffId).notifier)
                      .refresh();
                }
              },
            ),
          IconButton(
            tooltip: 'ØªØ­Ø¯ÙŠØ«',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(staffDetailProvider(widget.staffId).notifier).refresh();
              _loadTransactions();
            },
          ),
        ],
      ),
      body: _buildBody(context, ref, state, isOwner),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    StaffDetailState state,
    bool isOwner,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.hasError && !state.hasMember) {
      final scheme = Theme.of(context).colorScheme;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.spaceLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: scheme.error),
              const SizedBox(height: AppSizes.spaceMd),
              Text(
                state.errorMessage ?? 'Ø®Ø·Ø£',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: scheme.onSurface),
              ),
              const SizedBox(height: AppSizes.spaceLg),
              FilledButton.icon(
                onPressed: () => ref
                    .read(staffDetailProvider(widget.staffId).notifier)
                    .load(),
                icon: const Icon(Icons.refresh),
                label: const Text('Ø­Ø§ÙˆÙ„ ØªØ§Ù†ÙŠ'),
              ),
            ],
          ),
        ),
      );
    }

    final member = state.member;
    if (member == null) {
      return const Center(child: Text('Ù„Ø§ ØªÙˆØ¬Ø¯ Ø¨ÙŠØ§Ù†Ø§Øª'));
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(staffDetailProvider(widget.staffId).notifier).refresh();
        await _loadTransactions();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeroCard(member: member),
            const SizedBox(height: AppSizes.spaceMd),

            // â•â•â• Ø¯ÙØªØ± Ø§Ù„Ø­Ø³Ø§Ø¨Ø§Øª ÙˆØ§Ù„Ø±ÙˆØ§ØªØ¨ Ø§Ù„Ø®Ù…Ø³Ø© â•â•â•
            _buildPayrollLedgerCard(context, member),

            const SizedBox(height: AppSizes.spaceSmMd),

            // â•â•â• Ù…Ø¹Ù„ÙˆÙ…Ø§Øª Ø§Ù„ÙˆØ¸ÙŠÙØ© ÙˆÙ†Ø¸Ø§Ù… Ø§Ù„Ø±Ø§ØªØ¨ â•â•â•
            _Section(
              icon: Icons.work_outline,
              title: 'Ù…Ø¹Ù„ÙˆÙ…Ø§Øª Ø§Ù„ÙˆØ¸ÙŠÙØ© ÙˆÙ†Ø¸Ø§Ù… Ø§Ù„Ø±Ø§ØªØ¨',
              rows: [
                _Row(label: 'Ø§Ù„Ø¯ÙˆØ±', value: member.role.labelAr),
                _Row(
                  label: 'Ù†Ø¸Ø§Ù… Ø§Ù„Ù…Ø­Ø§Ø³Ø¨Ø©',
                  value: member.salaryType.labelAr,
                ),
                if (member.effectiveRate > 0)
                  _Row(
                    label: 'Ù‚ÙŠÙ…Ø© Ø§Ù„Ø£Ø¬Ø±',
                    value: CurrencyFormatter.format(member.effectiveRate),
                  ),
                if (member.hireDate != null)
                  _Row(
                    label: 'ØªØ§Ø±ÙŠØ® Ø§Ù„ØªØ¹ÙŠÙŠÙ†',
                    value: _fmtDate(member.hireDate!),
                  ),
                _Row(
                  label: 'Ø§Ù„Ø­Ø§Ù„Ø©',
                  value: member.isActive ? 'Ù†Ø´Ø·' : 'Ù…Ø¹Ø·Ù‘Ù„',
                ),
                _Row(
                  label: 'Ø§Ù„Ø­Ø³Ø§Ø¨',
                  value: member.hasAccount
                      ? 'Ù…Ø±ØªØ¨Ø· Ø¨Ø­Ø³Ø§Ø¨ âœ“'
                      : 'Ø¨Ø¯ÙˆÙ† Ø­Ø³Ø§Ø¨',
                ),
              ],
            ),

            const SizedBox(height: AppSizes.spaceSmMd),

            // â•â•â• Ù…Ø¹Ù„ÙˆÙ…Ø§Øª Ø§Ù„ØªÙˆØ§ØµÙ„ â•â•â•
            if (member.phone != null || member.email != null) ...[
              _Section(
                icon: Icons.contact_phone_outlined,
                title: 'Ù…Ø¹Ù„ÙˆÙ…Ø§Øª Ø§Ù„ØªÙˆØ§ØµÙ„',
                rows: [
                  if (member.phone != null)
                    _Row(
                      label: 'Ø§Ù„ØªÙ„ÙŠÙÙˆÙ†',
                      value: member.phone!,
                      ltr: true,
                    ),
                  if (member.email != null)
                    _Row(
                      label: 'Ø§Ù„Ø¥ÙŠÙ…ÙŠÙ„',
                      value: member.email!,
                      ltr: true,
                    ),
                ],
              ),
              const SizedBox(height: AppSizes.spaceSmMd),
            ],

            // â•â•â• Ø§Ù„ØµÙ„Ø§Ø­ÙŠØ§Øª â•â•â•
            _PermissionsSection(
              member: member,
              isOwner: isOwner,
              onEditTap: () async {
                await context.push(RouteNames.staffEdit, extra: member);
                if (mounted) {
                  ref
                      .read(staffDetailProvider(widget.staffId).notifier)
                      .refresh();
                }
              },
            ),

            if (member.notes != null && member.notes!.isNotEmpty) ...[
              const SizedBox(height: AppSizes.spaceSmMd),
              _Section(
                icon: Icons.notes_outlined,
                title: 'Ù…Ù„Ø§Ø­Ø¸Ø§Øª',
                rows: [
                  _Row(label: 'Ù…Ù„Ø§Ø­Ø¸Ø§Øª', value: member.notes!),
                ],
              ),
            ],

            const SizedBox(height: AppSizes.spaceLg),
          ],
        ),
      ),
    );
  }

  Widget _buildPayrollLedgerCard(BuildContext context, StaffMember member) {
    final scheme = Theme.of(context).colorScheme;

    double earned = 0; // Ù…Ø³ØªØ­Ù‚Ø§Øª (ÙŠÙˆÙ…ÙŠØ§ØªØŒ Ù‚Ø·Ø¹ØŒ Ø­ÙˆØ§ÙØ²)
    double deducted =
        0; // Ù…Ø³Ø­ÙˆØ¨Ø§Øª (Ø³Ù„ÙØŒ Ø³Ø­Ø¨ Ø®Ø²Ù†Ø©ØŒ Ø¹Ø¬Ø²ØŒ Ø®ØµÙˆÙ…Ø§ØªØŒ ØµØ±Ù Ø±Ø§ØªØ¨)

    if (member.salaryType == SalaryType.monthly ||
        member.salaryType == SalaryType.weekly) {
      earned += member.effectiveRate;
    }

    for (final tx in _txList) {
      final type = tx['tx_type'] as String? ?? '';
      final amt = (tx['amount'] as num?)?.toDouble() ?? 0;
      if (type == 'daily_wage' || type == 'piece_work' || type == 'bonus') {
        earned += amt;
      } else {
        deducted += amt;
      }
    }

    final netBalance = earned - deducted;

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet_outlined,
                  color: scheme.primary, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Ø¯ÙØªØ± Ø­Ø³Ø§Ø¨Ø§Øª Ø§Ù„Ù…ÙˆØ¸Ù ÙˆØ§Ù„Ø±ÙˆØ§ØªØ¨',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (netBalance >= 0
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444))
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  netBalance >= 0
                      ? 'ØµØ§ÙÙŠ Ù„Ù‡: ${CurrencyFormatter.format(netBalance)}'
                      : 'Ø¹Ø¬Ø² Ø¹Ù„ÙŠÙ‡: ${CurrencyFormatter.format(netBalance.abs())}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: netBalance >= 0
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Ø£Ø²Ø±Ø§Ø± Ø§Ù„Ø¥Ø¬Ø±Ø§Ø¡Ø§Øª Ø§Ù„Ø³Ø±ÙŠØ¹Ø© Ø­Ø³Ø¨ Ù†Ø¸Ø§Ù… Ø§Ù„Ø±Ø§ØªØ¨
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (member.salaryType == SalaryType.daily)
                FilledButton.tonalIcon(
                  onPressed: () => _addTransaction(
                    member,
                    txType: 'daily_wage',
                    title: 'ØªØ³Ø¬ÙŠÙ„ ÙŠÙˆÙ…ÙŠØ©',
                    defaultAmount: member.effectiveRate,
                    showQuantity: true,
                  ),
                  icon: const Icon(Icons.today, size: 16),
                  label: const Text('ØªØ³Ø¬ÙŠÙ„ ÙŠÙˆÙ…ÙŠØ©',
                      style: TextStyle(fontSize: 12)),
                ),
              if (member.salaryType == SalaryType.perPiece)
                FilledButton.tonalIcon(
                  onPressed: () => _addTransaction(
                    member,
                    txType: 'piece_work',
                    title: 'ØªØ³Ø¬ÙŠÙ„ Ù‚Ø·Ø¹Ø© / Ø´ØºÙ„',
                    defaultAmount: member.effectiveRate,
                    showQuantity: true,
                  ),
                  icon: const Icon(Icons.handyman_outlined, size: 16),
                  label: const Text('ØªØ³Ø¬ÙŠÙ„ Ù‚Ø·Ø¹Ø©',
                      style: TextStyle(fontSize: 12)),
                ),
              OutlinedButton.icon(
                onPressed: () => _addTransaction(
                  member,
                  txType: 'advance',
                  title: 'Ø³Ù„ÙØ© Ù†Ù‚Ø¯ÙŠØ©',
                ),
                icon: const Icon(Icons.money_off, size: 16),
                label: const Text('Ø³Ù„ÙØ©', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                onPressed: () => _addTransaction(
                  member,
                  txType: 'cash_draw',
                  title: 'Ø³Ø­Ø¨ / Ø¹Ø¬Ø² Ù…Ù† Ø§Ù„Ø®Ø²Ù†Ø©',
                ),
                icon: const Icon(Icons.point_of_sale, size: 16),
                label: const Text('Ø³Ø­Ø¨/Ø¹Ø¬Ø² Ø®Ø²Ù†Ø©',
                    style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                onPressed: () => _addTransaction(
                  member,
                  txType: 'bonus',
                  title: 'Ø­Ø§ÙØ² / Ù…ÙƒØ§ÙØ£Ø©',
                ),
                icon: const Icon(Icons.add_circle_outline, size: 16),
                label: const Text('Ø­Ø§ÙØ²', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                onPressed: () => _addTransaction(
                  member,
                  txType: 'deduction',
                  title: 'Ø®ØµÙ… / Ø¬Ø²Ø§Ø¡',
                ),
                icon: const Icon(Icons.remove_circle_outline, size: 16),
                label: const Text('Ø®ØµÙ…', style: TextStyle(fontSize: 12)),
              ),
              FilledButton.icon(
                onPressed: () => _addTransaction(
                  member,
                  txType: 'salary_payout',
                  title: 'ØµØ±Ù Ø±Ø§ØªØ¨ / ØªØµÙÙŠØ© Ø­Ø³Ø§Ø¨',
                  defaultAmount: netBalance > 0 ? netBalance : 0,
                ),
                icon: const Icon(Icons.payments, size: 16),
                label: const Text('ØµØ±Ù Ù…Ø³ØªØ­Ù‚Ø§Øª',
                    style: TextStyle(fontSize: 12)),
              ),
            ],
          ),

          const Divider(height: 20),

          if (_txLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_txList.isEmpty)
            Text(
              'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø­Ø±ÙƒØ§Øª Ù…Ø³Ø¬Ù„Ø© Ù„Ù‡Ø°Ø§ Ø§Ù„Ù…ÙˆØ¸Ù Ø¨Ø¹Ø¯.',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            )
          else
            Column(
              children: _txList.take(15).map((tx) {
                final type = tx['tx_type'] as String? ?? '';
                final amt = (tx['amount'] as num?)?.toDouble() ?? 0;
                final note = tx['note'] as String?;
                final date = tx['tx_date'] as String? ?? '';
                final isCredit = type == 'daily_wage' ||
                    type == 'piece_work' ||
                    type == 'bonus';

                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                    color: isCredit
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                    size: 18,
                  ),
                  title: Text(
                    '${_txTypeLabel(type)} â€” ${CurrencyFormatter.format(amt)}',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    note != null && note.isNotEmpty ? '$date â€¢ $note' : date,
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: () => _deleteTransaction(tx['id'].toString()),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  String _txTypeLabel(String type) {
    switch (type) {
      case 'daily_wage':
        return 'ÙŠÙˆÙ…ÙŠØ© Ø¹Ù…Ù„';
      case 'piece_work':
        return 'Ø´ØºÙ„ Ø¨Ø§Ù„Ù‚Ø·Ø¹Ø©';
      case 'advance':
        return 'Ø³Ù„ÙØ©';
      case 'cash_draw':
        return 'Ø³Ø­Ø¨ Ù…Ù† Ø§Ù„Ø®Ø²Ù†Ø©';
      case 'shortage':
        return 'Ø¹Ø¬Ø² Ø®Ø²Ù†Ø©';
      case 'bonus':
        return 'Ø­Ø§ÙØ²';
      case 'deduction':
        return 'Ø®ØµÙ…';
      case 'salary_payout':
        return 'ØµØ±Ù Ù…Ø³ØªØ­Ù‚Ø§Øª';
      default:
        return type;
    }
  }

  static String _fmtDate(DateTime d) {
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.member});

  final StaffMember member;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            ),
            alignment: Alignment.center,
            child: member.avatarUrl != null && member.avatarUrl!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                    child: Image.network(
                      member.avatarUrl!,
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Text(
                        member.initials,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  )
                : Text(
                    member.initials,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
          ),
          const SizedBox(width: AppSizes.spaceSmMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  member.displayName(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    RoleBadge(role: member.role),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        member.salaryType.labelAr,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.rows,
  });

  final IconData icon;
  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: scheme.primary),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceSmMd),
          ...rows,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.ltr = false});

  final String label;
  final String value;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Text(
              value,
              textDirection: ltr ? TextDirection.ltr : null,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionsSection extends StatelessWidget {
  const _PermissionsSection({
    required this.member,
    required this.isOwner,
    required this.onEditTap,
  });

  final StaffMember member;
  final bool isOwner;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final p = member.permissions;

    final items = <_PermissionItem>[
      _PermissionItem('Ø¥Ø¯Ø§Ø±Ø© Ø§Ù„Ø¥ÙŠØµØ§Ù„Ø§Øª ÙˆØ§Ù„ØµÙŠØ§Ù†Ø©',
          p.canManageReceipts),
      _PermissionItem('Ø§Ù„Ù…Ø¨ÙŠØ¹Ø§Øª ÙˆØ§Ù„ÙƒØ§Ø´ÙŠØ±', p.canManageSales),
      _PermissionItem('Ø¥Ø¯Ø§Ø±Ø© Ø§Ù„Ù…Ø®Ø²Ù†', p.canManageInventory),
      _PermissionItem('Ø§Ù„ÙŠÙˆÙ…ÙŠØ© ÙˆØ§Ù„Ø®Ø²Ù†', p.canManageLedger),
      _PermissionItem('Ø¥Ø¯Ø§Ø±Ø© Ø§Ù„Ù…ØµØ±ÙˆÙØ§Øª', p.canManageExpenses),
      _PermissionItem('Ù…Ù†Ø­ Ø®ØµÙˆÙ…Ø§Øª', p.canGiveDiscounts),
      _PermissionItem('Ø¥Ø¯Ø§Ø±Ø© Ø§Ù„Ù…ÙˆØ±Ø¯ÙŠÙ†', p.canManageSuppliers),
      _PermissionItem(
          'Ø¹Ø±Ø¶ Ø§Ù„ØªÙ‚Ø§Ø±ÙŠØ± ÙˆØ§Ù„Ø£Ø±Ø¨Ø§Ø­', p.canViewReports),
      _PermissionItem('Ø¥Ø¯Ø§Ø±Ø© Ø§Ù„Ù…ÙˆØ¸ÙÙŠÙ†', p.canManageStaff),
      _PermissionItem('Ø¥Ø¯Ø§Ø±Ø© Ø§Ù„Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª', p.canManageSettings),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color:
            isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.security_outlined,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Expanded(
                child: Text(
                  'Ø§Ù„ØµÙ„Ø§Ø­ÙŠØ§Øª',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (isOwner && !member.isOwner)
                TextButton.icon(
                  onPressed: onEditTap,
                  icon: const Icon(Icons.edit, size: 15),
                  label: const Text('ØªØ¹Ø¯ÙŠÙ„ Ø§Ù„ØµÙ„Ø§Ø­ÙŠØ§Øª',
                      style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceSmMd),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: items.map((item) {
              final color = item.enabled
                  ? const Color(0xFF10B981)
                  : scheme.onSurfaceVariant;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  border: Border.all(
                    color: color.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item.enabled
                          ? Icons.check_circle
                          : Icons.remove_circle_outline,
                      size: 12,
                      color: color,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _PermissionItem {
  final String label;
  final bool enabled;
  const _PermissionItem(this.label, this.enabled);
}
