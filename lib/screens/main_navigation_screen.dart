import 'package:flutter/material.dart';
import '../services/landmark_repository.dart';
import '../widgets/api_key_dialog.dart';
import 'activity_screen.dart';
import 'add_landmark_screen.dart';
import 'landmarks_list_screen.dart';
import 'map_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final LandmarkRepository repository;

  const MainNavigationScreen({super.key, required this.repository});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    widget.repository.addListener(_onRepositoryUpdated);

    _pages = [
      MapScreen(repository: widget.repository),
      LandmarksListScreen(repository: widget.repository),
      ActivityScreen(repository: widget.repository),
      AddLandmarkScreen(
        repository: widget.repository,
        onLandmarkAdded: () {
          setState(() {
            _currentIndex = 1; // Switch to Landmarks List tab
          });
        },
      ),
    ];

    // Non-blocking background fetch on startup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.repository.fetchLandmarks();
    });
  }

  @override
  void dispose() {
    widget.repository.removeListener(_onRepositoryUpdated);
    super.dispose();
  }

  void _onRepositoryUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repository;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.explore, size: 22),
            SizedBox(width: 8),
            Text(
              'Smart Landmarks',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          // Live Sync Status Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: repo.isOffline ? Colors.amber.withValues(alpha: 0.2) : Colors.white12,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: repo.isOffline ? Colors.amber : Colors.white24,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: repo.isOffline ? Colors.amber : const Color(0xFF10B981),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  repo.isOffline ? 'Offline' : 'Online',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Refresh Button
          IconButton(
            icon: repo.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.refresh),
            tooltip: 'Refresh Data',
            onPressed: repo.isLoading ? null : () => repo.fetchLandmarks(),
          ),

          // API Key & Settings Button
          IconButton(
            icon: const Icon(Icons.key),
            tooltip: 'API Key Settings',
            onPressed: () => ApiKeyDialog.show(context, repo),
          ),
          const SizedBox(width: 4),
        ],
      ),

      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),

      // Material 3 NavigationBar with Crisp Icons & Pill Indicators
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_headline_outlined),
            selectedIcon: Icon(Icons.view_headline),
            label: 'Landmarks',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_location_alt_outlined),
            selectedIcon: Icon(Icons.add_location_alt),
            label: 'Add',
          ),
        ],
      ),
    );
  }
}
