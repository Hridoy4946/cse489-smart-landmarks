import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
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
    const userLat = 23.7771;
    const userLon = 90.3994;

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
        final currentLandmark = repository.landmarks.firstWhere(
          (l) => l.id == landmark.id,
          orElse: () => landmark,
        );

        final scoreColor = _getScoreColor(currentLandmark.score);

        return Scaffold(
          appBar: AppBar(
            title: Text(currentLandmark.title),
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Image
                SizedBox(
                  height: 250,
                  width: double.infinity,
                  child: currentLandmark.fullImageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: currentLandmark.fullImageUrl,
                          fit: BoxFit.cover,
                          memCacheWidth: 800,
                          errorWidget: (context, error, stackTrace) => Container(
                            color: Colors.grey.shade300,
                            child: const Icon(Icons.landscape, size: 64, color: Colors.grey),
                          ),
                        )
                      : Container(
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.landscape, size: 64, color: Colors.grey),
                        ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title & Score
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              currentLandmark.title,
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: scoreColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Score: ${currentLandmark.score.toStringAsFixed(1)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Location Details
                      Card(
                        elevation: 0,
                        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              _buildDetailRow(
                                Icons.location_on,
                                'Latitude',
                                currentLandmark.lat.toStringAsFixed(6),
                              ),
                              const Divider(),
                              _buildDetailRow(
                                Icons.my_location,
                                'Longitude',
                                currentLandmark.lon.toStringAsFixed(6),
                              ),
                              const Divider(),
                              _buildDetailRow(
                                Icons.directions_walk,
                                'Total Visits',
                                '${currentLandmark.visitCount} visits',
                              ),
                              const Divider(),
                              _buildDetailRow(
                                Icons.straighten,
                                'Avg Distance',
                                '${currentLandmark.avgDistance.toStringAsFixed(2)} meters',
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Visit Action Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () => _handleVisit(context),
                          icon: const Icon(Icons.place),
                          label: const Text(
                            'Visit Landmark Now',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF10B981)),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
