import 'package:flutter/material.dart';
import '../services/landmark_repository.dart';

class ApiKeyDialog extends StatefulWidget {
  final LandmarkRepository repository;

  const ApiKeyDialog({super.key, required this.repository});

  static void show(BuildContext context, LandmarkRepository repository) {
    showDialog(
      context: context,
      builder: (context) => ApiKeyDialog(repository: repository),
    );
  }

  @override
  State<ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends State<ApiKeyDialog> {
  late TextEditingController _keyController;
  late bool _isOffline;

  @override
  void initState() {
    super.initState();
    _keyController = TextEditingController(text: widget.repository.apiKey);
    _isOffline = widget.repository.isOffline;
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.vpn_key, color: Color(0xFF0B3B36)),
          SizedBox(width: 8),
          Text('API Key & Offline Mode'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your assigned CSE 489 Student API Key:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _keyController,
              decoration: const InputDecoration(
                labelText: 'Student API Key',
                hintText: 'e.g. YOUR_ASSIGNED_SEMESTER_KEY',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.key),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),

            // Offline Mode Switch Tile
            Container(
              decoration: BoxDecoration(
                color: _isOffline ? Colors.orange.shade50 : const Color(0xFFF8FAF9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isOffline ? Colors.orange.shade300 : const Color(0xFFE2E8F0),
                ),
              ),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                title: const Text(
                  'Offline Mode',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: const Text(
                  'Bypass server key check & queue visits locally for offline testing.',
                  style: TextStyle(fontSize: 11),
                ),
                value: _isOffline,
                activeThumbColor: Colors.orange.shade800,
                onChanged: (val) {
                  setState(() {
                    _isOffline = val;
                  });
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final key = _keyController.text.trim();
            if (key.isNotEmpty) {
              widget.repository.setApiKey(key);
            }
            widget.repository.toggleOfflineMode(_isOffline);
            Navigator.of(context).pop();

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  _isOffline
                      ? 'Offline Mode Active. Visits will be queued locally!'
                      : 'API Key updated: $key. Fetching live landmarks...',
                ),
                backgroundColor: _isOffline ? Colors.orange.shade800 : const Color(0xFF0B3B36),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0B3B36),
            foregroundColor: Colors.white,
          ),
          child: const Text('Save & Apply'),
        ),
      ],
    );
  }
}
