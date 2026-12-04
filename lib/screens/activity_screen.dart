import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/landmark_repository.dart';
import '../widgets/empty_state_widget.dart';

class ActivityScreen extends StatefulWidget {
  final LandmarkRepository repository;

  const ActivityScreen({super.key, required this.repository});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String _formatDateTime(DateTime dt) {
    return DateFormat('MMM d, yyyy • h:mm a').format(dt);
  }

  Widget _buildStatusChip(String status) {
    Color chipColor;
    String label;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'completed':
      case 'done':
        chipColor = const Color(0xFF10B981);
        label = 'Completed';
        icon = Icons.check_circle_outline;
        break;
      case 'pending':
        chipColor = const Color(0xFFF59E0B);
        label = 'Pending Job';
        icon = Icons.hourglass_top;
        break;
      case 'queued':
        chipColor = const Color(0xFF3B82F6);
        label = 'Queued (Offline)';
        icon = Icons.cloud_off;
        break;
      case 'failed':
        chipColor = const Color(0xFFEF4444);
        label = 'Failed';
        icon = Icons.error_outline;
        break;
      default:
        chipColor = Colors.grey;
        label = status;
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.15),
        border: Border.all(color: chipColor.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: chipColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(color: chipColor, fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final history = widget.repository.visitHistory;
        final queuedCount = widget.repository.offlineQueue.length;
        final completedCount = history.where((r) => r.status.toLowerCase() == 'completed' || r.status.toLowerCase() == 'done').length;

        return Column(
          children: [
            // Premium Glassmorphism Summary Header Card
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Visit Activity Log',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _buildCounterPill('Total: ${history.length}', const Color(0xFF38BDF8)),
                            _buildCounterPill('Completed: $completedCount', const Color(0xFF10B981)),
                            _buildCounterPill('Queued: $queuedCount', const Color(0xFFF59E0B)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (queuedCount > 0 && !widget.repository.isOffline)
                    ElevatedButton.icon(
                      onPressed: () => widget.repository.syncOfflineQueue(),
                      icon: const Icon(Icons.sync, size: 16),
                      label: const Text('Sync Queue'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: const Color(0xFF0F172A),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                ],
              ),
            ),

            // Action Toolbar
            if (history.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recent Activity Timeline',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF94A3B8)),
                    ),
                    TextButton.icon(
                      onPressed: () => widget.repository.clearVisitHistory(),
                      icon: const Icon(Icons.delete_sweep, size: 18, color: Color(0xFFEF4444)),
                      label: const Text('Clear Log', style: TextStyle(color: Color(0xFFEF4444), fontSize: 12)),
                    ),
                  ],
                ),
              ),

            // Timeline List View with Pull-to-Refresh & Responsive Connector
            Expanded(
              child: history.isEmpty
                  ? const EmptyStateWidget(
                      title: 'No Visit Activity Yet',
                      message: 'Visit a landmark from the Map or Landmarks list tab to record your activity.',
                      icon: Icons.history,
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        await widget.repository.syncOfflineQueue();
                      },
                      color: const Color(0xFF10B981),
                      backgroundColor: const Color(0xFF1E293B),
                      child: ListView.builder(
                        itemCount: history.length,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemBuilder: (context, index) {
                          final record = history[index];
                          final isLast = index == history.length - 1;

                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Timeline dot & responsive connector line
                                Column(
                                  children: [
                                    Container(
                                      width: 12,
                                      height: 12,
                                      margin: const EdgeInsets.only(top: 22, right: 12, left: 4),
                                      decoration: BoxDecoration(
                                        color: record.status.toLowerCase() == 'completed' || record.status.toLowerCase() == 'done'
                                            ? const Color(0xFF10B981)
                                            : (record.status.toLowerCase() == 'failed' ? const Color(0xFFEF4444) : const Color(0xFFF59E0B)),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: const Color(0xFF1E293B), width: 2),
                                      ),
                                    ),
                                    if (!isLast)
                                      Expanded(
                                        child: Container(
                                          width: 2,
                                          color: const Color(0xFF334155),
                                          margin: const EdgeInsets.only(right: 12, left: 4, top: 4, bottom: 4),
                                        ),
                                      ),
                                  ],
                                ),

                                // Glassmorphic Visit Card
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E293B).withValues(alpha: 0.88),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1.2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.3),
                                          blurRadius: 14,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  record.landmarkTitle,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                    color: Color(0xFFF8FAFC),
                                                  ),
                                                ),
                                              ),
                                              _buildStatusChip(record.status),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              const Icon(Icons.schedule, size: 14, color: Color(0xFF94A3B8)),
                                              const SizedBox(width: 4),
                                              Text(
                                                _formatDateTime(record.visitTime),
                                                style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                                              ),
                                              const SizedBox(width: 12),
                                              const Icon(Icons.location_on, size: 14, color: Color(0xFF10B981)),
                                              const SizedBox(width: 4),
                                              Text(
                                                'GPS: ${record.userLat.toStringAsFixed(2)}, ${record.userLon.toStringAsFixed(2)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Color(0xFF94A3B8),
                                                  fontFeatures: [FontFeature.tabularFigures()],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0F172A).withValues(alpha: 0.8),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  record.jobId != null ? 'Job ID: ${record.jobId}' : 'Job ID: Pending',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                    color: Color(0xFF94A3B8),
                                                    fontFeatures: [FontFeature.tabularFigures()],
                                                  ),
                                                ),
                                                Text(
                                                  record.distance != null
                                                      ? 'Distance: ${record.distance!.toStringAsFixed(2)} m'
                                                      : (record.status.toLowerCase() == 'failed' ? 'Distance: Failed' : 'Distance: Calculating...'),
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    fontFeatures: const [FontFeature.tabularFigures()],
                                                    color: record.distance != null
                                                        ? const Color(0xFF10B981)
                                                        : (record.status.toLowerCase() == 'failed' ? const Color(0xFFEF4444) : const Color(0xFFF59E0B)),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCounterPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold, fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
  }
}
