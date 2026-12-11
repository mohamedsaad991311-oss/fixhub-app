import 'dart:io';

const files = <String>[
  r'lib\features\inventory\presentation\pages\inventory_form_page.dart',
  r'lib\features\inventory\presentation\pages\inventory_form_v2_page.dart',
  r'lib\features\inventory\presentation\pages\inventory_list_page.dart',
  r'lib\features\inventory\presentation\widgets\inventory_card.dart',
  r'lib\features\inventory\presentation\widgets\inventory_filters_bar.dart',
];

String replaceOnce(String source, String oldText, String newText, String label) {
  final first = source.indexOf(oldText);
  if (first < 0 || source.indexOf(oldText, first + oldText.length) >= 0) {
    throw StateError('$label: النص المطلوب غير موجود مرة واحدة بالضبط.');
  }
  return source.replaceRange(first, first + oldText.length, newText);
}

void main() {
  final root = Directory.current;
  final contents = <String, String>{};

  // قراءة وفحص كل الملفات أولاً؛ لا يتم تعديل أي ملف في مرحلة الفحص.
  for (final relative in files) {
    final file = File('${root.path}${Platform.pathSeparator}${relative.replaceAll(r'\', Platform.pathSeparator)}');
    if (!file.existsSync()) {
      stderr.writeln('ملف غير موجود: $relative');
      exitCode = 1;
      return;
    }
    final backup = File('${file.path}.before_inventory_cleanup.bak');
    if (backup.existsSync()) {
      stderr.writeln('توقف للحماية: توجد نسخة احتياطية مسبقاً: ${backup.path}');
      stderr.writeln('لن يتم استبدالها أو تعديل أي ملف.');
      exitCode = 1;
      return;
    }
    contents[relative] = file.readAsStringSync();
  }

  final changed = <String, String>{};
  try {
    var s = contents[files[0]]!;
    s = replaceOnce(
      s,
      "final fullName = '\${_selectedBrand!.nameEn} \$model';",
      "final fullName = _selectedBrand != null\n"
      "                        ? '\${_selectedBrand!.nameEn} \$model'\n"
      "                        : model;",
      files[0] + ' / اختيار الموديل',
    );
    s = replaceOnce(
      s,
      "                        decoration: _deco(scheme, label: 'المورد (اختياري)'),\n"
      "                        value: formState.supplierId,",
      "                        key: ValueKey<String?>('form-supplier-\${formState.supplierId}'),\n"
      "                        decoration: _deco(scheme, label: 'المورد (اختياري)'),\n"
      "                        initialValue: formState.supplierId,",
      files[0] + ' / قائمة المورد',
    );
    s = replaceOnce(
      s,
      "                        if (v == null || v.trim().isEmpty)\n"
      "                          return 'الكمية مطلوبة';",
      "                        if (v == null || v.trim().isEmpty) {\n"
      "                          return 'الكمية مطلوبة';\n"
      "                        }",
      files[0] + ' / شرط الكمية',
    );
    changed[files[0]] = s;

    s = contents[files[1]]!;
    s = replaceOnce(
      s,
      "      if (mounted)\n"
      "        ScaffoldMessenger.of(context).showSnackBar(\n"
      "            SnackBar(content: Text('خطأ: \$e'), backgroundColor: Colors.red));",
      "      if (mounted) {\n"
      "        ScaffoldMessenger.of(context).showSnackBar(\n"
      "            SnackBar(content: Text('خطأ: \$e'), backgroundColor: Colors.red));\n"
      "      }",
      files[1] + ' / شرط mounted',
    );
    changed[files[1]] = s;

    s = contents[files[2]]!;
    s = replaceOnce(
      s,
      "    if (state.isLoading)\n"
      "      return const Center(child: CircularProgressIndicator());",
      "    if (state.isLoading) {\n"
      "      return const Center(child: CircularProgressIndicator());\n"
      "    }",
      files[2] + ' / شرط التحميل',
    );
    changed[files[2]] = s;

    s = contents[files[3]]!;
    const quantityClassStart = 'class _QuantityBadge extends StatelessWidget {';
    final qStart = s.indexOf(quantityClassStart);
    if (qStart < 0 || s.indexOf(quantityClassStart, qStart + 1) >= 0) {
      throw StateError(files[3] + ' / لم يتم تحديد _QuantityBadge بشكل فريد.');
    }
    var before = s.substring(0, qStart);
    var q = s.substring(qStart);
    q = replaceOnce(
      q,
      "    final scheme = Theme.of(context).colorScheme;\n",
      "",
      files[3] + ' / متغير scheme غير المستخدم داخل _QuantityBadge',
    );
    q = replaceOnce(
      q,
      "    if (item.quantity <= 0)\n"
      "      return (\n"
      "        const Color(0xFFEF4444).withValues(alpha: 0.15),\n"
      "        const Color(0xFFEF4444)\n"
      "      );",
      "    if (item.quantity <= 0) {\n"
      "      return (\n"
      "        const Color(0xFFEF4444).withValues(alpha: 0.15),\n"
      "        const Color(0xFFEF4444)\n"
      "      );\n"
      "    }",
      files[3] + ' / شرط نفاد الكمية',
    );
    q = replaceOnce(
      q,
      "    if (item.isLowStock)\n"
      "      return (\n"
      "        const Color(0xFFF59E0B).withValues(alpha: 0.15),\n"
      "        const Color(0xFFF59E0B)\n"
      "      );",
      "    if (item.isLowStock) {\n"
      "      return (\n"
      "        const Color(0xFFF59E0B).withValues(alpha: 0.15),\n"
      "        const Color(0xFFF59E0B)\n"
      "      );\n"
      "    }",
      files[3] + ' / شرط المخزون المنخفض',
    );
    s = before + q;
    s = replaceOnce(
      s,
      "                              if (supplier.name.isEmpty)\n"
      "                                return const SizedBox.shrink();",
      "                              if (supplier.name.isEmpty) {\n"
      "                                return const SizedBox.shrink();\n"
      "                              }",
      files[3] + ' / شرط اسم المورد',
    );
    changed[files[3]] = s;

    s = contents[files[4]]!;
    s = replaceOnce(
      s,
      "                data: (suppliers) => DropdownButtonFormField<String?>(\n"
      "                  decoration: InputDecoration(",
      "                data: (suppliers) => DropdownButtonFormField<String?>(\n"
      "                  key: ValueKey<String?>('filter-supplier-\${filter.supplierId}'),\n"
      "                  decoration: InputDecoration(",
      files[4] + ' / مفتاح فلتر المورد',
    );
    s = replaceOnce(
      s,
      "                  value: filter.supplierId,",
      "                  initialValue: filter.supplierId,",
      files[4] + ' / قيمة فلتر المورد',
    );
    s = replaceOnce(
      s,
      "          DropdownButtonFormField<String?>(\n"
      "            decoration: InputDecoration(",
      "          DropdownButtonFormField<String?>(\n"
      "            key: ValueKey<String?>('filter-brand-\${filter.brandName}'),\n"
      "            decoration: InputDecoration(",
      files[4] + ' / مفتاح فلتر الماركة',
    );
    s = replaceOnce(
      s,
      "            value: filter.brandName,",
      "            initialValue: filter.brandName,",
      files[4] + ' / قيمة فلتر الماركة',
    );
    changed[files[4]] = s;
  } catch (error) {
    stderr.writeln('فشل الفحص المسبق: $error');
    stderr.writeln('لم يتم تعديل أي ملف.');
    exitCode = 1;
    return;
  }

  // إنشاء النسخ الاحتياطية لكل الملفات قبل كتابة أي تعديل.
  final backups = <File>[];
  try {
    for (final relative in files) {
      final path = '${root.path}${Platform.pathSeparator}${relative.replaceAll(r'\', Platform.pathSeparator)}';
      final original = File(path);
      final backup = File('${original.path}.before_inventory_cleanup.bak');
      backup.writeAsBytesSync(original.readAsBytesSync(), flush: true);
      backups.add(backup);
    }
  } catch (error) {
    stderr.writeln('تعذر إنشاء النسخ الاحتياطية: $error');
    stderr.writeln('لم تبدأ مرحلة تعديل الملفات. راجع النسخ الاحتياطية التي تم إنشاؤها.');
    exitCode = 1;
    return;
  }

  try {
    for (final relative in files) {
      final path = '${root.path}${Platform.pathSeparator}${relative.replaceAll(r'\', Platform.pathSeparator)}';
      File(path).writeAsStringSync(changed[relative]!, flush: true);
    }
  } catch (error) {
    stderr.writeln('حدث خطأ أثناء الكتابة: $error');
    stderr.writeln('النسخ الأصلية محفوظة بامتداد .before_inventory_cleanup.bak');
    exitCode = 1;
    return;
  }

  stdout.writeln('تم تطبيق التنظيف على الملفات الخمسة بنجاح.');
  stdout.writeln('تم إنشاء نسخة احتياطية لكل ملف بامتداد: .before_inventory_cleanup.bak');
  stdout.writeln('لم يتم حذف أو استبدال أي نسخة احتياطية سابقة.');
}
