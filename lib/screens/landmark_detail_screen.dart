import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/landmark.dart';
import '../services/api_service.dart';
import '../services/landmark_repository.dart';
import '../widgets/api_key_dialog.dart';

class LandmarkDetailScreen extends StatelessWidget {
  final Landmark landmark;
  final LandmarkRepository repository;

  const LandmarkDetailScreen({
    super.key,
    required this.landmark,
    required this.repository,
  });

  Color _getScoreColor(double score) {
    if (score > 80) return const Color(0xFF10B981);
    if (score > 40) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  void _handleVisit(BuildContext context) async {
    double userLat = 23.7734542;
    double userLon = 90.4244838;

    try {
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 2)),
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
                'Visit submitted for "${landmark.title}" (Job ID: ${record.jobId ?? "Pending"}).',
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

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(2)} km';
    }
    return '${meters.toStringAsFixed(2)} meters';
  }

  @override
  Widget build(BuildContext context) {
    final scoreColor = _getScoreColor(landmark.score);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: Text(landmark.title),
        backgroundColor: const Color(0xFF1E293B),
      ),
      body: ListenableBuilder(
        listenable: repository,
        builder: (context, _) {
          // Listen to repository state updates for live visits & distance recalculations
          final currentLm = repository.landmarks.firstWhere(
            (l) => l.id == landmark.id,
            orElse: () => landmark,
          );

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Landmark Image Header
                Container(
                  height: 260,
                  color: const Color(0xFF1E293B),
                  child: currentLm.fullImageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: currentLm.fullImageUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: CircularProgressIndicator(color: Color(0xFF10B981)),
                          ),
                          errorWidget: (context, url, error) => const Center(
                            child: Icon(Icons.landscape, size: 64, color: Colors.grey),
                          ),
                        )
                      : const Center(
                          child: Icon(Icons.landscape, size: 64, color: Colors.grey),
                        ),
                ),

                // Content Panel
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                currentLm.title,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: scoreColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Score: ${currentLm.score.toStringAsFixed(1)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Details Info Rows
                        _buildInfoRow(Icons.location_on, 'Latitude', currentLm.lat.toStringAsFixed(6)),
                        const Divider(color: Color(0xFF334155), height: 24),
                        _buildInfoRow(Icons.my_location, 'Longitude', currentLm.lon.toStringAsFixed(6)),
                        const Divider(color: Color(0xFF334155), height: 24),
                        _buildInfoRow(Icons.directions_walk, 'Total Visits', '${currentLm.visitCount} visits'),
                        const Divider(color: Color(0xFF334155), height: 24),
                        _buildInfoRow(Icons.straighten, 'Avg Distance', _formatDistance(currentLm.avgDistance)),

                        const SizedBox(height: 32),

                        // Visit Landmark Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () => _handleVisit(context),
                            icon: const Icon(Icons.place),
                            label: const Text(
                              'Visit Landmark Now',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: const Color(0xFF0F172A),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF10B981), size: 20),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
