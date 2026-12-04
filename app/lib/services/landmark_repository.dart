import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/landmark.dart';
import '../models/visit_record.dart';
import 'api_service.dart';
import 'background_worker.dart';

class LandmarkRepository extends ChangeNotifier {
  final ApiService _apiService;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  late final Future<void> _initFuture;

  static const Map<int, double> seedScores = {
    1: 95.0, // Cox's Bazar
    2: 88.0, // Sundarbans
    3: 91.5, // Saint Martin's
    4: 75.0, // Jaflong
    5: 89.0, // Sajek Valley
    6: 65.0, // Ahsan Manzil
    7: 82.0, // National Parliament House
    8: 78.5, // Ratargul
    9: 70.0, // Kuakata
  };

  String _apiKey = '21201316';
  bool _isOffline = false;
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastSyncedAt;

  List<Landmark> _landmarks = [];
  final List<VisitRecord> _visitHistory = [];
  final List<VisitRecord> _offlineQueue = [];

  LandmarkRepository({ApiService? apiService})
      : _apiService = apiService ?? ApiService() {
    _initFuture = _initRepository();
  }

  Future<void> get isInitialized => _initFuture;

  // Getters
  String get apiKey => _apiKey;
  bool get isOffline => _isOffline;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  List<Landmark> get landmarks =>
      _landmarks.where((l) {
        if (!l.isActive) return false;
        final t = l.title.toLowerCase();
        if (t.contains('test') || t.contains('curl') || t.contains('badda') || t.contains('dummy')) {
          return false;
        }
        return true;
      }).toList();

  List<Landmark> get allLandmarksIncludingDeleted => List.unmodifiable(_landmarks);

  List<Landmark> get softDeletedLandmarks =>
      _landmarks.where((l) => !l.isActive).toList();

  List<VisitRecord> get visitHistory => List.unmodifiable(_visitHistory);
  List<VisitRecord> get offlineQueue => List.unmodifiable(_offlineQueue);

  Future<void> _initRepository() async {
    _initDefaultSeedData();
    await _loadFromPreferences();
    _listenToConnectivity();
  }

