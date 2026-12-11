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
      '''decoration: _deco(scheme, label: 'Ø§Ù„Ù…ÙˆØ±Ø¯ (Ø§Ø®ØªÙŠØ§Ø±ÙŠ)'),
                        value: formState.supplierId,''',
      '''key: ValueKey(formState.supplierId),
                        decoration: _deco(scheme, label: 'Ø§Ù„Ù…ÙˆØ±Ø¯ (Ø§Ø®ØªÙŠØ§Ø±ÙŠ)'),
                        initialValue: formState.supplierId,''',
      1,
    ),
    Patch(
      '''if (v == null || v.trim().isEmpty)
                          return 'Ø§Ù„ÙƒÙ…ÙŠØ© Ù…Ø·Ù„ÙˆØ¨Ø©';''',
      '''if (v == null || v.trim().isEmpty) {
                          return 'Ø§Ù„ÙƒÙ…ÙŠØ© Ù…Ø·Ù„ÙˆØ¨Ø©';
                        }''',
      1,
    ),
  ],
  'lib/features/inventory/presentation/pages/inventory_form_v2_page.dart': [
    Patch(
      '''if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ø®Ø·Ø£: \$e'), backgroundColor: Colors.red));''',
      '''if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ø®Ø·Ø£: \$e'), backgroundColor: Colors.red));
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
      errors.add('Ù…Ù„Ù ØºÙŠØ± Ù…ÙˆØ¬ÙˆØ¯: ${entry.key}');
      continue;
    }

    final original = file.readAsStringSync();
    var updated = original;
    for (final patch in entry.value) {
      final count = patch.oldText.allMatches(updated).length;
      if (count != patch.expectedCount) {
        errors.add('${entry.key}: Ø§Ù„Ù†Øµ Ø§Ù„Ù…ØªÙˆÙ‚Ø¹ ÙŠØ¬Ø¨ Ø£Ù† ÙŠØ¸Ù‡Ø± ${patch.expectedCount} Ù…Ø±Ø©ØŒ Ù„ÙƒÙ†Ù‡ Ø¸Ù‡Ø± $count Ù…Ø±Ø§Øª.');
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
    stdout.writeln('\nØªÙ… Ø¥ÙŠÙ‚Ø§Ù Ø§Ù„Ø¹Ù…Ù„ÙŠØ© Ø¯ÙˆÙ† ØªØ¹Ø¯ÙŠÙ„ Ø£ÙŠ Ù…Ù„Ù.');
    exitCode = 1;
    return;
  }

  for (final path in prepared.keys) {
    final backup = File('$path.before_inventory_cleanup.bak');
    if (backup.existsSync()) {
      stdout.writeln('Ù†Ø³Ø®Ø© Ø§Ø­ØªÙŠØ§Ø·ÙŠØ© Ù…ÙˆØ¬ÙˆØ¯Ø© Ø¨Ø§Ù„ÙØ¹Ù„: ${backup.path}');
      stdout.writeln('ØªÙ… Ø¥ÙŠÙ‚Ø§Ù Ø§Ù„Ø¹Ù…Ù„ÙŠØ© Ø¯ÙˆÙ† ØªØ¹Ø¯ÙŠÙ„ Ø£ÙŠ Ù…Ù„Ù.');
      exitCode = 1;
      return;
    }
  }

  for (final entry in prepared.entries) {
    final file = File(entry.key);
    file.copySync('${entry.key}.before_inventory_cleanup.bak');
    file.writeAsStringSync(entry.value, flush: true);
  }

  stdout.writeln('ØªÙ… ØªØ·Ø¨ÙŠÙ‚ Ø§Ù„ØªØ¹Ø¯ÙŠÙ„Ø§Øª Ø¹Ù„Ù‰ Ø§Ù„Ù…Ù„ÙØ§Øª Ø§Ù„Ø®Ù…Ø³Ø© Ø¨Ù†Ø¬Ø§Ø­.');
  stdout.writeln('ØªÙ… Ø¥Ù†Ø´Ø§Ø¡ Ù†Ø³Ø®Ø© Ø§Ø­ØªÙŠØ§Ø·ÙŠØ© Ø¨Ø¬ÙˆØ§Ø± ÙƒÙ„ Ù…Ù„Ù ØªÙ… ØªØ¹Ø¯ÙŠÙ„Ù‡.');
  stdout.writeln('Ø§Ù„ØªØºÙŠÙŠØ±Ø§Øª: Ø¥ØµÙ„Ø§Ø­ Ø§Ø³Ù… Ø§Ù„Ù…ÙˆØ¯ÙŠÙ„ Ø¨Ø¯ÙˆÙ† Ù…Ø§Ø±ÙƒØ©ØŒ ØªØ­Ø¯ÙŠØ« Dropdown initialValue Ù…Ø¹ Ù…ÙØ§ØªÙŠØ­ Ø¥Ø¹Ø§Ø¯Ø© Ø§Ù„Ø¨Ù†Ø§Ø¡ØŒ ÙˆØªÙ†Ø¸ÙŠÙ Ø§Ù„ØªØ­Ø°ÙŠØ±Ø§Øª Ø§Ù„Ù…Ø­Ø¯Ø¯Ø©.');
}

