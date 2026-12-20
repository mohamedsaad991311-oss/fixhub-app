from pathlib import Path
import shutil
import sys

ROOT = Path(__file__).resolve().parent

PATCHES = {
    r"lib\features\inventory\presentation\pages\inventory_form_page.dart": [
        (
            "final fullName = '${_selectedBrand!.nameEn} $model';",
            "final fullName = _selectedBrand != null\n"
            "                        ? '${_selectedBrand!.nameEn} $model'\n"
            "                        : model;",
            1,
        ),
        (
            "decoration: _deco(scheme, label: 'المورد (اختياري)'),\n"
            "                        value: formState.supplierId,",
            "key: ValueKey(formState.supplierId),\n"
            "                        decoration: _deco(scheme, label: 'المورد (اختياري)'),\n"
            "                        initialValue: formState.supplierId,",
            1,
        ),
        (
            "if (v == null || v.trim().isEmpty)\n"
            "                          return 'الكمية مطلوبة';",
            "if (v == null || v.trim().isEmpty) {\n"
            "                          return 'الكمية مطلوبة';\n"
            "                        }",
            1,
        ),
    ],
    r"lib\features\inventory\presentation\pages\inventory_form_v2_page.dart": [
        (
            "if (mounted)\n"
            "        ScaffoldMessenger.of(context).showSnackBar(\n"
            "            SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));",
            "if (mounted) {\n"
            "        ScaffoldMessenger.of(context).showSnackBar(\n"
            "            SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));\n"
            "      }",
            1,
        ),
        (
            "DropdownButtonFormField<String>(\n"
            "                value: _selectedCategory,",
            "DropdownButtonFormField<String>(\n"
            "                key: ValueKey(_selectedCategory),\n"
            "                initialValue: _selectedCategory,",
            1,
        ),
        (
            "DropdownButtonFormField<String>(\n"
            "                value: _condition,",
            "DropdownButtonFormField<String>(\n"
            "                key: ValueKey(_condition),\n"
            "                initialValue: _condition,",
            1,
        ),
    ],
    r"lib\features\inventory\presentation\pages\inventory_list_page.dart": [
        (
            "if (state.isLoading)\n"
            "      return const Center(child: CircularProgressIndicator());",
            "if (state.isLoading) {\n"
            "      return const Center(child: CircularProgressIndicator());\n"
            "    }",
            1,
        ),
    ],
    r"lib\features\inventory\presentation\widgets\inventory_card.dart": [
        (
            "if (supplier.name.isEmpty)\n"
            "                                return const SizedBox.shrink();",
            "if (supplier.name.isEmpty) {\n"
            "                                return const SizedBox.shrink();\n"
            "                              }",
            1,
        ),
        (
            "  Color? _alertColor() {\n"
            "    if (item.quantity <= 0) return const Color(0xFFEF4444);\n"
            "    if (item.isLowStock) return const Color(0xFFF59E0B);\n"
            "    return null;\n"
            "  }",
            "  Color? _alertColor() {\n"
            "    if (item.quantity <= 0) {\n"
            "      return const Color(0xFFEF4444);\n"
            "    }\n"
            "    if (item.isLowStock) {\n"
            "      return const Color(0xFFF59E0B);\n"
            "    }\n"
            "    return null;\n"
            "  }",
            1,
        ),
        (
            "  (Color, Color) _colors() {\n"
            "    if (item.quantity <= 0)\n"
            "      return (\n"
            "        const Color(0xFFEF4444).withValues(alpha: 0.15),\n"
            "        const Color(0xFFEF4444)\n"
            "      );\n"
            "    if (item.isLowStock)\n"
            "      return (\n"
            "        const Color(0xFFF59E0B).withValues(alpha: 0.15),\n"
            "        const Color(0xFFF59E0B)\n"
            "      );\n"
            "    return (\n"
            "      const Color(0xFF10B981).withValues(alpha: 0.12),\n"
            "      const Color(0xFF10B981)\n"
            "    );\n"
            "  }",
            "  (Color, Color) _colors() {\n"
            "    if (item.quantity <= 0) {\n"
            "      return (\n"
            "        const Color(0xFFEF4444).withValues(alpha: 0.15),\n"
            "        const Color(0xFFEF4444)\n"
            "      );\n"
            "    }\n"
            "    if (item.isLowStock) {\n"
            "      return (\n"
            "        const Color(0xFFF59E0B).withValues(alpha: 0.15),\n"
            "        const Color(0xFFF59E0B)\n"
            "      );\n"
            "    }\n"
            "    return (\n"
            "      const Color(0xFF10B981).withValues(alpha: 0.12),\n"
            "      const Color(0xFF10B981)\n"
            "    );\n"
            "  }",
            1,
        ),
        (
            "  @override\n"
            "  Widget build(BuildContext context) {\n"
            "    final scheme = Theme.of(context).colorScheme;\n"
            "    final (Color bg, Color fg) = _colors();",
            "  @override\n"
            "  Widget build(BuildContext context) {\n"
            "    final (Color bg, Color fg) = _colors();",
            1,
        ),
    ],
    r"lib\features\inventory\presentation\widgets\inventory_filters_bar.dart": [
        (
            "                  value: filter.supplierId,",
            "                  key: ValueKey(filter.supplierId),\n"
            "                  initialValue: filter.supplierId,",
            1,
        ),
        (
            "            value: filter.brandName,",
            "            key: ValueKey(filter.brandName),\n"
            "            initialValue: filter.brandName,",
            1,
        ),
    ],
}

def main():
    prepared = []
    errors = []

    for relative_path, replacements in PATCHES.items():
        path = ROOT / relative_path
        if not path.is_file():
            errors.append(f"ملف غير موجود: {relative_path}")
            continue

        original = path.read_text(encoding="utf-8")
        updated = original

        for old, new, expected_count in replacements:
            actual_count = updated.count(old)
            if actual_count != expected_count:
                errors.append(
                    f"{relative_path}: لم أجد النص المتوقع بالعدد {expected_count} "
                    f"(وجدت {actual_count}). لم يتم تعديل أي ملف."
                )
                break
            updated = updated.replace(old, new, expected_count)

        if updated != original:
            prepared.append((path, original, updated))

    if errors:
        print("\n".join(errors))
        print("\nتم إيقاف العملية دون تعديل أي ملف.")
        return 1

    for path, original, updated in prepared:
        backup = path.with_name(path.name + ".before_inventory_cleanup.bak")
        if backup.exists():
            print(f"نسخة احتياطية موجودة بالفعل: {backup.name}")
            print("تم إيقاف العملية دون تعديل أي ملف.")
            return 1

    for path, original, updated in prepared:
        backup = path.with_name(path.name + ".before_inventory_cleanup.bak")
        shutil.copy2(path, backup)
        path.write_text(updated, encoding="utf-8", newline="")

    print("تم تطبيق التعديلات على الملفات الخمسة بنجاح.")
    print("تم إنشاء نسخة احتياطية بجوار كل ملف أصلي.")
    print("التغييرات: إصلاح اسم الموديل بدون ماركة، تحديث Dropdown initialValue مع مفاتيح إعادة البناء، وتنظيف التحذيرات المحددة.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
