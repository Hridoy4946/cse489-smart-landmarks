import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../models/landmark.dart';

class LandmarkMapWidget extends StatefulWidget {
  final List<Landmark> landmarks;
  final Function(Landmark) onLandmarkTap;
  final Function(Landmark) onVisitTap;

  const LandmarkMapWidget({
    super.key,
    required this.landmarks,
    required this.onLandmarkTap,
    required this.onVisitTap,
  });

  @override
  State<LandmarkMapWidget> createState() => _LandmarkMapWidgetState();
}

class _LandmarkMapWidgetState extends State<LandmarkMapWidget> {
  static const LatLng bangladeshCenter = LatLng(23.6850, 90.3563);
  final MapController _mapController = MapController();

  Landmark? _selectedLandmark;
  LatLng? _currentUserLocation;
  bool _isLegendExpanded = false;
  bool _isFetchingGps = false;

  Color _getMarkerColor(double score) {
    if (score > 80) return const Color(0xFF10B981);
    if (score > 40) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  Future<void> _fetchAndLocateUser() async {
    setState(() {
      _isFetchingGps = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location services are disabled. Enable GPS to locate.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              backgroundColor: Color(0xFF991B1B),
              duration: Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).clearSnackBars();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Location permission denied.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                backgroundColor: Color(0xFF991B1B),
                duration: Duration(seconds: 4),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location permission is permanently denied.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              backgroundColor: Color(0xFF991B1B),
              duration: Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 5)),
      );

      final userLatLng = LatLng(position.latitude, position.longitude);

      setState(() {
        _currentUserLocation = userLatLng;
      });

      _mapController.move(userLatLng, 13.5);

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Current GPS Location: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFF1E293B),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('GPS locate error: ${e.toString()}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            backgroundColor: const Color(0xFF991B1B),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingGps = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // OpenStreetMap Tile Layer View
        FlutterMap(
          mapController: _mapController,
          options: const MapOptions(
            initialCenter: bangladeshCenter,
            initialZoom: 7.2,
            minZoom: 5.0,
            maxZoom: 18.0,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.midterm',
            ),
            MarkerLayer(
              markers: [
                // Landmark Markers
                ...widget.landmarks.map((lm) {
                  final isSelected = _selectedLandmark?.id == lm.id;
                  final color = _getMarkerColor(lm.score);

                  return Marker(
                    point: LatLng(lm.lat, lm.lon),
                    width: isSelected ? 52 : 40,
                    height: isSelected ? 52 : 40,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedLandmark = lm;
                        });
                      },
                      child: Tooltip(
                        message: '${lm.title}\nScore: ${lm.score.toStringAsFixed(1)}',
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.location_on,
                              size: isSelected ? 50 : 38,
                              color: color,
                            ),
                            Positioned(
                              top: isSelected ? 10 : 8,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                // User Current Location Marker (Distinct Cyan Marker with Pulsing Halo)
                if (_currentUserLocation != null)
                  Marker(
                    point: _currentUserLocation!,
                    width: 50,
                    height: 50,
                    child: GestureDetector(
                      onTap: () {
                        _mapController.move(_currentUserLocation!, 13.5);
                        ScaffoldMessenger.of(context).clearSnackBars();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Re-centered on Your Current GPS Position (${_currentUserLocation!.latitude.toStringAsFixed(4)}, ${_currentUserLocation!.longitude.toStringAsFixed(4)})',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                            backgroundColor: const Color(0xFF1E293B),
                            duration: const Duration(seconds: 3),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: Tooltip(
                        message: 'Your Current Location\n(${_currentUserLocation!.latitude.toStringAsFixed(4)}, ${_currentUserLocation!.longitude.toStringAsFixed(4)})',
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF06B6D4).withValues(alpha: 0.25),
                            border: Border.all(color: const Color(0xFF06B6D4), width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF06B6D4).withValues(alpha: 0.4),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.person_pin_circle,
                              color: Color(0xFF06B6D4),
                              size: 38,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),

        // Floating Action Buttons (Top Left)
        Positioned(
          top: 16,
          left: 16,
          child: Column(
            children: [
              // Recenter Bangladesh Button
              FloatingActionButton.small(
                heroTag: 'recenter_btn',
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: const Color(0xFF10B981),
                tooltip: 'Re-center Bangladesh',
                onPressed: () => _mapController.move(bangladeshCenter, 7.2),
                child: const Icon(Icons.map, size: 20),
              ),
              const SizedBox(height: 8),

              // Current GPS Location Button
              FloatingActionButton.small(
                heroTag: 'current_gps_btn',
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: const Color(0xFF06B6D4),
                tooltip: 'Locate My Current Position',
                onPressed: _isFetchingGps ? null : _fetchAndLocateUser,
                child: _isFetchingGps
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06B6D4)),
                      )
                    : const Icon(Icons.my_location, size: 20),
              ),
            ],
          ),
        ),

        // Collapsible Score Legend Floating Overlay (Top Right)
        Positioned(
          top: 16,
          right: 16,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B).withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF334155)),
              boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      _isLegendExpanded = !_isLegendExpanded;
                    });
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, size: 14, color: Color(0xFF10B981)),
                      const SizedBox(width: 4),
                      const Text(
                        'Legend',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _isLegendExpanded ? Icons.expand_less : Icons.expand_more,
                        size: 16,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),
                if (_isLegendExpanded) ...[
                  const SizedBox(height: 6),
                  const Divider(height: 8, color: Color(0xFF334155)),
                  _buildLegendItem(const Color(0xFF10B981), 'High (>80)'),
                  _buildLegendItem(const Color(0xFFF59E0B), 'Medium (41-80)'),
                  _buildLegendItem(const Color(0xFFEF4444), 'Low (<=40)'),
                ],
              ],
            ),
          ),
        ),

        // Floating Landmark Card when Pin is Tapped
        if (_selectedLandmark != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: GestureDetector(
              onTap: () => widget.onLandmarkTap(_selectedLandmark!),
              child: Card(
                elevation: 8,
                color: const Color(0xFF1E293B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFF334155)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 64,
                          height: 64,
                          color: const Color(0xFF0F172A),
                          child: _selectedLandmark!.fullImageUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: _selectedLandmark!.fullImageUrl,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 150,
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.landscape, color: Colors.grey),
                                )
                              : const Icon(Icons.landscape, color: Colors.grey),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _selectedLandmark!.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Score: ${_selectedLandmark!.score.toStringAsFixed(1)} • ${_selectedLandmark!.visitCount} Visits',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20, color: Color(0xFF94A3B8)),
                        onPressed: () {
                          setState(() {
                            _selectedLandmark = null;
                          });
                        },
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          final lm = _selectedLandmark!;
                          widget.onVisitTap(lm);
                        },
                        icon: const Icon(Icons.place, size: 16),
                        label: const Text('Visit'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: const Color(0xFF0F172A),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white70)),
        ],
      ),
    );
  }
}
