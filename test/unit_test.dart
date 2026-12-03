import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
        }
        return http.Response('Not Found', 404);
      });

      apiService = ApiService(client: mockClient);
      repository = LandmarkRepository(apiService: apiService);
      await repository.isInitialized;
    });

    test('Initial seed landmarks are loaded', () {
      expect(repository.landmarks.isNotEmpty, true);
      expect(repository.apiKey, '21201316');
    });

    test('Updating API key updates apiKey and fetches remote', () async {
      repository.setApiKey('valid_key');
      expect(repository.apiKey, 'valid_key');
      await repository.fetchLandmarks();
      expect(repository.landmarks.first.title, "Cox's Bazar");
    });

    test('Offline visit queues record correctly', () async {
      repository.toggleOfflineMode(true);
      expect(repository.isOffline, true);

      final landmark = repository.landmarks.first;
      final record = await repository.visitLandmark(
        landmark: landmark,
        userLat: 23.7771,
        userLon: 90.3994,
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
          userLat: 23.7771,
          userLon: 90.3994,
        ),
        throwsA(isA<ApiException>()),
      );
    });

    test('Clearing visit history resets logs and queues', () async {
      repository.toggleOfflineMode(true);
      final landmark = repository.landmarks.first;
      await repository.visitLandmark(
        landmark: landmark,
        userLat: 23.7771,
        userLon: 90.3994,
      );

      expect(repository.visitHistory.isNotEmpty, true);
      expect(repository.offlineQueue.isNotEmpty, true);

      await repository.clearVisitHistory();

      expect(repository.visitHistory.isEmpty, true);
      expect(repository.offlineQueue.isEmpty, true);
    });

    test('Soft delete and restore landmarks', () async {
      final landmark = repository.landmarks.first;
      final initialCount = repository.landmarks.length;

      await repository.deleteLandmark(landmark.id);
      expect(repository.landmarks.length, initialCount - 1);
      expect(repository.softDeletedLandmarks.length, 1);

      await repository.restoreLandmark(landmark.id);
      expect(repository.landmarks.length, initialCount);
      expect(repository.softDeletedLandmarks.isEmpty, true);
    });
  });
}
