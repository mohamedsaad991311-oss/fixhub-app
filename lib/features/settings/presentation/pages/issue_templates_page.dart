import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/settings_service.dart';
import '../../data/models/app_settings.dart';

class IssueTemplatesPage extends ConsumerWidget {
  const IssueTemplatesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('قائمة الأعطال السريعة')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editTemplate(context, ref, const []),
        icon: const Icon(Icons.add),
        label: const Text('إضافة عطل'),
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            Center(child: Text('تعذر تحميل الأعطال: $error')),
        data: (settings) {
          final templates = settings.issueTemplates;
          if (templates.isEmpty) {
            return const Center(
              child: Text('لا توجد أعطال محفوظة حتى الآن'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: templates.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = templates[index];
              return Card(
                child: ListTile(
                  title: Text(item.title),
                  subtitle: item.description?.trim().isNotEmpty == true
                      ? Text(item.description!)
                      : item.estimatedCost != null
                          ? Text('التكلفة التقديرية: ${item.estimatedCost}')
                          : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'تعديل',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _editTemplate(
                          context,
                          ref,
                          templates,
                          index: index,
                        ),
                      ),
                      IconButton(
                        tooltip: 'حذف',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deleteTemplate(
                          context,
                          ref,
                          templates,
                          index,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _editTemplate(
    BuildContext context,
    WidgetRef ref,
    List<IssueTemplate> templates, {
    int? index,
  }) async {
    final current = index == null ? null : templates[index];
    final titleController = TextEditingController(text: current?.title ?? '');
    final descriptionController =
        TextEditingController(text: current?.description ?? '');
    final costController = TextEditingController(
      text: current?.estimatedCost?.toString() ?? '',
    );

    final result = await showDialog<IssueTemplate>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(current == null ? 'إضافة عطل' : 'تعديل العطل'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'اسم العطل *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'الوصف (اختياري)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: costController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'التكلفة التقديرية (اختياري)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final title = titleController.text.trim();
              final costText = costController.text.trim();
              final cost = costText.isEmpty ? null : double.tryParse(costText);

              if (title.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('اكتب اسم العطل أولاً')),
                );
                return;
              }

              if (costText.isNotEmpty && (cost == null || cost < 0)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('أدخل تكلفة صحيحة')),
                );
                return;
              }

              Navigator.pop(
                dialogContext,
                IssueTemplate(
                  title: title,
                  description: descriptionController.text.trim().isEmpty
                      ? null
                      : descriptionController.text.trim(),
                  estimatedCost: cost,
                ),
              );
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    titleController.dispose();
    descriptionController.dispose();
    costController.dispose();

    if (result == null || !context.mounted) return;

    final duplicate = templates.asMap().entries.any(
          (entry) =>
              entry.key != index &&
              entry.value.title.trim().toLowerCase() ==
                  result.title.trim().toLowerCase(),
        );

    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('هذا العطل موجود بالفعل')),
      );
      return;
    }

    final updated = List<IssueTemplate>.from(templates);
    if (index == null) {
      updated.add(result);
    } else {
      updated[index] = result;
    }

    final saved = await ref
        .read(appSettingsNotifierProvider.notifier)
        .patch((settings) => settings.copyWith(issueTemplates: updated));

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved ? 'تم حفظ العطل' : 'تعذر حفظ العطل، حاول مرة أخرى',
        ),
      ),
    );
  }

  Future<void> _deleteTemplate(
    BuildContext context,
    WidgetRef ref,
    List<IssueTemplate> templates,
    int index,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف العطل'),
        content: Text('هل تريد حذف "${templates[index].title}" من القائمة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final updated = List<IssueTemplate>.from(templates)..removeAt(index);
    final saved = await ref
        .read(appSettingsNotifierProvider.notifier)
        .patch((settings) => settings.copyWith(issueTemplates: updated));

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(saved ? 'تم حذف العطل' : 'تعذر حذف العطل')),
    );
  }
}
