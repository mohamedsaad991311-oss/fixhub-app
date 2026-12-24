import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateChecker {
  static const String _repo = 'mohamedsaad991311-oss/fixhub-app';
  static const String _apiUrl =
      'https://api.github.com/repos/$_repo/releases/latest';

  static Future<void> checkForUpdate(BuildContext context) async {
    try {
      // 1. رقم الإصدار الحالي على جهاز العميل
      final info = await PackageInfo.fromPlatform();
      final currentVersion = info.version; // مثال: 1.0.2

      // 2. جلب آخر إصدار من GitHub
      final response = await http
          .get(Uri.parse(_apiUrl))
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] ?? '').toString(); // مثال: v1.0.3
      final latestVersion = rawTag.replaceFirst(RegExp(r'^[vV]'), '').trim();

      if (latestVersion.isEmpty) return;

      // 3. مقارنة الإصدارين
      if (_isNewerVersion(latestVersion, currentVersion)) {
        String downloadUrl =
            'https://mohamedsaad991311-oss.github.io/fixhub-app/';
        final assets = (data['assets'] as List<dynamic>?) ?? [];

        // تحديد الامتداد المطلوب حسب النظام (Windows -> .exe | Android -> .apk)
        final targetExt = (!kIsWeb && Platform.isWindows) ? '.exe' : '.apk';

        for (final asset in assets) {
          final name = (asset['name'] ?? '').toString().toLowerCase();
          if (name.endsWith(targetExt)) {
            downloadUrl = asset['browser_download_url'].toString();
            break;
          }
        }

        if (!context.mounted) return;
        _showUpdateDialog(
          context,
          latestVersion: latestVersion,
          notes: (data['body'] ?? '').toString(),
          downloadUrl: downloadUrl,
        );
      }
    } catch (_) {
      // لو مفيش إنترنت أو حصل خطأ، نكمل عادي من غير ما نوقف التطبيق
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    final lParts = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final cParts = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();

    for (var i = 0; i < 3; i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  static void _showUpdateDialog(
    BuildContext context, {
    required String latestVersion,
    required String notes,
    required String downloadUrl,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: Text('تحديث جديد متاح ($latestVersion)'),
        content: Text(
          notes.trim().isNotEmpty
              ? notes.trim()
              : 'تم إصدار نسخة جديدة من تطبيق تكة - TAKKA بمميزات وتحسينات أحدث.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('لاحقاً'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final uri = Uri.parse(downloadUrl);
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            child: const Text('تحديث الآن'),
          ),
        ],
      ),
    );
  }
}
