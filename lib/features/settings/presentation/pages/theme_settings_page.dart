// lib/features/settings/presentation/pages/theme_settings_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme_model.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/theme/theme_tokens.dart';

/// ═══════════════════════════════════════════════════════════
/// Theme Settings Page — إعدادات المظهر المبسطة
/// ═══════════════════════════════════════════════════════════
class ThemeSettingsPage extends ConsumerWidget {
  const ThemeSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeProvider);
    final notifier = ref.read(themeProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المظهر والثيم'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restart_alt),
            tooltip: 'إعادة للافتراضي',
            onPressed: () => _confirmReset(context, notifier),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(ThemeTokens.spaceMd),
            children: [
              // ─── 1) وضع العرض (فاتح / داكن / النظام) ───
              const _SectionTitle(title: 'وضع العرض'),
              SegmentedButton<AppThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: AppThemeMode.light,
                    icon: Icon(Icons.light_mode, size: 18),
                    label: Text('فاتح'),
                  ),
                  ButtonSegment(
                    value: AppThemeMode.dark,
                    icon: Icon(Icons.dark_mode, size: 18),
                    label: Text('داكن'),
                  ),
                  ButtonSegment(
                    value: AppThemeMode.system,
                    icon: Icon(Icons.settings_suggest, size: 18),
                    label: Text('تلقائي'),
                  ),
                ],
                selected: {settings.mode},
                onSelectionChanged: (set) => notifier.setMode(set.first),
              ),

              const SizedBox(height: ThemeTokens.spaceLg),

              // ─── 2) الألوان (دوائر صغيرة وأنيقة بدل المربعات الكبيرة) ───
              const _SectionTitle(title: 'اللون الأساسي'),
              Container(
                padding: const EdgeInsets.all(ThemeTokens.spaceMd),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  alignment: WrapAlignment.start,
                  children: ColorSchemeType.values.map((type) {
                    final isSelected = type == settings.colorScheme;
                    return InkWell(
                      onTap: () => notifier.setColorScheme(type),
                      borderRadius: BorderRadius.circular(30),
                      child: Tooltip(
                        message: type.label,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: type.seedColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? scheme.onSurface
                                      : Colors.transparent,
                                  width: isSelected ? 3 : 0,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: type.seedColor
                                              .withValues(alpha: 0.45),
                                          blurRadius: 8,
                                          spreadRadius: 1,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 22,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              type.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: isSelected
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: ThemeTokens.spaceLg),

              // ─── 3) حجم الخط ───
              const _SectionTitle(title: 'حجم الخط'),
              SegmentedButton<FontScale>(
                segments: FontScale.values
                    .map(
                      (s) => ButtonSegment(
                        value: s,
                        label: Text(s.label),
                      ),
                    )
                    .toList(),
                selected: {settings.fontScale},
                onSelectionChanged: (set) => notifier.setFontScale(set.first),
              ),

              const SizedBox(height: ThemeTokens.spaceLg),

              // ─── 4) شكل الحواف ───
              const _SectionTitle(title: 'شكل الحواف'),
              SegmentedButton<CornerStyle>(
                segments: CornerStyle.values
                    .map(
                      (c) => ButtonSegment(
                        value: c,
                        label: Text(c.label),
                      ),
                    )
                    .toList(),
                selected: {settings.cornerStyle},
                onSelectionChanged: (set) => notifier.setCornerStyle(set.first),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(
    BuildContext context,
    ThemeNotifier notifier,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة للافتراضي'),
        content:
            const Text('هل أنت متأكد من إعادة كل إعدادات المظهر للافتراضي؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إعادة'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      notifier.resetToDefaults();
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ThemeTokens.spaceSm),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}
