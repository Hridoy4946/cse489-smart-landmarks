import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/landmark.dart';
import '../services/api_service.dart';
import '../services/landmark_repository.dart';
import '../widgets/api_key_dialog.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/landmark_map_widget.dart';
import '../widgets/loading_indicator.dart';
import 'landmark_detail_screen.dart';

class MapScreen extends StatelessWidget {
  final LandmarkRepository repository;

  const MapScreen({super.key, required this.repository});

  Future<void> _handleVisit(BuildContext context, Landmark landmark) async {
    double userLat = 23.7734542;
    double userLon = 90.4244838;

    try {
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 2)),
        );
      } catch (_) {}
      if (pos != null) {
        userLat = pos.latitude;
        userLon = pos.longitude;
      }
    } catch (_) {}

    try {
      final record = await repository.visitLandmark(
        landmark: landmark,
        userLat: userLat,
        userLon: userLon,
      );

      if (context.mounted) {
        if (record.status == 'queued') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Offline: Visit request for "${landmark.title}" queued locally.',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              backgroundColor: const Color(0xFF1E293B),
              duration: const Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Visit request submitted for "${landmark.title}" (Job ID: ${record.jobId ?? "Pending"}).',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              backgroundColor: const Color(0xFF1E293B),
              duration: const Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'API Error (${e.statusCode ?? "403"}): ${e.message}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFF991B1B),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'KEY / OFFLINE',
              textColor: Colors.yellowAccent,
              onPressed: () => ApiKeyDialog.show(context, repository),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error submitting visit: ${e.toString()}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFF991B1B),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        if (repository.isLoading) {
          return const LoadingIndicator(message: 'Loading map & landmarks...');
        }

        final landmarks = repository.landmarks;

        if (landmarks.isEmpty) {
          return EmptyStateWidget(
            title: 'No Landmarks Found',
            message: 'Tap Refresh or change your API key to fetch landmarks on the map.',
            actionLabel: 'Refresh Landmarks',
            onAction: () => repository.fetchLandmarks(),
          );
        }

        return Column(
          children: [
            Expanded(
              child: LandmarkMapWidget(
                landmarks: landmarks,
                onLandmarkTap: (lm) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => LandmarkDetailScreen(
                        landmark: lm,
                        repository: repository,
                      ),
                    ),
                  );
                },
                onVisitTap: (lm) => _handleVisit(context, lm),
              ),
            ),
          ],
        );
      },
    );
  }
}
