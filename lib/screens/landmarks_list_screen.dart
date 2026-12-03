import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/landmark.dart';
import '../services/api_service.dart';
import '../services/landmark_repository.dart';
import '../widgets/api_key_dialog.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/landmark_card.dart';
import '../widgets/loading_indicator.dart';
import 'landmark_detail_screen.dart';

enum SortOption { scoreDesc, scoreAsc, titleAsc, visitsDesc }
enum ScoreFilterOption { all, topRated, medium, low }

class LandmarksListScreen extends StatefulWidget {
  final LandmarkRepository repository;

  const LandmarksListScreen({super.key, required this.repository});

  @override
  State<LandmarksListScreen> createState() => _LandmarksListScreenState();
}

class _LandmarksListScreenState extends State<LandmarksListScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String _searchQuery = '';
  ScoreFilterOption _filterOption = ScoreFilterOption.all;
  final SortOption _sortOption = SortOption.scoreDesc;

  Future<void> _handleVisit(Landmark landmark) async {
    double userLat = 23.7771;
    double userLon = 90.3994;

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
      final record = await widget.repository.visitLandmark(
        landmark: landmark,
        userLat: userLat,
        userLon: userLon,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        if (record.status == 'queued') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Offline: Visit request for "${landmark.title}" queued locally.',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              backgroundColor: const Color(0xFF1E293B),
              duration: const Duration(seconds: 3),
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
              duration: const Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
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
              onPressed: () => ApiKeyDialog.show(context, widget.repository),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString()}',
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

  void _handleDelete(Landmark landmark) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Landmark'),
        content: Text('Are you sure you want to soft delete "${landmark.title}"? It can be restored later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.repository.deleteLandmark(landmark.id);
              Navigator.of(context).pop();

              ScaffoldMessenger.of(context).clearSnackBars();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Landmark "${landmark.title}" soft deleted.',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          widget.repository.restoreLandmark(landmark.id);
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        },
                        child: const Text('Undo', style: TextStyle(color: Colors.yellowAccent, fontWeight: FontWeight.bold)),
                      ),
                      TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        },
                        child: const Text('Dismiss', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  backgroundColor: const Color(0xFF1E293B),
                  duration: const Duration(seconds: 5),
                  behavior: SnackBarBehavior.floating,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showDeletedLandmarksDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return ListenableBuilder(
          listenable: widget.repository,
          builder: (context, _) {
            final currentDeleted = widget.repository.softDeletedLandmarks;

            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Soft Deleted Landmarks',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      CloseButton(color: Colors.white70),
                    ],
                  ),
                  const Divider(color: Color(0xFF334155)),
                  if (currentDeleted.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(
                        child: Text('No soft-deleted landmarks.', style: TextStyle(color: Color(0xFF94A3B8))),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: currentDeleted.length,
                        itemBuilder: (context, index) {
                          final lm = currentDeleted[index];
                          return ListTile(
                            leading: const Icon(Icons.restore_from_trash, color: Colors.amber),
                            title: Text(lm.title, style: const TextStyle(color: Colors.white)),
                            subtitle: Text('Score: ${lm.score.toStringAsFixed(1)}', style: const TextStyle(color: Color(0xFF94A3B8))),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Permanent Delete Button
                                IconButton(
                                  icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                                  tooltip: 'Permanent Delete',
                                  onPressed: () {
                                    widget.repository.permanentDeleteLandmark(lm.id);
                                    ScaffoldMessenger.of(context).clearSnackBars();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Permanently deleted "${lm.title}"',
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                        ),
                                        backgroundColor: const Color(0xFF991B1B),
                                        duration: const Duration(seconds: 3),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 4),
                                // Restore Button
                                ElevatedButton.icon(
                                  onPressed: () {
                                    widget.repository.restoreLandmark(lm.id);
                                    ScaffoldMessenger.of(context).clearSnackBars();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Restored "${lm.title}"',
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                        ),
                                        backgroundColor: const Color(0xFF1E293B),
                                        duration: const Duration(seconds: 3),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.restore, size: 16),
                                  label: const Text('Restore'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF10B981),
                                    foregroundColor: const Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<Landmark> _getFilteredAndSortedLandmarks() {
    final list = widget.repository.landmarks.where((lm) {
      final matchesSearch = lm.title.toLowerCase().contains(_searchQuery.toLowerCase());
      bool matchesScore = true;
      switch (_filterOption) {
        case ScoreFilterOption.topRated:
          matchesScore = lm.score > 80;
          break;
        case ScoreFilterOption.medium:
          matchesScore = lm.score > 40 && lm.score <= 80;
          break;
        case ScoreFilterOption.low:
          matchesScore = lm.score <= 40;
          break;
        case ScoreFilterOption.all:
          matchesScore = true;
          break;
      }
      return matchesSearch && matchesScore;
    }).toList();

    switch (_sortOption) {
      case SortOption.scoreDesc:
        list.sort((a, b) => b.score.compareTo(a.score));
        break;
      case SortOption.scoreAsc:
        list.sort((a, b) => a.score.compareTo(b.score));
        break;
      case SortOption.titleAsc:
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case SortOption.visitsDesc:
        list.sort((a, b) => b.visitCount.compareTo(a.visitCount));
        break;
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        if (widget.repository.isLoading) {
          return const LoadingIndicator(message: 'Fetching landmarks...');
        }

        final allLandmarks = widget.repository.landmarks;
        final allCount = allLandmarks.length;
        final topCount = allLandmarks.where((l) => l.score > 80).length;
        final medCount = allLandmarks.where((l) => l.score > 40 && l.score <= 80).length;
        final lowCount = allLandmarks.where((l) => l.score <= 40).length;

        final filteredLandmarks = _getFilteredAndSortedLandmarks();
        final softDeletedCount = widget.repository.softDeletedLandmarks.length;

        return Column(
          children: [
            // Filter & Search Controls Header
            Container(
              padding: const EdgeInsets.all(16),
              color: const Color(0xFF1E293B),
              child: Column(
                children: [
                  // Search Bar & Soft Delete Button (No floating menu button)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Search landmarks by title...',
                            hintStyle: const TextStyle(color: Color(0xFF64748B)),
                            prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, color: Color(0xFF94A3B8)),
                                    onPressed: () {
                                      setState(() {
                                        _searchQuery = '';
                                      });
                                    },
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            filled: true,
                            fillColor: const Color(0xFF0F172A),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFF334155)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFF334155)),
                            ),
                          ),
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val;
                            });
                          },
                        ),
                      ),
                      if (softDeletedCount > 0) ...[
                        const SizedBox(width: 8),
                        Badge(
                          label: Text('$softDeletedCount'),
                          child: IconButton(
                            icon: const Icon(Icons.restore_from_trash, color: Color(0xFFF59E0B)),
                            tooltip: 'Soft Deleted Landmarks',
                            onPressed: _showDeletedLandmarksDialog,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('All ($allCount)', ScoreFilterOption.all),
                        const SizedBox(width: 8),
                        _buildFilterChip('Top Rated ($topCount)', ScoreFilterOption.topRated),
                        const SizedBox(width: 8),
                        _buildFilterChip('Medium ($medCount)', ScoreFilterOption.medium),
                        const SizedBox(width: 8),
                        _buildFilterChip('Low ($lowCount)', ScoreFilterOption.low),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Landmarks List View
            Expanded(
              child: filteredLandmarks.isEmpty
                  ? EmptyStateWidget(
                      title: 'No Matching Landmarks',
                      message: _searchQuery.isNotEmpty || _filterOption != ScoreFilterOption.all
                          ? 'Try adjusting your search or filter chips.'
                          : 'No landmarks available.',
                      actionLabel: 'Reset Filters',
                      onAction: () {
                        setState(() {
                          _searchQuery = '';
                          _filterOption = ScoreFilterOption.all;
                        });
                      },
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        await widget.repository.fetchLandmarks();
                      },
                      color: const Color(0xFF10B981),
                      backgroundColor: const Color(0xFF1E293B),
                      child: ListView.builder(
                        itemCount: filteredLandmarks.length,
                        padding: const EdgeInsets.only(bottom: 16, top: 8),
                        itemBuilder: (context, index) {
                          final lm = filteredLandmarks[index];
                          return LandmarkCard(
                            landmark: lm,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => LandmarkDetailScreen(
                                    landmark: lm,
                                    repository: widget.repository,
                                  ),
                                ),
                              );
                            },
                            onVisit: () => _handleVisit(lm),
                            onDelete: () => _handleDelete(lm),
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

  Widget _buildFilterChip(String label, ScoreFilterOption option) {
    final isSelected = _filterOption == option;
    return FilterChip(
      selected: isSelected,
      label: Text(label),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
      ),
      selectedColor: const Color(0xFF10B981),
      backgroundColor: const Color(0xFF0F172A),
      checkmarkColor: const Color(0xFF0F172A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? const Color(0xFF10B981) : const Color(0xFF334155),
        ),
      ),
      onSelected: (selected) {
        setState(() {
          _filterOption = option;
        });
      },
    );
  }
}
