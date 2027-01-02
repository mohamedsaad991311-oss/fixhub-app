import 'package:flutter/material.dart';

class WalletBrand {
  final Color color;
  final Color softBg;
  final String labelAr;
  final String labelEn;
  final String arName;
  final String enName;
  final String? assetPath;

  const WalletBrand({
    required this.color,
    required this.softBg,
    required this.labelAr,
    required this.labelEn,
    required this.arName,
    required this.enName,
    this.assetPath,
  });

  static WalletBrand of(String provider) {
    // لون موحّد هادي ومحايد مريح للعين (Slate) لكل الواجهة
    const neutralAccent = Color(0xFF475569);
    const neutralBg = Color(0xFFF8FAFC);

    switch (provider) {
      case 'vodafone_cash':
        return const WalletBrand(
          color: neutralAccent,
          softBg: neutralBg,
          labelAr: 'فودافون',
          labelEn: 'Vodafone',
          arName: 'فودافون كاش',
          enName: 'Vodafone Cash',
          assetPath: 'assets/images/vodafone_cash.png',
        );
      case 'orange_cash':
        return const WalletBrand(
          color: neutralAccent,
          softBg: neutralBg,
          labelAr: 'أورنج',
          labelEn: 'Orange',
          arName: 'أورنج كاش',
          enName: 'Orange Cash',
          assetPath: 'assets/images/orange_cash.png',
        );
      case 'etisalat_cash':
        return const WalletBrand(
          color: neutralAccent,
          softBg: neutralBg,
          labelAr: 'اتصالات',
          labelEn: 'e&',
          arName: 'اتصالات كاش',
          enName: 'Etisalat Cash',
          assetPath: 'assets/images/etisalat_cash.png',
        );
      case 'we_pay':
        return const WalletBrand(
          color: neutralAccent,
          softBg: neutralBg,
          labelAr: 'WE',
          labelEn: 'WE',
          arName: 'WE Pay',
          enName: 'WE Pay',
          assetPath: 'assets/images/we_pay.png',
        );
      case 'instapay':
        return const WalletBrand(
          color: neutralAccent,
          softBg: neutralBg,
          labelAr: 'إنستا',
          labelEn: 'Insta',
          arName: 'إنستا باي',
          enName: 'InstaPay',
          assetPath: 'assets/images/instapay.png',
        );
      default:
        return const WalletBrand(
          color: neutralAccent,
          softBg: neutralBg,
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
    this.size = 54,
  });

  @override
  Widget build(BuildContext context) {
    final brand = WalletBrand.of(provider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final boxSize = size < 54 ? 54.0 : size;

    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.15)
              : const Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: brand.assetPath != null
          ? Image.asset(
              brand.assetPath!,
              width: boxSize,
              height: boxSize,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Text(
                brand.labelEn,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            )
          : const Icon(
              Icons.account_balance_wallet_outlined,
              color: Color(0xFF475569),
              size: 26,
            ),
    );
  }
}