// lib/features/pos/presentation/pages/shop_dashboard_page.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/l10n/tr.dart';
import '../../../../core/router/route_names.dart';
import '../../../daily_ledger/presentation/pages/daily_ledger_page.dart';
import '../../../inventory/presentation/pages/inventory_list_page.dart';

class ShopDashboardPage extends StatelessWidget {
  const ShopDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'المحل - مبيعات وإكسسوارات',
            'Shop - Sales & Accessories')),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(context, 'أهلاً بك في إدارة المحل',
                  'Welcome to Shop Management'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                context,
                'من هنا يمكنك إدارة نقطة البيع، المخزون، والجرد الخاص بالإكسسوارات والهواتف.',
                'Manage your point of sale, inventory, and stocktaking for accessories and phones.',
              ),
              style: TextStyle(
                  fontSize: 14, color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),

            // شبكة الأزرار
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.1,
                children: [
                  _buildMenuCard(
                    context,
                    title: tr(context, 'نقطة البيع', 'Point of Sale'),
                    subtitle: tr(context, 'الكاشير وإصدار الفواتير',
                        'Cashier & invoicing'),
                    icon: Icons.point_of_sale,
                    color: Colors.green,
                    onTap: () => context.push(RouteNames.pos),
                  ),
                  _buildMenuCard(
                    context,
                    title: tr(context, 'إدارة المخزون', 'Manage Inventory'),
                    subtitle: tr(context, 'إضافة وتعديل أصناف المبيعات',
                        'Add & edit shop items'),
                    icon: Icons.inventory_2,
                    color: Colors.blue,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const InventoryListPage(isShopMode: true),
                      ),
                    ),
                  ),
                  _buildMenuCard(
                    context,
                    title: tr(context, 'الجرد', 'Stocktake'),
                    subtitle: tr(context, 'مراجعة كميات المبيعات',
                        'Review sales quantities'),
                    icon: Icons.assignment,
                    color: Colors.orange,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const InventoryListPage(isShopMode: true),
                      ),
                    ),
                  ),
                  _buildMenuCard(
                    context,
                    title: tr(context, 'سجل المبيعات', 'Sales Log'),
                    subtitle: tr(context, 'فواتير وحركات اليوم',
                        'Today\'s invoices & transactions'),
                    icon: Icons.receipt_long,
                    color: Colors.purple,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DailyLedgerPage(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
