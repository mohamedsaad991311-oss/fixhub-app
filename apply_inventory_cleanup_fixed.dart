import 'dart:io';

class Patch {
  final String oldText;
  final String newText;
  final int expectedCount;
  const Patch(this.oldText, this.newText, this.expectedCount);
}

final Map<String, List<Patch>> patches = {
  'lib/features/inventory/presentation/pages/inventory_form_page.dart': [
    Patch(
      r'''final fullName = '${_selectedBrand!.nameEn} $model';''',
      r'''final fullName = _selectedBrand != null
                        ? '${_selectedBrand!.nameEn} $model'
                        : model;''',
      1,
    ),
    Patch(
      '''decoration: _deco(scheme, label: 'المورد (اختياري)'),
                        value: formState.supplierId,''',
      '''key: ValueKey(formState.supplierId),
                        decoration: _deco(scheme, label: 'المورد (اختياري)'),
                        initialValue: formState.supplierId,''',
      1,
    ),
    Patch(
      '''if (v == null || v.trim().isEmpty)
                          return 'الكمية مطلوبة';''',
      '''if (v == null || v.trim().isEmpty) {
                          return 'الكمية مطلوبة';
                        }''',
      1,
    ),
  ],
  'lib/features/inventory/presentation/pages/inventory_form_v2_page.dart': [
    Patch(
      r'''if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));''',
      r'''if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
      }''',
      1,
    ),
    Patch(
      '''DropdownButtonFormField<String>(
                value: _selectedCategory,''',
      '''DropdownButtonFormField<String>(
                key: ValueKey(_selectedCategory),
                initialValue: _selectedCategory,''',
      1,
    ),
    Patch(
      '''DropdownButtonFormField<String>(
                value: _condition,''',
      '''DropdownButtonFormField<String>(
                key: ValueKey(_condition),
                initialValue: _condition,''',
      1,
    ),
  ],
  'lib/features/inventory/presentation/pages/inventory_list_page.dart': [
    Patch(
      '''if (state.isLoading)
      return const Center(child: CircularProgressIndicator());''',
      '''if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }''',
      1,
    ),
  ],
  'lib/features/inventory/presentation/widgets/inventory_card.dart': [
    Patch(
      '''if (supplier.name.isEmpty)
                                return const SizedBox.shrink();''',
      '''if (supplier.name.isEmpty) {
                                return const SizedBox.shrink();
                              }''',
      1,
    ),
    Patch(
      '''  Color? _alertColor() {
    if (item.quantity <= 0) return const Color(0xFFEF4444);
    if (item.isLowStock) return const Color(0xFFF59E0B);
    return null;
  }''',
      '''  Color? _alertColor() {
    if (item.quantity <= 0) {
      return const Color(0xFFEF4444);
    }
    if (item.isLowStock) {
      return const Color(0xFFF59E0B);
    }
    return null;
  }''',
      1,
    ),
    Patch(
      '''  (Color, Color) _colors() {
    if (item.quantity <= 0)
      return (
        const Color(0xFFEF4444).withValues(alpha: 0.15),
        const Color(0xFFEF4444)
      );
    if (item.isLowStock)
      return (
        const Color(0xFFF59E0B).withValues(alpha: 0.15),
        const Color(0xFFF59E0B)
      );
    return (
      const Color(0xFF10B981).withValues(alpha: 0.12),
      const Color(0xFF10B981)
    );
  }''',
      '''  (Color, Color) _colors() {
    if (item.quantity <= 0) {
      return (
        const Color(0xFFEF4444).withValues(alpha: 0.15),
        const Color(0xFFEF4444)
      );
    }
    if (item.isLowStock) {
      return (
        const Color(0xFFF59E0B).withValues(alpha: 0.15),
        const Color(0xFFF59E0B)
      );
    }
    return (
      const Color(0xFF10B981).withValues(alpha: 0.12),
      const Color(0xFF10B981)
    );
  }''',
      1,
    ),
    Patch(
      '''  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg) = _colors();''',
      '''  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = _colors();''',
      1,
    ),
  ],
  'lib/features/inventory/presentation/widgets/inventory_filters_bar.dart': [
    Patch(
      '''                  value: filter.supplierId,''',
      '''                  key: ValueKey(filter.supplierId),
                  initialValue: filter.supplierId,''',
      1,
    ),
    Patch(
      '''            value: filter.brandName,''',
      '''            key: ValueKey(filter.brandName),
            initialValue: filter.brandName,''',
      1,
    ),
  ],
};

void main() {
  final root = Directory.current;
  final prepared = <String, String>{};
  final errors = <String>[];

  for (final entry in patches.entries) {
    final file = File('${root.path}${Platform.pathSeparator}${entry.key.replaceAll('/', Platform.pathSeparator)}');
    if (!file.existsSync()) {
      errors.add('ملف غير موجود: ${entry.key}');
      continue;
    }

    final original = file.readAsStringSync();
    var updated = original;
    for (final patch in entry.value) {
      final count = patch.oldText.allMatches(updated).length;
      if (count != patch.expectedCount) {
        errors.add('${entry.key}: النص المتوقع يجب أن يظهر ${patch.expectedCount} مرة، لكنه ظهر $count مرات.');
        break;
      }
      updated = updated.replaceFirst(patch.oldText, patch.newText);
    }
    if (updated != original) prepared[file.path] = updated;
  }

  if (errors.isNotEmpty) {
    for (final error in errors) {
      stdout.writeln(error);
    }
    stdout.writeln('\nتم إيقاف العملية دون تعديل أي ملف.');
    exitCode = 1;
    return;
  }

  for (final path in prepared.keys) {
    final backup = File('$path.before_inventory_cleanup.bak');
    if (backup.existsSync()) {
      stdout.writeln('نسخة احتياطية موجودة بالفعل: ${backup.path}');
      stdout.writeln('تم إيقاف العملية دون تعديل أي ملف.');
      exitCode = 1;
      return;
    }
  }

  for (final entry in prepared.entries) {
    final file = File(entry.key);
    file.copySync('${entry.key}.before_inventory_cleanup.bak');
    file.writeAsStringSync(entry.value, flush: true);
  }

  stdout.writeln('تم تطبيق التعديلات على الملفات الخمسة بنجاح.');
  stdout.writeln('تم إنشاء نسخة احتياطية بجوار كل ملف تم تعديله.');
  stdout.writeln('التغييرات: إصلاح اسم الموديل بدون ماركة، تحديث Dropdown initialValue مع مفاتيح إعادة البناء، وتنظيف التحذيرات المحددة.');
}
