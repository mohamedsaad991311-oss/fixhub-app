import 'package:flutter/material.dart';

class WalletBrand {
  final Color color;
  final Color softBg;
  final String labelAr;
  final String labelEn;
  final String arName;
  final String enName;

  const WalletBrand({
    required this.color,
    required this.softBg,
    required this.labelAr,
    required this.labelEn,
    required this.arName,
    required this.enName,
  });

  static WalletBrand of(String provider) {
    switch (provider) {
      case 'vodafone_cash':
        return const WalletBrand(
          color: Color(0xFFD32F2F), // أحمر فودافون راقي
          softBg: Color(0xFFFFEBEE),
          labelAr: 'فودافون',
          labelEn: 'Vodafone',
          arName: 'فودافون كاش',
          enName: 'Vodafone Cash',
        );
      case 'orange_cash':
        return const WalletBrand(
          color: Color(0xFFEF6C00), // برتقالي أورنج واضح
          softBg: Color(0xFFFFF3E0),
          labelAr: 'أورنج',
          labelEn: 'Orange',
          arName: 'أورنج كاش',
          enName: 'Orange Cash',
        );
      case 'etisalat_cash':
        return const WalletBrand(
          color: Color(0xFF2E7D32), // أخضر اتصالات
          softBg: Color(0xFFE8F5E9),
          labelAr: 'اتصالات',
          labelEn: 'e&',
          arName: 'اتصالات كاش',
          enName: 'Etisalat Cash',
        );
      case 'we_pay':
        return const WalletBrand(
          color: Color(0xFF6A1B9A), // بنفسجي WE
          softBg: Color(0xFFF3E5F5),
          labelAr: 'WE',
          labelEn: 'WE',
          arName: 'WE Pay',
          enName: 'WE Pay',
        );
      case 'instapay':
        return const WalletBrand(
          color: Color(0xFF3949AB), // كحلي/نيلي إنستاباي
          softBg: Color(0xFFE8EAF6),
          labelAr: 'إنستا',
          labelEn: 'Insta',
          arName: 'إنستا باي',
          enName: 'InstaPay',
        );
      default:
        return const WalletBrand(
          color: Color(0xFF455A64),
          softBg: Color(0xFFECEFF1),
          labelAr: 'محفظة',
          labelEn: 'Wallet',
          arName: 'محفظة',
          enName: 'Wallet',
        );
    }
  }
}

class WalletBrandBadge extends StatelessWidget {
  final String provider;
  final double size;

  const WalletBrandBadge({
    super.key,
    required this.provider,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    final brand = WalletBrand.of(provider);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            brand.softBg,
            brand.color.withValues(alpha: 0.12),
          ],
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: brand.color.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: brand.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: brand.color.withValues(alpha: 0.35),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isAr ? brand.labelAr : brand.labelEn,
            style: TextStyle(
              color: brand.color,
              fontWeight: FontWeight.w800,
              fontSize: 12,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
