import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/supabase_service.dart';

class SimpleSupplier {
  final String id;
  final String name;

  SimpleSupplier({required this.id, required this.name});

  factory SimpleSupplier.fromJson(Map<String, dynamic> json) {
    return SimpleSupplier(
      id: json['id'].toString(),
      name: json['name'] as String? ?? 'بدون اسم',
    );
  }
}

final suppliersProvider = FutureProvider<List<SimpleSupplier>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final data = await client.from('الموردون').select('id, name');
    return (data as List).map((e) => SimpleSupplier.fromJson(e)).toList();
  } catch (e) {
    if (kDebugMode) print('Error fetching suppliers: $e');
    return [];
  }
});

/// إضافة مورد جديد بالاسم فقط وإرجاع الـ id بتاعه (أو إرجاع الموجود لو متكرر)
Future<SimpleSupplier?> quickAddSupplier(
  WidgetRef ref,
  String rawName,
) async {
  final name = rawName.trim();
  if (name.isEmpty) return null;
  final client = ref.read(supabaseClientProvider);

  final existing = await client
      .from('الموردون')
      .select('id, name')
      .ilike('name', name)
      .maybeSingle();

  if (existing != null) {
    return SimpleSupplier.fromJson(existing);
  }

  final inserted = await client
      .from('الموردون')
      .insert({'name': name})
      .select('id, name')
      .single();

  ref.invalidate(suppliersProvider);
  return SimpleSupplier.fromJson(inserted);
}
