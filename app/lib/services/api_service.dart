import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/landmark.dart';
import '../models/visit_job.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = 'https://labs.anontech.info/cse489/exm3/api.php';

  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  dynamic _safeJsonDecode(http.Response response) {
    try {
      return jsonDecode(response.body);
    } catch (_) {
      if (response.statusCode == 403) {
        throw ApiException('Invalid or expired API key.', 403);
      }
      throw ApiException(
        'Server response error (${response.statusCode}): ${response.body.isNotEmpty ? response.body : "Empty or non-JSON body"}',
        response.statusCode,
      );
    }
  }

  /// 1. Get Landmarks
  /// GET ?action=get_landmarks&key=YOUR_KEY
  Future<List<Landmark>> getLandmarks(String key) async {
    final uri = Uri.parse('$baseUrl?action=get_landmarks&key=${Uri.encodeComponent(key)}');
    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 10));
      final body = _safeJsonDecode(response);

      if (response.statusCode == 403 || (body is Map && body['error'] == 'invalid_or_expired_key')) {
        throw ApiException('Invalid or expired API key.', 403);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          body is Map && body.containsKey('error')
              ? body['error'].toString()
              : 'Failed to fetch landmarks (${response.statusCode}).',
          response.statusCode,
        );
      }

      if (body is List) {
        return body.map((item) => Landmark.fromJson(item as Map<String, dynamic>)).toList();
      } else if (body is Map && body.containsKey('data') && body['data'] is List) {
        final list = body['data'] as List;
        return list.map((item) => Landmark.fromJson(item as Map<String, dynamic>)).toList();
      } else if (body is Map && body.containsKey('landmarks') && body['landmarks'] is List) {
        final list = body['landmarks'] as List;
        return list.map((item) => Landmark.fromJson(item as Map<String, dynamic>)).toList();
      }

      return [];
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// 2. Visit Landmark (Asynchronous)
  /// POST ?action=visit_landmark&key=YOUR_KEY
  Future<VisitJob> visitLandmark({
    required String key,
    required int landmarkId,
    required double userLat,
    required double userLon,
  }) async {
    final uri = Uri.parse('$baseUrl?action=visit_landmark&key=${Uri.encodeComponent(key)}');
    final payload = {
      'landmark_id': landmarkId,
      'user_lat': userLat,
      'user_lon': userLon,
    };

    try {
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 10));

      final body = _safeJsonDecode(response);

      if (response.statusCode == 403 || (body is Map && body['error'] == 'invalid_or_expired_key')) {
        throw ApiException('Invalid or expired API key.', 403);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          body is Map && body.containsKey('error')
              ? body['error'].toString()
              : 'Failed to submit visit request (${response.statusCode}).',
          response.statusCode,
        );
      }

      if (body is Map<String, dynamic>) {
        return VisitJob.fromJson(body);
      }

      throw ApiException('Unexpected response format from server.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// 3. Get Job Status
  /// GET ?action=get_job_status&key=YOUR_KEY&job_id=42
  Future<VisitJob> getJobStatus({
    required String key,
    required int jobId,
  }) async {
    final uri = Uri.parse(
      '$baseUrl?action=get_job_status&key=${Uri.encodeComponent(key)}&job_id=$jobId',
    );

    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 10));
      final body = _safeJsonDecode(response);

      if (response.statusCode == 403 || (body is Map && body['error'] == 'invalid_or_expired_key')) {
        throw ApiException('Invalid or expired API key.', 403);
      }

      if (response.statusCode == 404 || (body is Map && body['error'] == 'job_not_found')) {
        throw ApiException('Job not found ($jobId).', 404);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          body is Map && body.containsKey('error')
              ? body['error'].toString()
              : 'Failed to get job status (${response.statusCode}).',
          response.statusCode,
        );
      }

      if (body is Map<String, dynamic>) {
        return VisitJob.fromJson(body);
      }

      throw ApiException('Unexpected response format for job status.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// 4. Create Landmark
  /// POST ?action=create_landmark&key=YOUR_KEY (Form-data)
  Future<Landmark?> createLandmark({
    required String key,
    required String title,
    required double lat,
    required double lon,
    String? imagePath,
    List<int>? imageBytes,
    String? imageName,
  }) async {
    final uri = Uri.parse('$baseUrl?action=create_landmark&key=${Uri.encodeComponent(key)}');

    try {
      final request = http.MultipartRequest('POST', uri);
      request.fields['title'] = title;
      request.fields['lat'] = lat.toString();
      request.fields['lon'] = lon.toString();

      if (imageBytes != null && imageBytes.isNotEmpty) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            imageBytes,
            filename: imageName ?? 'upload.jpg',
          ),
        );
      } else if (imagePath != null && imagePath.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath('image', imagePath),
        );
      }

      final streamedResponse = await request.send().timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(streamedResponse);
      final body = _safeJsonDecode(response);

      if (response.statusCode == 403 || (body is Map && body['error'] == 'invalid_or_expired_key')) {
        throw ApiException('Invalid or expired API key.', 403);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          body is Map && body.containsKey('error')
              ? body['error'].toString()
              : 'Failed to create landmark (${response.statusCode}).',
          response.statusCode,
        );
      }

      if (body is Map<String, dynamic>) {
        if (body.containsKey('id') || body.containsKey('title')) {
          return Landmark.fromJson(body);
        } else if (body.containsKey('landmark') && body['landmark'] is Map) {
          return Landmark.fromJson(body['landmark'] as Map<String, dynamic>);
        }
      }

      return null;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// 5. Delete Landmark (Soft Delete)
  /// POST ?action=delete_landmark&key=YOUR_KEY (application/x-www-form-urlencoded)
  Future<bool> deleteLandmark({
    required String key,
    required int landmarkId,
  }) async {
    final uri = Uri.parse('$baseUrl?action=delete_landmark&key=${Uri.encodeComponent(key)}');
    try {
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'id': landmarkId.toString(),
          'landmark_id': landmarkId.toString(),
        },
      ).timeout(const Duration(seconds: 10));

      final body = _safeJsonDecode(response);

      if (response.statusCode == 403 || (body is Map && body['error'] == 'invalid_or_expired_key')) {
        throw ApiException('Invalid or expired API key.', 403);
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }
      return false;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// 6. Restore Landmark
  /// POST ?action=restore_landmark&key=YOUR_KEY (application/x-www-form-urlencoded)
  Future<bool> restoreLandmark({
    required String key,
    required int landmarkId,
  }) async {
    final uri = Uri.parse('$baseUrl?action=restore_landmark&key=${Uri.encodeComponent(key)}');
    try {
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'id': landmarkId.toString(),
          'landmark_id': landmarkId.toString(),
        },
      ).timeout(const Duration(seconds: 10));

      final body = _safeJsonDecode(response);

      if (response.statusCode == 403 || (body is Map && body['error'] == 'invalid_or_expired_key')) {
        throw ApiException('Invalid or expired API key.', 403);
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }
      return false;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: ${e.toString()}');
    }
  }
}
