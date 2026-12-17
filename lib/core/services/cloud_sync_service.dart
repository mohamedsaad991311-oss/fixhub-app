// lib/core/services/cloud_sync_service.dart

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';
import 'storage_service.dart';
import 'supabase_service.dart';

/// BACKUP FILE

class BackupFile {
  const BackupFile({
    required this.name,
    required this.path,
    required this.createdAt,
    required this.sizeBytes,
  });

  final String name;
  final String path;
  final DateTime createdAt;
  final int sizeBytes;

  String get sizeFormatted {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

/// BACKUP RESULT

class BackupResult {
  const BackupResult({
    required this.success,
    this.file,
    this.error,
  });

  final bool success;
  final BackupFile? file;
  final String? error;

  factory BackupResult.failure(String error) =>
      BackupResult(success: false, error: error);
}

/// CLOUD SYNC SERVICE

class CloudSyncService {
  CloudSyncService({
    required SupabaseClient client,
    required AuthService authService,
    required StorageService storageService,
  })  : _client = client,
        _authService = authService,
        _storage = storageService;

  final SupabaseClient _client;
  final AuthService _authService;
  final StorageService _storage;

  static const List<String> _tables = [
    'tenants',
    'staff',
    'suppliers',
    'inventory',
    'receipts',
    'receipt_status_history',
    'tracking_tokens',
    'supplier_invoices',
    'supplier_payments',
    'supplier_returns',
    'expenses',
    'inventory_movements',
    'activity_log',
    'settings',
    'active_devices',
  ];

  static const String _backupVersion = '1.0';
  static const int _maxBackupBytes = 100 * 1024 * 1024;

  // ─────────────────────────────────────────────
  // TENANT PATH VALIDATION
  // ─────────────────────────────────────────────

  bool _isValidTenantPath(String path, String tenantId) {
    if (path.isEmpty ||
        path.trim() != path ||
        path.contains('\\') ||
        path.contains('\u0000')) {
      return false;
    }

    final segments = path.split('/');

    if (segments.length != 2) return false;
    if (segments[0] != tenantId) return false;

    final fileName = segments[1];

    if (fileName.isEmpty ||
        fileName == '.' ||
        fileName == '..' ||
        !fileName.toLowerCase().endsWith('.json')) {
      return false;
    }

    return true;
  }

  // ─────────────────────────────────────────────
  // CREATE BACKUP
  // ─────────────────────────────────────────────

  Future<BackupResult> createBackup() async {
    try {
      final tenantId = await _authService.getUserTenantId();

      if (tenantId == null || tenantId.isEmpty) {
        return BackupResult.failure('لا يوجد متجر مرتبط بالمستخدم');
      }

      final tablesData = await _collectAllTables(tenantId);

      final backup = <String, dynamic>{
        'version': _backupVersion,
        'exported_at': DateTime.now().toIso8601String(),
        'tenant_id': tenantId,
        'tables': tablesData,
      };

      final jsonStr = jsonEncode(backup);
      final bytes = Uint8List.fromList(utf8.encode(jsonStr));

      if (bytes.length > _maxBackupBytes) {
        final mb = (bytes.length / (1024 * 1024)).toStringAsFixed(1);

        return BackupResult.failure(
          'حجم النسخة ($mb MB) يتجاوز الحد الأقصى (100 MB)',
        );
      }

      final now = DateTime.now();

      final fileName =
          'fixhub_backup_${now.year}${_pad(now.month)}${_pad(now.day)}_'
          '${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}.json';

      final result = await _storage.uploadBackup(
        tenantId: tenantId,
        fileName: fileName,
        bytes: bytes,
      );

      if (!result.success || result.path == null) {
        return BackupResult.failure(result.error ?? 'فشل رفع النسخة');
      }

      if (!_isValidTenantPath(result.path!, tenantId)) {
        return BackupResult.failure('مسار النسخة الناتج غير صالح');
      }

      return BackupResult(
        success: true,
        file: BackupFile(
          name: fileName,
          path: result.path!,
          createdAt: now,
          sizeBytes: bytes.length,
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        print('CloudSyncService.createBackup error: $e');
      }

      return BackupResult.failure(
        'حدث خطأ أثناء إنشاء النسخة: $e',
      );
    }
  }

  // ─────────────────────────────────────────────
  // COLLECT TENANT DATA
  // ─────────────────────────────────────────────

  Future<Map<String, List<Map<String, dynamic>>>> _collectAllTables(
    String tenantId,
  ) async {
    final result = <String, List<Map<String, dynamic>>>{};

    for (final table in _tables) {
      try {
        dynamic data;

        if (table == 'tenants') {
          data = await _client.from(table).select().eq('id', tenantId);
        } else if (table == 'receipt_status_history' ||
            table == 'tracking_tokens') {
          final receiptIds = (result['receipts'] ?? [])
              .map((row) => row['id'])
              .whereType<String>()
              .toList();

          if (receiptIds.isEmpty) {
            result[table] = [];
            continue;
          }

          data = await _client
              .from(table)
              .select()
              .inFilter('receipt_id', receiptIds);
        } else {
          data = await _client.from(table).select().eq('tenant_id', tenantId);
        }

        result[table] = (data as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } catch (e) {
        if (kDebugMode) {
          print('Collect table "$table" error: $e');
        }

        throw StateError(
          'فشل جمع بيانات الجدول $table: $e',
        );
      }
    }

    return result;
  }

  // ─────────────────────────────────────────────
  // LIST BACKUPS
  // ─────────────────────────────────────────────

  Future<List<BackupFile>> listCloudBackups() async {
    try {
      final tenantId = await _authService.getUserTenantId();

      if (tenantId == null || tenantId.isEmpty) {
        return const [];
      }

      final files = await _storage.listFiles(
        bucket: StorageBucket.backups,
        folder: tenantId,
        limit: 100,
      );

      final backups = <BackupFile>[];

      for (final f in files) {
        if (!f.name.toLowerCase().endsWith('.json')) continue;

        final path = '$tenantId/${f.name}';

        if (!_isValidTenantPath(path, tenantId)) continue;

        final createdAt = _parseDateTime(f.createdAt) ??
            _parseDateTime(f.updatedAt) ??
            DateTime.now();

        final sizeBytes = ((f.metadata?['size'] as num?)?.toInt()) ?? 0;

        backups.add(
          BackupFile(
            name: f.name,
            path: path,
            createdAt: createdAt,
            sizeBytes: sizeBytes,
          ),
        );
      }

      backups.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      return backups;
    } catch (e) {
      if (kDebugMode) {
        print('CloudSyncService.listCloudBackups error: $e');
      }

      return const [];
    }
  }

  // ─────────────────────────────────────────────
  // DOWNLOAD BACKUP
  // ─────────────────────────────────────────────

  Future<Uint8List?> downloadBackup(String path) async {
    try {
      final tenantId = await _authService.getUserTenantId();

      if (tenantId == null ||
          tenantId.isEmpty ||
          !_isValidTenantPath(path, tenantId)) {
        if (kDebugMode) {
          print('Download rejected: invalid tenant backup path');
        }
        return null;
      }

      final data =
          await _client.storage.from(StorageBucket.backups.name).download(path);

      if (data.length > _maxBackupBytes) {
        if (kDebugMode) {
          print('Download rejected: backup exceeds maximum size');
        }
        return null;
      }

      return data;
    } catch (e) {
      if (kDebugMode) {
        print('CloudSyncService.downloadBackup error: $e');
      }

      return null;
    }
  }

  // ─────────────────────────────────────────────
  // DELETE BACKUP
  // ─────────────────────────────────────────────

  Future<bool> deleteCloudBackup(String path) async {
    try {
      final tenantId = await _authService.getUserTenantId();

      if (tenantId == null ||
          tenantId.isEmpty ||
          !_isValidTenantPath(path, tenantId)) {
        return false;
      }

      return await _storage.deleteFile(
        bucket: StorageBucket.backups,
        path: path,
      );
    } catch (e) {
      if (kDebugMode) {
        print('CloudSyncService.deleteCloudBackup error: $e');
      }

      return false;
    }
  }

  // ─────────────────────────────────────────────
  // VALIDATE BACKUP DATA
  // ─────────────────────────────────────────────

  Map<String, List<Map<String, dynamic>>>? _validateBackupData(
    Map<String, dynamic> rawTables,
    String tenantId,
  ) {
    final validated = <String, List<Map<String, dynamic>>>{};

    // Require all expected tables.
    for (final table in _tables) {
      final rawRows = rawTables[table];

      if (rawRows is! List) {
        throw FormatException(
          'الجدول مفقود أو غير صالح: $table',
        );
      }

      final rows = <Map<String, dynamic>>[];

      for (final rawRow in rawRows) {
        if (rawRow is! Map) {
          throw FormatException(
            'سجل غير صالح في الجدول: $table',
          );
        }

        rows.add(Map<String, dynamic>.from(rawRow));
      }

      validated[table] = rows;
    }

    // Validate tenant ownership.
    for (final table in _tables) {
      for (final row in validated[table]!) {
        if (table == 'tenants') {
          if (row['id'] != tenantId) {
            throw FormatException(
              'سجل متجر غير مطابق لهوية المستخدم',
            );
          }
        } else if (table == 'receipt_status_history' ||
            table == 'tracking_tokens') {
          continue;
        } else {
          if (row['tenant_id'] != tenantId) {
            throw FormatException(
              'سجل تابع لمتجر آخر أو بلا tenant_id في $table',
            );
          }
        }
      }
    }

    // Validate receipt relations.
    final receiptIds = validated['receipts']!
        .map((row) => row['id'])
        .whereType<String>()
        .toSet();

    for (final table in [
      'receipt_status_history',
      'tracking_tokens',
    ]) {
      for (final row in validated[table]!) {
        final receiptId = row['receipt_id'];

        if (receiptId is! String || !receiptIds.contains(receiptId)) {
          throw FormatException(
            'ارتباط إيصال غير صالح في الجدول $table',
          );
        }
      }
    }

    // Validate supplier relations.
    final supplierIds = validated['suppliers']!
        .map((row) => row['id'])
        .whereType<String>()
        .toSet();

    for (final row in validated['inventory']!) {
      final supplierId = row['supplier_id'];

      if (supplierId != null &&
          (supplierId is! String || !supplierIds.contains(supplierId))) {
        throw FormatException(
          'مورد غير صالح في جدول المخزون',
        );
      }
    }

    final invoiceRows = validated['supplier_invoices']!;
    final invoiceById = <String, Map<String, dynamic>>{};

    for (final row in invoiceRows) {
      final id = row['id'];

      if (id is! String) {
        throw FormatException(
          'معرف فاتورة غير صالح',
        );
      }

      invoiceById[id] = row;

      final supplierId = row['supplier_id'];

      if (supplierId != null &&
          (supplierId is! String || !supplierIds.contains(supplierId))) {
        throw FormatException(
          'مورد غير صالح في فواتير الموردين',
        );
      }
    }

    for (final table in [
      'supplier_payments',
      'supplier_returns',
    ]) {
      for (final row in validated[table]!) {
        final supplierId = row['supplier_id'];
        final invoiceId = row['invoice_id'];

        if (supplierId != null &&
            (supplierId is! String || !supplierIds.contains(supplierId))) {
          throw FormatException(
            'مورد غير صالح في الجدول $table',
          );
        }

        if (invoiceId != null) {
          if (invoiceId is! String || !invoiceById.containsKey(invoiceId)) {
            throw FormatException(
              'فاتورة غير صالحة في الجدول $table',
            );
          }

          final invoiceSupplierId = invoiceById[invoiceId]!['supplier_id'];

          if (supplierId != null &&
              invoiceSupplierId != null &&
              supplierId != invoiceSupplierId) {
            throw FormatException(
              'المورد لا يطابق الفاتورة في الجدول $table',
            );
          }
        }
      }
    }

    return validated;
  }

  // ─────────────────────────────────────────────
  // RESTORE BACKUP
  // ─────────────────────────────────────────────

  Future<BackupResult> restoreBackup(String path) async {
    try {
      final tenantId = await _authService.getUserTenantId();

      if (tenantId == null || tenantId.isEmpty) {
        return BackupResult.failure(
          'لا يوجد متجر مرتبط بالمستخدم الحالي',
        );
      }

      if (!_isValidTenantPath(path, tenantId)) {
        return BackupResult.failure(
          'مسار النسخة لا يخص المتجر الحالي',
        );
      }

      final bytes = await downloadBackup(path);

      if (bytes == null) {
        return BackupResult.failure(
          'فشل تحميل النسخة أو تجاوزت الحد المسموح',
        );
      }

      final jsonStr = utf8.decode(bytes);
      final decoded = jsonDecode(jsonStr);

      if (decoded is! Map<String, dynamic>) {
        return BackupResult.failure(
          'صيغة ملف النسخة غير صالحة',
        );
      }

      final backup = decoded;

      final version = backup['version'];

      if (version is! String || !version.startsWith('1.')) {
        return BackupResult.failure(
          'إصدار النسخة غير مدعوم: $version',
        );
      }

      if (backup['tenant_id'] != tenantId) {
        return BackupResult.failure(
          'هذه النسخة لا تخص المتجر الحالي',
        );
      }

      final rawTables = backup['tables'];

      if (rawTables is! Map<String, dynamic>) {
        return BackupResult.failure(
          'النسخة تالفة أو لا تحتوي على الجداول المطلوبة',
        );
      }

      // Validate every table and relationship before writing.
      final tables = _validateBackupData(
        rawTables,
        tenantId,
      );

      if (tables == null) {
        return BackupResult.failure(
          'تعذر التحقق من بيانات النسخة',
        );
      }

      // Restore in dependency order.
      for (final table in _tables) {
        final rows = tables[table]!;

        if (rows.isEmpty) continue;

        try {
          await _client.from(table).upsert(rows);
        } catch (e) {
          if (kDebugMode) {
            print('Restore table "$table" error: $e');
          }

          return BackupResult.failure(
            'فشل استرجاع الجدول $table. '
            'قد تكون بعض الجداول السابقة قد استُرجعت بالفعل. '
            'التفاصيل: $e',
          );
        }
      }

      return BackupResult(success: true);
    } catch (e) {
      if (kDebugMode) {
        print('CloudSyncService.restoreBackup error: $e');
      }

      return BackupResult.failure(
        'حدث خطأ أثناء الاسترجاع: $e',
      );
    }
  }

  // ─────────────────────────────────────────────
  // LOCAL BACKUP
  // ─────────────────────────────────────────────

  Future<File?> createLocalBackup() async {
    try {
      final tenantId = await _authService.getUserTenantId();

      if (tenantId == null || tenantId.isEmpty) {
        return null;
      }

      final tablesData = await _collectAllTables(tenantId);

      final backup = <String, dynamic>{
        'version': _backupVersion,
        'exported_at': DateTime.now().toIso8601String(),
        'tenant_id': tenantId,
        'tables': tablesData,
      };

      final jsonStr = jsonEncode(backup);

      final bytes = utf8.encode(jsonStr);

      if (bytes.length > _maxBackupBytes) {
        return null;
      }

      final dir = await getApplicationDocumentsDirectory();

      final backupDir = Directory(
        '${dir.path}/fixhub_backups',
      );

      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      final now = DateTime.now();

      final fileName =
          'fixhub_local_${now.year}${_pad(now.month)}${_pad(now.day)}_'
          '${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}.json';

      final file = File(
        '${backupDir.path}/$fileName',
      );

      await file.writeAsString(jsonStr);

      return file;
    } catch (e) {
      if (kDebugMode) {
        print('CloudSyncService.createLocalBackup error: $e');
      }

      return null;
    }
  }

  // ─────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────

  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _pad(int n) => n.toString().padLeft(2, '0');
}

// ─────────────────────────────────────────────
// RIVERPOD PROVIDER
// ─────────────────────────────────────────────

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final authService = ref.watch(authServiceProvider);
  final storageService = ref.watch(storageServiceProvider);

  return CloudSyncService(
    client: client,
    authService: authService,
    storageService: storageService,
  );
});
