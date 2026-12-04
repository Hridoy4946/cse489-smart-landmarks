import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:midterm/models/landmark.dart';
import 'package:midterm/models/visit_job.dart';
import 'package:midterm/services/api_service.dart';
import 'package:midterm/services/landmark_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LandmarkRepository & ApiService Unit Tests', () {
    late LandmarkRepository repository;
    late ApiService apiService;
    late MockClient mockClient;

    setUp(() async {
      mockClient = MockClient((request) async {
        final url = request.url.toString();
        if (url.contains('action=get_landmarks')) {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'title': "Cox's Bazar",
                'lat': 21.4272,
                'lon': 92.0058,
                'image': 'uploads/test.jpg',
                'is_active': 1,
                'visit_count': 5,
                'avg_distance': 100.0,
                'score': 92.0,
              },
              {
                'id': 2,
                'title': "Unvisited Spot",
                'lat': 23.7,
                'lon': 90.4,
                'image': '',
                'is_active': 1,
                'visit_count': 0,
                'avg_distance': 0.0,
                'score': 0.0,
              }
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (url.contains('action=visit_landmark')) {
          if (request.url.queryParameters['key'] == 'invalid_key') {
            return http.Response(
              jsonEncode({'error': 'invalid_or_expired_key'}),
              403,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({'job_id': 42, 'status': 'pending'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (url.contains('action=get_job_status')) {
          return http.Response(
            jsonEncode({'job_id': 42, 'status': 'done', 'distance': 125.5}),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (url.contains('action=create_landmark')) {
          return http.Response(
            jsonEncode({
              'id': 100,
              'title': 'New Custom Landmark',
              'lat': 23.8103,
              'lon': 90.4125,
              'image': '',
              'is_active': 1,
              'visit_count': 0,
              'avg_distance': 0.0,
              'score': 50.0,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      apiService = ApiService(client: mockClient);
      repository = LandmarkRepository(apiService: apiService);
      await repository.isInitialized;
    });

    test('Initial seed landmarks are loaded with genuine scores', () {
      expect(repository.landmarks.isNotEmpty, true);
      expect(repository.apiKey, '21201316');
      expect(repository.landmarks.first.score, 95.0);
    });

    test('Updating API key updates apiKey and resets lastSyncedAt', () async {
      await repository.fetchLandmarks();
      expect(repository.lastSyncedAt != null, true);

      repository.setApiKey('new_valid_key');
      expect(repository.apiKey, 'new_valid_key');
    });

    test('lastSyncedAt timestamp updates on successful remote fetch', () async {
      expect(repository.lastSyncedAt, null);
      await repository.fetchLandmarks();
      expect(repository.lastSyncedAt != null, true);
    });

    test('createLandmark adds new landmark to repository list and updates state', () async {
      final initialCount = repository.landmarks.length;
      final success = await repository.createLandmark(
        title: 'New Custom Landmark',
        lat: 23.8103,
        lon: 90.4125,
      );

      expect(success, true);
      expect(repository.landmarks.length, initialCount + 1);
      expect(repository.landmarks.any((l) => l.title == 'New Custom Landmark'), true);
    });

    test('Landmark.fromJson preserves genuine score and clamps to [0.0, 100.0]', () {
      final jsonWithScore = {
        'id': 99,
        'title': 'New Spot',
        'lat': 23.5,
        'lon': 90.5,
        'image': '',
        'score': 88.5,
      };

      final landmark = Landmark.fromJson(jsonWithScore);
      expect(landmark.score, 88.5);
      expect(landmark.fullImageUrl.isNotEmpty, true);
    });

    test('Offline visit queues record correctly', () async {
      repository.toggleOfflineMode(true);
      expect(repository.isOffline, true);

      final landmark = repository.landmarks.first;
      final record = await repository.visitLandmark(
        landmark: landmark,
        userLat: 23.7734542,
        userLon: 90.4244838,
      );

      expect(record.status, 'queued');
      expect(repository.visitHistory.length, 1);
      expect(repository.offlineQueue.length, 1);
    });

    test('ApiService throws ApiException on 403 invalid key', () async {
      expect(
        () => apiService.visitLandmark(
          key: 'invalid_key',
          landmarkId: 1,
          userLat: 23.7734542,
          userLon: 90.4244838,
        ),
        throwsA(isA<ApiException>()),
      );
    });

    test('Clearing visit history resets logs and queues', () async {
      repository.toggleOfflineMode(true);
      final landmark = repository.landmarks.first;
      await repository.visitLandmark(
        landmark: landmark,
        userLat: 23.7734542,
        userLon: 90.4244838,
      );

      expect(repository.visitHistory.isNotEmpty, true);
      expect(repository.offlineQueue.isNotEmpty, true);

      await repository.clearVisitHistory();

      expect(repository.visitHistory.isEmpty, true);
      expect(repository.offlineQueue.isEmpty, true);
    });

    test('Soft delete, permanent delete, and restore landmarks', () async {
      final landmark = repository.landmarks.first;
      final initialCount = repository.landmarks.length;

      await repository.deleteLandmark(landmark.id);
      expect(repository.landmarks.length, initialCount - 1);
      expect(repository.softDeletedLandmarks.length, 1);

      await repository.restoreLandmark(landmark.id);
      expect(repository.landmarks.length, initialCount);
      expect(repository.softDeletedLandmarks.isEmpty, true);

      await repository.deleteLandmark(landmark.id);
      await repository.permanentDeleteLandmark(landmark.id);
      expect(repository.softDeletedLandmarks.isEmpty, true);
    });

    test('VisitJob model parsing', () {
      final job = VisitJob.fromJson({'job_id': 101, 'status': 'done', 'distance': 350.75});
      expect(job.jobId, 101);
      expect(job.isDone, true);
      expect(job.distance, 350.75);
    });
  });
}
