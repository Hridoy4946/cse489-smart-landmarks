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
      backgroundColor: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFF334155), width: 1.2),
      ),
      title: const Row(
        children: [
          Icon(Icons.key, color: Color(0xFF10B981)),
          SizedBox(width: 10),
          Text(
            'API Key & Offline Mode',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your assigned CSE 489 Student API Key:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFFCBD5E1)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _keyController,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                labelText: 'Student API Key',
                labelStyle: TextStyle(color: Color(0xFF94A3B8)),
                hintText: 'e.g. 21201316',
                hintStyle: TextStyle(color: Color(0xFF64748B)),
                filled: true,
                fillColor: Color(0xFF0F172A),
                prefixIcon: Icon(Icons.key, color: Color(0xFF10B981)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide: BorderSide(color: Color(0xFF334155)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide: BorderSide(color: Color(0xFF334155)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(color: Color(0xFF334155)),
            const SizedBox(height: 8),

            // Offline Mode Switch Tile
            Container(
              decoration: BoxDecoration(
                color: _isOffline ? Colors.amber.shade900.withValues(alpha: 0.3) : const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isOffline ? Colors.amber : const Color(0xFF334155),
                ),
              ),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                title: Text(
                  'Offline Mode',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: _isOffline ? Colors.amber : Colors.white,
                  ),
                ),
                subtitle: const Text(
                  'Bypass server key check & queue visits locally for offline testing.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
                value: _isOffline,
                activeTrackColor: Colors.amber,
                activeThumbColor: Colors.white,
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
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF94A3B8),
          ),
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

            ScaffoldMessenger.of(context).clearSnackBars();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  _isOffline
                      ? 'Offline Mode Active. Visits will be queued locally!'
                      : 'API Key updated: $key. Fetching live landmarks...',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
                backgroundColor: _isOffline ? Colors.amber.shade900 : const Color(0xFF1E293B),
                duration: const Duration(seconds: 4),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            foregroundColor: const Color(0xFF0F172A),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Save & Apply',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
