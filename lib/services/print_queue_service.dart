import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PrintQueueService {
  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _channel;
  Timer? _pollTimer;
  bool _isProcessing = false;

  /// ??????? ?? ???????? ?????? ??? ????? ?????????
  Future<void> sendPrintJob({
    required String workshopId,
    required String receiptType, // 'center' ?? 'trade'
    required Map<String, dynamic> payload,
  }) async {
    await _supabase.from('print_jobs').insert({
      'workshop_id': workshopId,
      'receipt_type': receiptType,
      'payload': payload,
      'status': 'pending',
    });
  }

  /// ??????? ??? ???? Windows ??? ??? ????? ???????
  void startListeningOnWindows({
    required String workshopId,
    required Future<void> Function(
      String receiptType,
      Map<String, dynamic> payload,
    ) onPrint,
  }) {
    if (kIsWeb || !Platform.isWindows) return;

    debugPrint('??? [PrintQueue] Started listening for workshop: $workshopId');

    // 1. ???? ?? ????? pending ?????? ?????? ??? ?? ??????? ????
    _processPendingJobs(workshopId: workshopId, onPrint: onPrint);

    // 2. ??? ??????? ?? 5 ????? ?? ???? ??? Realtime
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _processPendingJobs(workshopId: workshopId, onPrint: onPrint);
    });

    // 3. ???????? ?????? ??? Realtime
    _channel?.unsubscribe();
    _channel = _supabase
        .channel('print_jobs_$workshopId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'print_jobs',
          callback: (PostgresChangePayload payload) async {
            final Map<String, dynamic> row = payload.newRecord;
            if (row['workshop_id']?.toString() != workshopId) return;
            if (row['status'] != 'pending') return;
            await _handleSingleJob(row, onPrint);
          },
        )
        .subscribe((status, error) {
      debugPrint('??? [PrintQueue] Realtime status: $status | error: $error');
    });
  }

  Future<void> _processPendingJobs({
    required String workshopId,
    required Future<void> Function(
      String receiptType,
      Map<String, dynamic> payload,
    ) onPrint,
  }) async {
    if (_isProcessing) return;
    _isProcessing = true;
    try {
      final rows = await _supabase
          .from('print_jobs')
          .select()
          .eq('workshop_id', workshopId)
          .eq('status', 'pending')
          .order('created_at', ascending: true);

      for (final row in List<Map<String, dynamic>>.from(rows)) {
        await _handleSingleJob(row, onPrint);
      }
    } catch (e) {
      debugPrint('??? [PrintQueue] Error fetching pending jobs: $e');
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _handleSingleJob(
    Map<String, dynamic> row,
    Future<void> Function(
      String receiptType,
      Map<String, dynamic> payload,
    ) onPrint,
  ) async {
    final dynamic jobId = row['id'];
    debugPrint('??? [PrintQueue] Printing job: $jobId (${row['receipt_type']})');
    try {
      await _supabase
          .from('print_jobs')
          .update({'status': 'printing'}).eq('id', jobId);

      await onPrint(
        row['receipt_type'].toString(),
        Map<String, dynamic>.from(row['payload'] as Map),
      );

      await _supabase.from('print_jobs').update({
        'status': 'done',
        'printed_at': DateTime.now().toIso8601String(),
      }).eq('id', jobId);
      debugPrint('? [PrintQueue] Job $jobId printed successfully!');
    } catch (e, st) {
      debugPrint('? [PrintQueue] Job $jobId FAILED: $e\n$st');
      try {
        await _supabase
            .from('print_jobs')
            .update({'status': 'failed'}).eq('id', jobId);
      } catch (_) {}
    }
  }

  void dispose() {
    _pollTimer?.cancel();
    _channel?.unsubscribe();
  }
}