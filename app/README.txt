========================================================================
CSE 489: Mobile Application Development - Lab Exam
Smart Geo-Tagged Landmarks Application
========================================================================

PROJECT OVERVIEW
----------------
Smart Geo-Tagged Landmarks is a cross-platform mobile application developed in Flutter.
The application interacts with the faculty-provided REST API:
  https://labs.anontech.info/cse489/exm3/api.php
It enables users to explore, visit, filter, create, soft-delete, restore, permanently delete,
and visualize smart geo-tagged landmarks across Bangladesh with asynchronous background visit
processing via Workmanager, offline persistence, proximity sorting/filtering, and a Cyber Emerald
Dark Glassmorphism UI/UX.


STUDENT & API KEY CONFIGURATION
-------------------------------
- Default Student API Key: 21201316
- Default Fallback Coordinates: Latitude 23.7734542, Longitude 90.4244838
- Dynamic Key Configuration: Tap the Key icon in the top right AppBar to enter your assigned
  semester API key or toggle Offline Mode on/off. Changing the API key resets `lastSyncedAt` until
  a successful remote fetch completes.
- Offline Mode: Bypasses server key validation and queues visit requests locally into an offline
  queue for testing.


HOW TO BUILD & RUN
------------------
Root Directory / `app` Submission Folder:
1. Fetch dependencies:
   $ flutter pub get

2. Run automated static analysis:
   $ dart analyze

3. Run full unit and widget test suite:
   $ flutter test

4. Run application on connected emulator/device:
   $ flutter run


FEATURES IMPLEMENTED
--------------------
1. Native Dark Launch & Glassmorphism Splash Screen:
   - Customized Android launch background (`#0F172A`) eliminating cold-start white flashes.
   - Branded glassmorphic splash screen (`SplashScreen`) featuring a cyber emerald compass
     emblem (`#10B981`), app title, subtitle, loading animation, and non-blocking background fetch.

