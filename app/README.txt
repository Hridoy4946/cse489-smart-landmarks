========================================================================
CSE 489: Mobile Application Development - Lab Exam
Smart Geo-Tagged Landmarks Application
========================================================================

PROJECT OVERVIEW
----------------
Smart Geo-Tagged Landmarks is a cross-platform mobile application developed in Flutter.
The application interacts with the faculty-provided REST API:
  https://labs.anontech.info/cse489/exm3/api.php
It enables users to explore, visit, filter, create, soft-delete, restore, and visualize
smart geo-tagged landmarks across Bangladesh with asynchronous background visit processing
and offline persistence.


FEATURES IMPLEMENTED
--------------------
1. Map View (Tab 1):
   - Real OpenStreetMap tile rendering centered on Bangladesh (23.6850° N, 90.3563° E).
   - Marker color reflecting server-computed activity score:
     * High Score (> 80): Green
     * Medium Score (41 - 80): Orange
     * Low Score (<= 40): Red
   - Marker tap details preview card and direct "Visit Landmark" action.

2. Landmarks List (Tab 2):
   - Full list view displaying Title, Image, Score badge, Visit Count, and Avg Distance.
   - Search by landmark title.
   - Minimum score filter slider (0 - 100).
   - Sorting options: Score (High to Low / Low to High), Most Visited, Title (A-Z).
   - Soft Delete landmark with instant undo SnackBar.
   - Soft Deleted Landmarks dialog allowing full restoration.

3. Activity Screen / Visit History (Tab 3):
   - Log of recent visit requests displaying Landmark Name, Visit Time, User GPS coordinates,
     calculated Distance, and background job status chips (Completed, Pending Job, Queued Offline).
   - "Sync Now" button to drain the offline visit queue once connectivity is restored.

4. Add Landmark Screen (Tab 4):
   - Form fields for Title, Latitude, Longitude, and Image.
   - Real GPS auto-fetch using `geolocator`.
   - Real Camera / Gallery photo selection using `image_picker`.
   - Form validation and `multipart/form-data` upload (PHP $_FILES support).

5. API & Network Settings:
   - Dynamic Student API Key configuration dialog (supports semester key, default: 21201316).
   - Simulated Offline Mode toggle and real-time connectivity detection.


API USAGE
---------
Base URL: https://labs.anontech.info/cse489/exm3/api.php
Endpoints integrated:
- GET  ?action=get_landmarks&key=YOUR_KEY
- POST ?action=visit_landmark&key=YOUR_KEY (JSON payload: landmark_id, user_lat, user_lon) -> returns job_id
- GET  ?action=get_job_status&key=YOUR_KEY&job_id=JOB_ID -> polls until status == "done"
- POST ?action=create_landmark&key=YOUR_KEY (multipart/form-data for title, lat, lon, image)
- POST ?action=delete_landmark&key=YOUR_KEY (x-www-form-urlencoded id)
- POST ?action=restore_landmark&key=YOUR_KEY (x-www-form-urlencoded id)
- Handles HTTP 403 (invalid_or_expired_key) and 404 (job_not_found) gracefully.


OFFLINE STRATEGY
----------------
- Single-Source-of-Truth Repository pattern with `SharedPreferences` persistence.
- Fetched landmarks, visit history logs, offline queues, and API key settings are cached locally.
- When offline: visit requests are queued into an offline queue and assigned "Queued (Offline)" status.
- When network connectivity returns (detected via `connectivity_plus` or manual "Sync Now"), queued
  requests are automatically sent to the API and background polling commences until jobs resolve.


ARCHITECTURE USED
-----------------
- Clean Repository Pattern with Reactive State Management (`ChangeNotifier`).
- Separation of concerns:
  * `lib/models/`: Strongly typed Dart data models (`Landmark`, `VisitJob`, `VisitRecord`).
  * `lib/services/`: Network HTTP client (`ApiService`) & Reactive state cache (`LandmarkRepository`).
  * `lib/widgets/`: Modular, reusable UI components (`LandmarkCard`, `LandmarkMapWidget`, etc.).
  * `lib/screens/`: 4-tab Bottom Navigation screens (`MapScreen`, `LandmarksListScreen`, etc.).


CHALLENGES FACED
----------------
1. Asynchronous Visit Processing: The server returns `job_id` instead of instant distance calculation.
   Solved by implementing background periodic polling (`Timer.periodic`) that updates local state without
   blocking the main UI thread.
2. Multipart File Upload vs. JSON: Server requires `multipart/form-data` for `create_landmark` so
   `$_FILES['image']` is populated. Solved using `http.MultipartRequest`.
3. Offline Data Integrity: Ensured that offline visit queues persist across app restarts and sync cleanly
   upon network reconnection.