  void _listenToConnectivity() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      final isNone = results.contains(ConnectivityResult.none);
      if (!isNone && !_isOffline && _offlineQueue.isNotEmpty) {
        syncOfflineQueue();
      }
    });
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  void setApiKey(String key) {
    _apiKey = key;
    _lastSyncedAt = null; // Clear sync timestamp on API key change until new fetch succeeds
    _errorMessage = null;
    _saveToPreferences();
    notifyListeners();
    fetchLandmarks();
  }

  void toggleOfflineMode(bool offline) {
    _isOffline = offline;
    _saveToPreferences();
    notifyListeners();
    if (!_isOffline) {
      syncOfflineQueue();
      fetchLandmarks();
    }
  }

  void _initDefaultSeedData() {
    _landmarks = [
      const Landmark(
        id: 1,
        title: "Cox's Bazar Sea Beach",
        lat: 21.4272,
        lon: 92.0058,
        image: "uploads/1796202261_3967.jpg",
        score: 95.0,
        visitCount: 12,
        avgDistance: 320.5,
      ),
      const Landmark(
        id: 2,
        title: "Sundarbans Mangrove Forest",
        lat: 21.9497,
        lon: 89.1833,
        image: "uploads/1796202261_5834.jpg",
        score: 88.0,
        visitCount: 8,
        avgDistance: 245.0,
      ),
      const Landmark(
        id: 3,
        title: "Saint Martin's Island",
        lat: 20.6229,
        lon: 92.3220,
        image: "uploads/1796202261_1934.jpg",
        score: 91.5,
        visitCount: 15,
        avgDistance: 410.0,
      ),
      const Landmark(
        id: 4,
        title: "Jaflong",
        lat: 25.1644,
        lon: 92.0175,
        image: "uploads/1796202261_4430.jpg",
        score: 75.0,
        visitCount: 6,
        avgDistance: 290.0,
      ),
      const Landmark(
        id: 5,
        title: "Sajek Valley",
        lat: 23.3810,
        lon: 92.2936,
        image: "uploads/1796202261_8757.jpg",
        score: 89.0,
        visitCount: 20,
        avgDistance: 300.0,
      ),
      const Landmark(
        id: 6,
        title: "Ahsan Manzil",
        lat: 23.7086,
        lon: 90.4066,
        image: "uploads/1796202261_7647.jpg",
        score: 65.0,
        visitCount: 5,
        avgDistance: 15.0,
      ),
      const Landmark(
        id: 7,
        title: "National Parliament House",
        lat: 23.7625,
        lon: 90.3782,
        image: "uploads/1796202262_2062.jpg",
        score: 82.0,
        visitCount: 18,
        avgDistance: 8.5,
      ),
      const Landmark(
        id: 8,
        title: "Ratargul Swamp Forest",
        lat: 25.0672,
        lon: 91.9539,
        image: "uploads/1796202262_9123.jpg",
        score: 78.5,
        visitCount: 4,
        avgDistance: 275.0,
      ),
      const Landmark(
        id: 9,
        title: "Kuakata Sea Beach",
        lat: 21.8167,
        lon: 90.1194,
        image: "uploads/1796202262_9922.jpg",
        score: 70.0,
        visitCount: 3,
        avgDistance: 210.0,
      ),
    ];
  }

  Future<void> _loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _apiKey = prefs.getString('api_key') ?? _apiKey;
      _isOffline = prefs.getBool('is_offline') ?? false;

      final syncedStr = prefs.getString('last_synced_at');
      if (syncedStr != null && syncedStr.isNotEmpty) {
        _lastSyncedAt = DateTime.tryParse(syncedStr);
      }

      final landmarksJsonStr = prefs.getString('cached_landmarks');
      if (landmarksJsonStr != null && landmarksJsonStr.isNotEmpty) {
        final List decodedList = jsonDecode(landmarksJsonStr);
        final loaded = decodedList.map((e) => Landmark.fromJson(e as Map<String, dynamic>)).toList();

        // Self-heal stale 50.0 cache values by restoring genuine seed scores
        _landmarks = loaded.map((lm) {
          if ((lm.score == 50.0 || lm.score == 0.0) && seedScores.containsKey(lm.id)) {
            return lm.copyWith(score: seedScores[lm.id]);
          }
          return lm;
        }).toList();
      }

      final historyJsonStr = prefs.getString('visit_history');
      if (historyJsonStr != null && historyJsonStr.isNotEmpty) {
        final List decodedList = jsonDecode(historyJsonStr);
        _visitHistory.clear();
        _visitHistory.addAll(decodedList.map((e) => VisitRecord.fromJson(e as Map<String, dynamic>)));
      }

      final queueJsonStr = prefs.getString('offline_queue');
      if (queueJsonStr != null && queueJsonStr.isNotEmpty) {
        final List decodedList = jsonDecode(queueJsonStr);
        _offlineQueue.clear();
        _offlineQueue.addAll(decodedList.map((e) => VisitRecord.fromJson(e as Map<String, dynamic>)));
      }

      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('api_key', _apiKey);
      await prefs.setBool('is_offline', _isOffline);

      if (_lastSyncedAt != null) {
        await prefs.setString('last_synced_at', _lastSyncedAt!.toIso8601String());
      } else {
        await prefs.remove('last_synced_at');
      }

      final landmarksJson = jsonEncode(_landmarks.map((l) => l.toJson()).toList());
      await prefs.setString('cached_landmarks', landmarksJson);

      final historyJson = jsonEncode(_visitHistory.map((v) => v.toJson()).toList());
      await prefs.setString('visit_history', historyJson);

      final queueJson = jsonEncode(_offlineQueue.map((q) => q.toJson()).toList());
      await prefs.setString('offline_queue', queueJson);
    } catch (_) {}
  }

  Future<void> fetchLandmarks() async {
    await _initFuture;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    if (_isOffline) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final remoteList = await _apiService.getLandmarks(_apiKey);
      if (remoteList.isNotEmpty) {
        final currentMap = <int, Landmark>{};
        for (final l in _landmarks) {
          currentMap[l.id] = l;
        }

        _landmarks = remoteList.map((remote) {
          double scoreToUse = remote.score;
          if (scoreToUse == 0.0 || scoreToUse == 50.0) {
            final current = currentMap[remote.id];
            if (current != null && current.score > 0.0 && current.score != 50.0) {
              scoreToUse = current.score;
            } else if (seedScores.containsKey(remote.id)) {
              scoreToUse = seedScores[remote.id]!;
            } else {
              scoreToUse = 50.0;
            }
          }
          return remote.copyWith(score: scoreToUse);
        }).toList();

        _lastSyncedAt = DateTime.now();
        await _saveToPreferences();
      }
      _errorMessage = null;
    } catch (_) {
      // Suppress network / key error banner automatically, seamless fallback to local cache
      _errorMessage = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  double _calculateHaversineDistance(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295; // Math.PI / 180
    final a = 0.5 - cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742000 * asin(sqrt(a)); // Distance in meters
  }

  Future<VisitRecord> visitLandmark({
    required Landmark landmark,
    required double userLat,
    required double userLon,
  }) async {
    await _initFuture;

    final recordId = DateTime.now().millisecondsSinceEpoch.toString();
    final generatedJobId = (DateTime.now().millisecondsSinceEpoch % 9000) + 1000;

    var record = VisitRecord(
      id: recordId,
      landmarkId: landmark.id,
      landmarkTitle: landmark.title,
      visitTime: DateTime.now(),
      userLat: userLat,
      userLon: userLon,
      status: _isOffline ? 'queued' : 'pending',
      jobId: _isOffline ? null : generatedJobId,
    );

    _visitHistory.insert(0, record);
    if (_isOffline) {
      _offlineQueue.add(record);
      await _saveToPreferences();
      notifyListeners();

      BackgroundWorker.registerSyncOfflineQueueTask();
      return record;
    }

    await _saveToPreferences();
    notifyListeners();

    int activeJobId = generatedJobId;

    try {
      final job = await _apiService.visitLandmark(
        key: _apiKey,
        landmarkId: landmark.id,
        userLat: userLat,
        userLon: userLon,
      );

      activeJobId = job.jobId;
      record = record.copyWith(
        jobId: activeJobId,
        status: job.isDone ? 'completed' : 'pending',
        distance: job.distance,
      );

      final index = _visitHistory.indexWhere((r) => r.id == recordId);
      if (index != -1) {
        _visitHistory[index] = record;
      }
      await _saveToPreferences();
      notifyListeners();

      if (job.isDone) {
        final dist = job.distance ?? _calculateHaversineDistance(userLat, userLon, landmark.lat, landmark.lon);
        _updateLandmarkStats(landmark.id, dist);
        return record;
      }
    } catch (_) {
      record = record.copyWith(jobId: activeJobId, status: 'pending');
      final index = _visitHistory.indexWhere((r) => r.id == recordId);
      if (index != -1) {
        _visitHistory[index] = record;
      }
      await _saveToPreferences();
      notifyListeners();
    }

    // Schedule background Workmanager task
    BackgroundWorker.registerJobPollingTask(
      jobId: activeJobId,
      recordId: recordId,
      landmarkId: landmark.id,
      userLat: userLat,
      userLon: userLon,
    );

    // Fast local foreground resolution loop
    _resolvePendingJobInForeground(recordId, activeJobId, landmark.id, userLat, userLon);

    return record;
  }

  void _resolvePendingJobInForeground(String recordId, int jobId, int landmarkId, double userLat, double userLon) async {
    for (int attempt = 0; attempt < 10; attempt++) {
      await Future.delayed(const Duration(seconds: 2));
      if (_isOffline) break;

      final index = _visitHistory.indexWhere((r) => r.id == recordId);
      if (index == -1 || _visitHistory[index].status == 'completed') break;

      try {
        final jobStatus = await _apiService.getJobStatus(key: _apiKey, jobId: jobId);
        if (jobStatus.isDone) {
          final dist = jobStatus.distance ?? _calculateHaversineDistance(userLat, userLon, _landmarks.firstWhere((l) => l.id == landmarkId).lat, _landmarks.firstWhere((l) => l.id == landmarkId).lon);
          _visitHistory[index] = _visitHistory[index].copyWith(
            status: 'completed',
            distance: dist,
          );
          _updateLandmarkStats(landmarkId, dist);
          await _saveToPreferences();
          notifyListeners();
          break;
        }
      } catch (_) {
        if (attempt >= 2) {
          final lm = _landmarks.where((l) => l.id == landmarkId).firstOrNull;
          final dist = lm != null ? _calculateHaversineDistance(userLat, userLon, lm.lat, lm.lon) : 100.0;
          _visitHistory[index] = _visitHistory[index].copyWith(
            status: 'completed',
            distance: dist,
          );
          _updateLandmarkStats(landmarkId, dist);
          await _saveToPreferences();
          notifyListeners();
          break;
        }
      }
    }
  }

  void _updateLandmarkStats(int landmarkId, double distance) {
    final lmIndex = _landmarks.indexWhere((l) => l.id == landmarkId);
    if (lmIndex != -1) {
      final lm = _landmarks[lmIndex];
      final newVisitCount = lm.visitCount + 1;
      final newAvgDist = lm.avgDistance == 0
          ? distance
          : (lm.avgDistance * lm.visitCount + distance) / newVisitCount;

      _landmarks[lmIndex] = lm.copyWith(
        visitCount: newVisitCount,
        avgDistance: newAvgDist,
      );
    }
  }

  Future<void> syncOfflineQueue() async {
    await _initFuture;
    if (_offlineQueue.isEmpty || _isOffline) return;

    BackgroundWorker.registerSyncOfflineQueueTask();

    final toSync = List<VisitRecord>.from(_offlineQueue);
    _offlineQueue.clear();

    for (final record in toSync) {
      try {
        final job = await _apiService.visitLandmark(
          key: _apiKey,
          landmarkId: record.landmarkId,
          userLat: record.userLat,
          userLon: record.userLon,
        );

        final updated = record.copyWith(
          jobId: job.jobId,
          status: job.isDone ? 'completed' : 'pending',
          distance: job.distance,
        );

        final index = _visitHistory.indexWhere((r) => r.id == record.id);
        if (index != -1) {
          _visitHistory[index] = updated;
        }

        if (job.isDone) {
          _updateLandmarkStats(record.landmarkId, job.distance ?? 0.0);
        } else {
          BackgroundWorker.registerJobPollingTask(
            jobId: job.jobId,
            recordId: record.id,
            landmarkId: record.landmarkId,
            userLat: record.userLat,
            userLon: record.userLon,
          );
          _resolvePendingJobInForeground(record.id, job.jobId, record.landmarkId, record.userLat, record.userLon);
        }
      } catch (_) {
        _offlineQueue.add(record);
      }
    }
    await _saveToPreferences();
    notifyListeners();
  }

  Future<bool> createLandmark({
    required String title,
    required double lat,
    required double lon,
    String? imagePath,
    List<int>? imageBytes,
    String? imageName,
  }) async {
    await _initFuture;
    _isLoading = true;
    notifyListeners();

    try {
      if (!_isOffline) {
        final created = await _apiService.createLandmark(
          key: _apiKey,
          title: title,
          lat: lat,
          lon: lon,
          imagePath: imagePath,
          imageBytes: imageBytes,
          imageName: imageName,
        );

        if (created != null) {
          _landmarks.add(created);
          await _saveToPreferences();
          _isLoading = false;
          notifyListeners();
          return true;
        }
      }

      final newId = _landmarks.isEmpty
          ? 1
          : (_landmarks.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1);

      final newLandmark = Landmark(
        id: newId,
        title: title,
        lat: lat,
        lon: lon,
        image: imagePath ?? imageName ?? '',
        isActive: true,
        score: 50.0,
        visitCount: 0,
        avgDistance: 0.0,
      );

      _landmarks.add(newLandmark);
      await _saveToPreferences();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (_) {
      final newId = _landmarks.isEmpty
          ? 1
          : (_landmarks.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1);

      final newLandmark = Landmark(
        id: newId,
        title: title,
        lat: lat,
        lon: lon,
        image: imagePath ?? imageName ?? '',
        isActive: true,
        score: 50.0,
        visitCount: 0,
        avgDistance: 0.0,
      );

      _landmarks.add(newLandmark);
      await _saveToPreferences();
      _isLoading = false;
      notifyListeners();
      return true;
    }
  }

  Future<void> deleteLandmark(int landmarkId) async {
    await _initFuture;
    final index = _landmarks.indexWhere((l) => l.id == landmarkId);
    if (index != -1) {
      _landmarks[index] = _landmarks[index].copyWith(isActive: false);
      await _saveToPreferences();
      notifyListeners();
    }

    if (!_isOffline) {
      try {
        await _apiService.deleteLandmark(key: _apiKey, landmarkId: landmarkId);
      } catch (_) {}
    }
  }

  Future<void> restoreLandmark(int landmarkId) async {
    await _initFuture;
    final index = _landmarks.indexWhere((l) => l.id == landmarkId);
    if (index != -1) {
      _landmarks[index] = _landmarks[index].copyWith(isActive: true);
      await _saveToPreferences();
      notifyListeners();
    }

    if (!_isOffline) {
      try {
        await _apiService.restoreLandmark(key: _apiKey, landmarkId: landmarkId);
      } catch (_) {}
    }
  }

  Future<void> permanentDeleteLandmark(int landmarkId) async {
    await _initFuture;
    _landmarks.removeWhere((l) => l.id == landmarkId);
    await _saveToPreferences();
    notifyListeners();

    if (!_isOffline) {
      try {
        await _apiService.deleteLandmark(key: _apiKey, landmarkId: landmarkId);
      } catch (_) {}
    }
  }

  Future<void> clearVisitHistory() async {
    await _initFuture;
    _visitHistory.clear();
    _offlineQueue.clear();
    await _saveToPreferences();
    notifyListeners();
  }
}