2. Interactive Map View (Tab 1):
   - Real OpenStreetMap tile rendering centered on Bangladesh (23.6850° N, 90.3563° E).
   - Quick "Re-center Bangladesh" floating button, Current Location GPS button (`Icons.my_location`),
     and user location marker with fallback coordinates (`23.7734542`, `90.4244838`) when GPS is unavailable.
   - Collapsible Score Legend overlay reflecting server-computed activity score:
     - High Score (> 80): Green (#10B981)
     - Medium Score (41 - 80): Orange (#F59E0B)
     - Low Score (<= 40): Red (#EF4444)
   - Two-step marker selection displaying a floating glassmorphic preview card with direct "Visit" CTA.

3. Landmarks List (Tab 2):
   - Glassmorphic list view displaying Title, Image, Score badge, Visit Count, and formatted Avg Distance (meters/km).
   - Cache status banner displaying sync timestamp (`Synced Xm ago` / `Offline Cache Active`) and manual Refresh action.
   - Title search bar, glassmorphic Filter & Sort dropdown menu (`Icons.tune`), and dynamic category count chips
     (`All (N)`, `Nearby (N)`, `Top Rated (N)`, `Medium (N)`, `Low (N)`).
   - Proximity sorting (`Nearest First`) and `Nearby (< 100 km)` filter option with SnackBar feedback when
     location permissions are denied or location services are disabled.
   - Double-tap gesture anywhere on a landmark card for instant quick-visit.
   - Pull-to-refresh gesture (`RefreshIndicator`) for live API re-fetching.
   - Soft Delete landmark with instant 5-second Undo & Dismiss SnackBar alert.
   - Soft Deleted Landmarks dialog supporting both full Restoration and Permanent Deletion.

4. Activity Screen / Visit History (Tab 3):
   - Log of recent visit requests with glassmorphic summary header card and responsive vertical timeline connectors.
   - Displays Landmark Name, Visit Time, User GPS coordinates, calculated Distance (m), and background job
     status badges (Completed, Pending Job, Queued Offline, Failed).
   - "Sync Queue" button and Pull-to-Refresh gesture to drain the offline visit queue once connected.
   - "Clear Log" button to reset activity history.

5. Add Landmark Screen (Tab 4):
   - Form fields for Title, Latitude, and Longitude with dark slate inputs (`#0F172A`), white text, and `#334155` borders.
   - Real GPS auto-fetch using `geolocator` with accuracy settings and fallback coordinates (`23.7734542`, `90.4244838`).
   - Real Camera / Gallery photo selection using `image_picker`.
   - Built-in "Choose from Preset Photos" grid featuring 4 curated high-resolution landmark photos.
   - Form validation and `multipart/form-data` upload (PHP $_FILES support).


API USAGE
---------
Base URL: https://labs.anontech.info/cse489/exm3/api.php
Endpoints integrated:
1. GET  ?action=get_landmarks&key=YOUR_KEY
2. POST ?action=visit_landmark&key=YOUR_KEY (JSON payload: landmark_id, user_lat, user_lon) -> returns job_id
3. GET  ?action=get_job_status&key=YOUR_KEY&job_id=JOB_ID -> polled via Workmanager until status == "done"
4. POST ?action=create_landmark&key=YOUR_KEY (multipart/form-data for title, lat, lon, image)
5. POST ?action=delete_landmark&key=YOUR_KEY (x-www-form-urlencoded id)
6. POST ?action=restore_landmark&key=YOUR_KEY (x-www-form-urlencoded id)
- Safe WAF/HTML response guard (`_safeJsonDecode`) handling HTTP 403 (invalid_or_expired_key) and 404 (job_not_found) gracefully.


OFFLINE & BACKGROUND WORKMANAGER STRATEGY
---------------------------------------
- Single-Source-of-Truth Repository pattern with `SharedPreferences` persistence.
- Fetched landmarks, visit history logs, offline queues, sync timestamps (`lastSyncedAt`), and API key
  settings are cached locally.
- Workmanager Background Worker:
  - Top-level `@pragma('vm:entry-point') void callbackDispatcher()` initializes `Workmanager()`.
  - Background Task 1 (`pollJobStatus`): Enqueues a one-off background task with network connectivity
    constraint and exponential backoff that polls `get_job_status` until completion, resolving the visit
    record and landmark stats in `SharedPreferences`.
  - Background Task 2 (`syncOfflineQueue`): Enqueues a background task with network connectivity constraint
    and exponential backoff that drains `offline_queue`, submits pending visits, and updates records in
    `SharedPreferences`.
- When network connectivity returns (detected via `connectivity_plus` or manual "Sync Queue"), queued
  requests are submitted and background tasks run until jobs resolve.


ARCHITECTURE USED
-----------------
- Clean Repository Pattern with Reactive State Management (`ChangeNotifier`).
- Separation of concerns:
  - `lib/models/`: Strongly typed Dart data models (`Landmark`, `VisitJob`, `VisitRecord`).
  - `lib/services/`: Network HTTP client (`ApiService`), Workmanager Background Worker (`BackgroundWorker`),
    & Reactive state cache (`LandmarkRepository`).
  - `lib/widgets/`: Modular, reusable UI components (`LandmarkCard`, `LandmarkMapWidget`, `ApiKeyDialog`, etc.).
  - `lib/screens/`: 4-tab Bottom Navigation screens (`MapScreen`, `LandmarksListScreen`, `ActivityScreen`, `AddLandmarkScreen`).


CHALLENGES FACED & SOLUTIONS
----------------------------
1. Asynchronous Visit Processing with Workmanager: Background visit processing returns a `job_id` before
   distance calculation finishes. Solved by scheduling `Workmanager` one-off tasks with network constraints and
   exponential backoff while keeping `SharedPreferences` synchronized with foreground `ChangeNotifier` state.
2. Server Score & Image Sanitization: Unvisited landmarks returned `0.0` scores or missing images.
   Solved by preserving genuine seed scores and providing automatic scenic fallback images.
3. Offline Data Integrity: Ensured that offline visit queues and `lastSyncedAt` state persist across app
   restarts and drain cleanly upon network reconnection without duplicating records.