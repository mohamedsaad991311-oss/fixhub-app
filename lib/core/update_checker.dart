import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final String notes;
  final String downloadUrl;

  const UpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.notes,
    required this.downloadUrl,
  });
}

class UpdateChecker {
  static const String _repo = 'mohamedsaad991311-oss/fixhub-app';
  static const String _apiUrl =
      'https://api.github.com/repos/$_repo/releases/latest';

  /// يرجّع بيانات التحديث لو في نسخة أحدث، أو null لو التطبيق محدث أو مفيش إنترنت
  static Future<UpdateInfo?> getAvailableUpdate() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentVersion = info.version;

      final response = await http
          .get(Uri.parse(_apiUrl))
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] ?? '').toString();
      final latestVersion = rawTag.replaceFirst(RegExp(r'^[vV]'), '').trim();

      if (latestVersion.isEmpty) return null;
      if (!_isNewerVersion(latestVersion, currentVersion)) return null;

      String downloadUrl = 'https://github.com/$_repo/releases/latest';
      final assets = (data['assets'] as List<dynamic>?) ?? [];
      final targetExt = (!kIsWeb && Platform.isWindows) ? '.exe' : '.apk';

      for (final asset in assets) {
        final name = (asset['name'] ?? '').toString().toLowerCase();
        if (name.endsWith(targetExt)) {
          downloadUrl = asset['browser_download_url'].toString();
          break;
        }
      }

      return UpdateInfo(
        currentVersion: currentVersion,
        latestVersion: latestVersion,
        notes: (data['body'] ?? '').toString().trim(),
        downloadUrl: downloadUrl,
      );
    } catch (_) {
      return null;
    }
  }

  /// للاستخدام اليدوي من زر "تحديث البرنامج" داخل الإعدادات
  static Future<void> checkForUpdate(BuildContext context) async {
    final update = await getAvailableUpdate();
    if (!context.mounted) return;

    if (update == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أنت على أحدث إصدار بالفعل.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تحديث جديد متاح (${update.latestVersion})'),
        content: Text(
          update.notes.isNotEmpty
              ? update.notes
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
              await launchUrl(
                Uri.parse(update.downloadUrl),
                mode: LaunchMode.externalApplication,
              );
            },
            child: const Text('تحميل التحديث'),
          ),
        ],
      ),
    );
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
}
