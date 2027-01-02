// lib/features/home/presentation/pages/modern_home_dashboard.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/takka_top_bar.dart';

class ModernHomeDashboard extends StatelessWidget {
  const ModernHomeDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC);

    final tiles = <_HomeTileData>[
      _HomeTileData(
        title: 'اليوميات والورديات',
        subtitle: 'فتح يومية سابقة • أرشيف الورديات • تسليم الشفت',
        icon: Icons.menu_book_rounded,
        gradient: const [Color(0xFF0EA5E9), Color(0xFF0369A1)],
        onTap: () => context.push(RouteNames.dailyLedger),
      ),
      _HomeTileData(
        title: 'نقطة البيع (المبيعات)',
        subtitle: 'فواتير سريعة ومبيعات فورية وإكسسوارات',
        icon: Icons.point_of_sale_rounded,
        gradient: const [Color(0xFF2563EB), Color(0xFF1E40AF)],
        onTap: () => context.push('/pos'),
      ),
      _HomeTileData(
        title: 'الاستلام والإيصالات',
        subtitle: 'فتح أمر صيانة جديد ومتابعة الأجهزة',
        icon: Icons.receipt_long_rounded,
        gradient: const [Color(0xFF10B981), Color(0xFF047857)],
        onTap: () => context.push('${RouteNames.receipts}/receiving'),
      ),
      _HomeTileData(
        title: 'المحافظ الإلكترونية',
        subtitle: 'فودافون كاش • إنستا باي • التحويلات',
        icon: Icons.account_balance_wallet_rounded,
        gradient: const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
        onTap: () => context.push(RouteNames.wallets),
      ),
    ];

    return Scaffold(
      backgroundColor: bgColor,
      appBar: const TakkaTopBar(pageTitle: 'الرئيسية'),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          final crossAxisCount =
              isWide ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'لوحة التحكم السريعة',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'اختر القسم للبدء — كل أدوات المحل واليوميات منظمة في مكان واحد',
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark
                            ? Colors.grey.shade400
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 24),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: tiles.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 18,
                        mainAxisSpacing: 18,
                        childAspectRatio: isWide ? 1.08 : 1.55,
                      ),
                      itemBuilder: (context, i) =>
                          _ModernDashboardCard(data: tiles[i]),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HomeTileData {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback onTap;

  _HomeTileData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });
}

class _ModernDashboardCard extends StatefulWidget {
  final _HomeTileData data;
  const _ModernDashboardCard({required this.data});

  @override
  State<_ModernDashboardCard> createState() => _ModernDashboardCardState();
}

class _ModernDashboardCardState extends State<_ModernDashboardCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final d = widget.data;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _hovered
                ? d.gradient.first.withValues(alpha: 0.7)
                : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
            width: _hovered ? 1.8 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: _hovered
                  ? d.gradient.first.withValues(alpha: 0.18)
                  : Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: _hovered ? 20 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: d.onTap,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: d.gradient,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: d.gradient.first.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(d.icon, color: Colors.white, size: 28),
                  ),
                  const SizedBox(height: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color:
                              isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        d.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: isDark
                              ? Colors.grey.shade400
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
