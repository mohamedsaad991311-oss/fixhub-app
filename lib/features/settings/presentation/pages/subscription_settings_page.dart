// lib/features/settings/presentation/pages/subscription_settings_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../auth/data/models/tenant.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// ═══════════════════════════════════════════════════════════════
/// SubscriptionSettingsPage — إدارة وتفعيل الاشتراك (تطبيق تكة / TAKKA)
/// ═══════════════════════════════════════════════════════════════
///
/// - عرض حالة الاشتراك الحالية + الأيام المتبقية
/// - شاشة قفل وتنبيه واضحة عند انتهاء الفترة التجريبية أو إيقاف الورشة
/// - زر تواصل مباشر عبر واتساب (01038084846) برسالة جاهزة تلقائية
/// - زر إعادة التحقق من حالة الاشتراك بعد التفعيل من لوحة الأدمن
/// - عرض الأوضاع الخمسة المتاحة بدون أسعار ثابتة
///
class SubscriptionSettingsPage extends ConsumerStatefulWidget {
  const SubscriptionSettingsPage({super.key});

  @override
  ConsumerState<SubscriptionSettingsPage> createState() =>
      _SubscriptionSettingsPageState();
}

class _SubscriptionSettingsPageState
    extends ConsumerState<SubscriptionSettingsPage> {
  static const String _adminWhatsAppNumber = '201038084846';
  bool _isChecking = false;

  Future<void> _openWhatsApp(Tenant? tenant, String? userPhone) async {
    final shopName = (tenant?.nameAr?.trim().isNotEmpty == true)
        ? tenant!.nameAr!.trim()
        : (tenant?.name.trim().isNotEmpty == true
            ? tenant!.name.trim()
            : 'غير محدد');

    final phone = (tenant?.ownerPhone?.trim().isNotEmpty == true)
        ? tenant!.ownerPhone!.trim()
        : (tenant?.phone?.trim().isNotEmpty == true
            ? tenant!.phone!.trim()
            : (userPhone?.trim().isNotEmpty == true
                ? userPhone!.trim()
                : 'غير محدد'));

    final message = '''
أهلاً بحضرتك يا باشمهندس محمد 👋
أرغب في تفعيل/تجديد اشتراك تطبيق تكة (TAKKA) ومعرفة تفاصيل الخطط والأسعار المناسبة لي.

• اسم الورشة/المحل: $shopName
• رقم الهاتف المسجل: $phone
''';

    final uri = Uri.parse(
      'https://wa.me/$_adminWhatsAppNumber?text=${Uri.encodeComponent(message)}',
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر فتح واتساب. تواصل على الرقم: 01038084846'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  Future<void> _recheckSubscription() async {
    setState(() => _isChecking = true);
    await ref.read(authProvider.notifier).refresh();
    if (!mounted) return;
    setState(() => _isChecking = false);

    final auth = ref.read(authProvider).valueOrNull;
    final isValid = auth?.isSubscriptionValid ?? false;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isValid
                ? 'تم تفعيل اشتراكك بنجاح! جاري الدخول...'
                : 'لا يزال الاشتراك غير مفعّل. تواصل معنا عبر واتساب للتفعيل.',
          ),
          backgroundColor:
              isValid ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider).valueOrNull;
    final tenant = authState?.tenant;
    final user = authState?.user;
    final daysLeft = authState?.subscriptionDaysLeft;
    final isExpired = authState?.isSubscriptionExpired ?? false;
    final isActive = authState?.isTenantActive ?? true;
    final isBlocked = tenant != null && (!isActive || isExpired);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الاشتراك'),
        centerTitle: false,
        automaticallyImplyLeading: !isBlocked,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          final padding = isWide ? AppSizes.spaceLg : AppSizes.spaceMd;

          return SingleChildScrollView(
            padding: EdgeInsets.all(padding),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ═══ تنبيه قفل التطبيق عند انتهاء الاشتراك ═══
                    if (isBlocked) ...[
                      _buildBlockedBanner(
                        context,
                        scheme,
                        isExpired: isExpired,
                        tenant: tenant,
                        userPhone: user?.phone,
                      ),
                      const SizedBox(height: AppSizes.spaceLg),
                    ],

                    // ═══ حالة الاشتراك الحالية ═══
                    _buildCurrentCard(
                      context,
                      scheme,
                      tenant,
                      daysLeft,
                      isExpired,
                      isActive,
                    ),

                    const SizedBox(height: AppSizes.spaceMd),

                    // ═══ أزرار واتساب + التحقق ═══
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: () => _openWhatsApp(tenant, user?.phone),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(
                                AppSizes.buttonHeightMd,
                              ),
                            ),
                            icon: const Icon(Icons.chat_outlined, size: 20),
                            label: const Text('تفعيل عبر واتساب'),
                          ),
                        ),
                        const SizedBox(width: AppSizes.spaceSm),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                _isChecking ? null : _recheckSubscription,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(
                                AppSizes.buttonHeightMd,
                              ),
                            ),
                            icon: _isChecking
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh, size: 20),
                            label: const Text('تحديث'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSizes.spaceLg),

                    // ═══ الأوضاع والخطط المتاحة ═══
                    _buildSectionTitle(
                      context,
                      'الأنظمة والأوضاع المتاحة',
                      Icons.layers_outlined,
                    ),
                    const SizedBox(height: AppSizes.spaceSm),
                    _buildModesOverview(context, scheme),

                    const SizedBox(height: AppSizes.spaceLg),

                    // ═══ ملاحظة التسعير ═══
                    _buildInfoCard(context, scheme),

                    if (isBlocked) ...[
                      const SizedBox(height: AppSizes.spaceMd),
                      TextButton.icon(
                        onPressed: () =>
                            ref.read(authProvider.notifier).signOut(),
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.error,
                        ),
                        icon: const Icon(Icons.logout, size: 18),
                        label: const Text('تسجيل الخروج'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  BLOCKED BANNER
  // ═══════════════════════════════════════════════════════════════

  Widget _buildBlockedBanner(
    BuildContext context,
    ColorScheme scheme, {
    required bool isExpired,
    required Tenant? tenant,
    required String? userPhone,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        color: scheme.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: scheme.error.withValues(alpha: 0.4),
          width: AppSizes.borderMedium,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.lock_clock_outlined,
            color: scheme.error,
            size: 48,
          ),
          const SizedBox(height: AppSizes.spaceSm),
          Text(
            isExpired
                ? 'انتهت الفترة التجريبية / الاشتراك'
                : 'تم إيقاف الحساب مؤقتاً',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: scheme.error,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'للاستمرار في استخدام تطبيق تكة (TAKKA) وفتح كافة بياناتك بأمان، '
            'يرجى التواصل معنا عبر واتساب لتفعيل اشتراكك واختيار الباقة المناسبة لمحلك أو ورشتك.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurface,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  CURRENT SUBSCRIPTION
  // ═══════════════════════════════════════════════════════════════

  Widget _buildCurrentCard(
    BuildContext context,
    ColorScheme scheme,
    Tenant? tenant,
    int? daysLeft,
    bool isExpired,
    bool isActive,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (tenant == null) {
      statusColor = scheme.outline;
      statusText = 'غير محدد';
      statusIcon = Icons.help_outline;
    } else if (!isActive) {
      statusColor = const Color(0xFFEF4444);
      statusText = 'موقوف';
      statusIcon = Icons.block;
    } else if (isExpired) {
      statusColor = const Color(0xFFEF4444);
      statusText = 'منتهي';
      statusIcon = Icons.error_outline;
    } else if (daysLeft != null && daysLeft <= 7) {
      statusColor = const Color(0xFFF59E0B);
      statusText = 'قريب الانتهاء';
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusColor = const Color(0xFF10B981);
      statusText = 'نشط';
      statusIcon = Icons.check_circle_outline;
    }

    double progress = 0.0;
    if (daysLeft != null) {
      final totalDays =
          tenant?.subscriptionPlan == SubscriptionPlan.free ? 30 : 365;
      progress = (daysLeft / totalDays).clamp(0.0, 1.0);
    }

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceMd),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            statusColor.withValues(alpha: isDark ? 0.25 : 0.12),
            scheme.primaryContainer.withValues(
              alpha: isDark ? 0.15 : 0.08,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.35),
          width: AppSizes.borderMedium,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: Icon(statusIcon, color: statusColor, size: 26),
              ),
              const SizedBox(width: AppSizes.spaceSmMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tenant?.name ?? 'الخطة الحالية',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _planLabel(tenant?.subscriptionPlan),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSizes.spaceSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceMd),
          Container(
            padding: const EdgeInsets.all(AppSizes.spaceSmMd),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSizes.spaceXs),
                    Text(
                      'تاريخ الانتهاء',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _formatDate(tenant?.subscriptionExpiresAt),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
                if (daysLeft != null) ...[
                  const SizedBox(height: AppSizes.spaceSm),
                  Row(
                    children: [
                      Icon(
                        Icons.hourglass_bottom,
                        size: 14,
                        color: statusColor,
                      ),
                      const SizedBox(width: AppSizes.spaceXs),
                      Text(
                        isExpired ? 'انتهى الاشتراك' : 'متبقي $daysLeft يوم',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.spaceSm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor:
                          scheme.outlineVariant.withValues(alpha: 0.3),
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  MODES OVERVIEW
  // ═══════════════════════════════════════════════════════════════

  Widget _buildModesOverview(BuildContext context, ColorScheme scheme) {
    final modes = [
      (
        'وضع الصيانة فقط',
        'استلام الأجهزة، تتبع الأعطال، مخزن قطع الغيار، وتقارير الصيانة.',
        Icons.build_outlined,
        const Color(0xFF3B82F6),
      ),
      (
        'وضع المبيعات فقط',
        'بيع وشراء الأجهزة الجديدة والمستعملة، الإكسسوارات، والكاشير (POS).',
        Icons.storefront_outlined,
        const Color(0xFF10B981),
      ),
      (
        'الصيانة والمبيعات (منفصلين)',
        'كل قسم له شاشاته وحساباته ومخزنه المستقل داخل نفس التطبيق.',
        Icons.view_column_outlined,
        const Color(0xFF8B5CF6),
      ),
      (
        'الصيانة والمبيعات (مدمجين)',
        'كل عمليات المحل والورشة في مكان واحد وحسابات موحّدة.',
        Icons.dashboard_customize_outlined,
        const Color(0xFFF59E0B),
      ),
      (
        'المحافظ الإلكترونية (مستقل)',
        'إدارة فودافون كاش، إنستاباي، ومكن فوري. متاح إضافته مع أي خطة.',
        Icons.account_balance_wallet_outlined,
        const Color(0xFF06B6D4),
      ),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: modes
          .map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.spaceSm),
              child: Container(
                padding: const EdgeInsets.all(AppSizes.spaceSmMd),
                decoration: BoxDecoration(
                  color: isDark
                      ? scheme.surfaceContainerHigh
                      : scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  border: Border.all(
                    color: m.$4.withValues(alpha: 0.3),
                    width: AppSizes.borderNormal,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: m.$4.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                      ),
                      child: Icon(m.$3, color: m.$4, size: 22),
                    ),
                    const SizedBox(width: AppSizes.spaceSmMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.$1,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            m.$2,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  INFO CARD
  // ═══════════════════════════════════════════════════════════════

  Widget _buildInfoCard(BuildContext context, ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceSmMd),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.3),
          width: AppSizes.borderNormal,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: scheme.primary,
            size: AppSizes.iconSm,
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Text(
              'يتم تحديد سعر الاشتراك عبر واتساب (01038084846) حسب الأوضاع المختارة وحجم المحل/الورشة، ويُفعّل الحساب فوراً بعد التأكيد.',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  HELPERS
  // ═══════════════════════════════════════════════════════════════

  Widget _buildSectionTitle(
    BuildContext context,
    String title,
    IconData icon,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: AppSizes.iconXs, color: scheme.primary),
        const SizedBox(width: AppSizes.spaceXs),
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: scheme.primary,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  String _planLabel(SubscriptionPlan? plan) {
    if (plan == null) return 'فترة تجريبية';
    switch (plan) {
      case SubscriptionPlan.free:
        return 'فترة تجريبية (شهر مجاني)';
      case SubscriptionPlan.basic:
        return 'أساسية (Basic)';
      case SubscriptionPlan.pro:
        return 'احترافية (Pro)';
      case SubscriptionPlan.enterprise:
        return 'متقدمة (Enterprise)';
    }
  }

  String _formatDate(DateTime? d) {
    if (d == null) return 'غير محدد';
    return '${d.day}/${d.month}/${d.year}';
  }
}
