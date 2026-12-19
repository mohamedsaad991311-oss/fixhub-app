// lib/core/providers/onboarding_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import 'prefs_provider.dart';

/// ═══════════════════════════════════════════════════════════
/// OnboardingNotifier — إدارة حالة الـ onboarding
/// ═══════════════════════════════════════════════════════════
///
/// تم تعطيل شاشات الترحيب للدخول المباشر إلى تسجيل الدخول.
///
class OnboardingNotifier extends StateNotifier<bool> {
  OnboardingNotifier(this.ref) : super(true) {
    _load();
  }

  final Ref ref;

  void _load() {
    state = true;
  }

  /// تعيين إن الـ onboarding خلص
  Future<void> complete() async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setBool(AppConstants.prefsOnboardingDone, true);
    state = true;
  }

  /// إعادة الـ onboarding (للتطوير/الاختبار)
  Future<void> reset() async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setBool(AppConstants.prefsOnboardingDone, false);
    state = true;
  }
}

/// ═══════════════════════════════════════════════════════════
/// onboardingProvider — حالة الـ onboarding
/// ═══════════════════════════════════════════════════════════
///
/// - `true`  → المستخدم شاف الـ onboarding (دائماً لتخطي شاشات الترحيب)
/// - `false` → المستخدم لسه ما شافهوش
///
final onboardingProvider =
    StateNotifierProvider<OnboardingNotifier, bool>((ref) {
  return OnboardingNotifier(ref);
});