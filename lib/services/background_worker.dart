import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import '../models/landmark.dart';
import '../models/visit_record.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('api_key') ?? '21201316';
      final apiService = ApiService();

      if (taskName == BackgroundWorker.taskPollJobStatus) {
        final jobId = inputData?['job_id'] as int?;
        final recordId = inputData?['record_id'] as String?;
        final landmarkId = inputData?['landmark_id'] as int?;
        final userLat = (inputData?['user_lat'] as num?)?.toDouble() ?? 23.7734542;
        final userLon = (inputData?['user_lon'] as num?)?.toDouble() ?? 90.4244838;

        if (jobId != null && recordId != null && landmarkId != null) {
          final jobStatus = await apiService.getJobStatus(key: apiKey, jobId: jobId);
          if (jobStatus.isDone) {
            await BackgroundWorker._resolveVisitRecord(
              prefs: prefs,
              recordId: recordId,
              landmarkId: landmarkId,
              jobId: jobId,
              distance: jobStatus.distance,
              userLat: userLat,
              userLon: userLon,
            );
            return true;
          }
        }
        return false; // Retry later via Workmanager backoff
      } else if (taskName == BackgroundWorker.taskSyncOfflineQueue) {
        await BackgroundWorker.syncOfflineQueueInternal(
          prefs: prefs,
          apiKey: apiKey,
          apiService: apiService,
        );
        return true;
      }
    } catch (_) {
      return false; // Retry on failure
    }
    return true;
  });
}

class BackgroundWorker {
  static const String taskPollJobStatus = 'com.example.midterm.pollJobStatus';
  static const String taskSyncOfflineQueue = 'com.example.midterm.syncOfflineQueue';

  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)) {
        await Workmanager().initialize(
          callbackDispatcher,
        );
        _isInitialized = true;
      }
    } catch (_) {
      // Safely ignore in unit/widget test environments or unsupported platforms
    }
  }

  static Future<void> registerJobPollingTask({
    required int jobId,
    required String recordId,
    required int landmarkId,
    required double userLat,
    required double userLon,
  }) async {
    try {
      if (!_isInitialized) await initialize();
      final uniqueKey = 'poll_job_${jobId}_$recordId';

      await Workmanager().registerOneOffTask(
        uniqueKey,
        taskPollJobStatus,
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(seconds: 10),
        inputData: {
          'job_id': jobId,
          'record_id': recordId,
          'landmark_id': landmarkId,
          'user_lat': userLat,
          'user_lon': userLon,
        },
      );
    } catch (_) {}
  }

  static Future<void> registerSyncOfflineQueueTask() async {
    try {
      if (!_isInitialized) await initialize();
      const uniqueKey = 'sync_offline_queue_task';

      await Workmanager().registerOneOffTask(
        uniqueKey,
        taskSyncOfflineQueue,
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(seconds: 15),
      );
    } catch (_) {}
  }

  static double _calculateHaversineDistance(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295;
    final a = 0.5 - cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742000 * asin(sqrt(a));
  }

  static Future<void> _resolveVisitRecord({
    required SharedPreferences prefs,
    required String recordId,
    required int landmarkId,
    required int jobId,
    required double? distance,
    required double userLat,
    required double userLon,
  }) async {
    // 1. Update visit_history
    final historyJsonStr = prefs.getString('visit_history');
    if (historyJsonStr != null && historyJsonStr.isNotEmpty) {
      final List decodedList = jsonDecode(historyJsonStr);
      final history = decodedList.map((e) => VisitRecord.fromJson(e as Map<String, dynamic>)).toList();

      final idx = history.indexWhere((r) => r.id == recordId);
      if (idx != -1) {
        final landmarkLat = (decodedList[idx]['landmark_lat'] as num?)?.toDouble() ?? userLat;
        final landmarkLon = (decodedList[idx]['landmark_lon'] as num?)?.toDouble() ?? userLon;
        final dist = distance ?? _calculateHaversineDistance(userLat, userLon, landmarkLat, landmarkLon);

        history[idx] = history[idx].copyWith(
          status: 'completed',
          distance: dist,
        );

        await prefs.setString('visit_history', jsonEncode(history.map((r) => r.toJson()).toList()));

        // 2. Update cached_landmarks
        final landmarksJsonStr = prefs.getString('cached_landmarks');
        if (landmarksJsonStr != null && landmarksJsonStr.isNotEmpty) {
          final List lmDecodedList = jsonDecode(landmarksJsonStr);
          final landmarks = lmDecodedList.map((e) => Landmark.fromJson(e as Map<String, dynamic>)).toList();

          final lmIdx = landmarks.indexWhere((l) => l.id == landmarkId);
          if (lmIdx != -1) {
            final lm = landmarks[lmIdx];
            final newVisitCount = lm.visitCount + 1;
            final newAvgDist = lm.avgDistance == 0
                ? dist
                : (lm.avgDistance * lm.visitCount + dist) / newVisitCount;

            landmarks[lmIdx] = lm.copyWith(
              visitCount: newVisitCount,
              avgDistance: newAvgDist,
            );

            await prefs.setString('cached_landmarks', jsonEncode(landmarks.map((l) => l.toJson()).toList()));
          }
        }
      }
    }
  }

  static Future<void> syncOfflineQueueInternal({
    required SharedPreferences prefs,
    required String apiKey,
    required ApiService apiService,
  }) async {
    final queueJsonStr = prefs.getString('offline_queue');
    if (queueJsonStr == null || queueJsonStr.isEmpty) return;

    final List decodedQueue = jsonDecode(queueJsonStr);
    final queue = decodedQueue.map((e) => VisitRecord.fromJson(e as Map<String, dynamic>)).toList();

    if (queue.isEmpty) return;

    final remainingQueue = <VisitRecord>[];

    for (final record in queue) {
      try {
        final job = await apiService.visitLandmark(
          key: apiKey,
          landmarkId: record.landmarkId,
          userLat: record.userLat,
          userLon: record.userLon,
        );

        if (job.isDone) {
          await _resolveVisitRecord(
            prefs: prefs,
            recordId: record.id,
            landmarkId: record.landmarkId,
            jobId: job.jobId,
            distance: job.distance,
            userLat: record.userLat,
            userLon: record.userLon,
          );
        } else {
          // Register polling task for returned job
          await registerJobPollingTask(
            jobId: job.jobId,
            recordId: record.id,
            landmarkId: record.landmarkId,
            userLat: record.userLat,
            userLon: record.userLon,
          );
        }
      } catch (_) {
        remainingQueue.add(record);
      }
    }

    await prefs.setString('offline_queue', jsonEncode(remainingQueue.map((r) => r.toJson()).toList()));
  }
}
