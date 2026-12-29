# Yatrio — Offline-First Public Bus Navigation (Delhi GTFS)

**Yatrio** is an Android-only, offline-first public bus navigation application built with **Flutter**, **SQLite**, **Go**, and **PostgreSQL**. It is powered by the official **Delhi GTFS** dataset (DTC & DIMTS) and includes offline stop/route autocomplete, sequence-verified direct and 1-transfer journey planning, interactive OpenStreetMap navigation with live GPS and simulated Demo Mode, and **Sathi**, a bilingual voice assistant.

---

## Repository Structure

```text
yatrio/
├── frontend/                  # Flutter + Dart mobile application
│   ├── assets/
│   │   ├── branding/          # Yatrio logos and app icons
│   │   ├── database/          # Prebuilt gzip-compressed Delhi SQLite DB (transit.db.gz)
│   │   └── images/            # Splash, onboarding, and Sathi assets
│   ├── lib/
│   │   ├── core/              # Constants, SQLite helper/migrations, router, theme, widgets
│   │   ├── data/              # Models, OSM/cache sources, fallback repository
│   │   ├── features/
│   │   │   ├── auth/          # Sign-in and sign-up screens
│   │   │   ├── city_selection/# City selector (Delhi active)
│   │   │   ├── home/          # Home dashboard & search entry
│   │   │   ├── journey/       # Active/past journey screen
│   │   │   ├── map/           # Map tab, live tracking, TransitMapView
│   │   │   ├── navigation/    # Demo simulation service, stop/bus markers, stop info sheet
│   │   │   ├── offline_transit/# GTFS models, repositories, route & schedule services
│   │   │   ├── onboarding/    # First-launch onboarding
│   │   │   ├── routes/        # Route results & bus details screens
│   │   │   ├── search/        # Debounced FROM/TO autocomplete, history, SearchProvider
│   │   │   ├── settings/      # Language, offline maps, and preferences
│   │   │   └── splash/        # Branded splash & offline setup recovery screen
│   │   ├── providers/         # NavigationProvider, FavouriteProvider, VoiceAssistantProvider
│   │   ├── screens/           # ActiveNavigationScreen & FavouriteRoutesScreen
│   │   ├── services/          # Auth, remote transit, favourites, Sathi voice & GPS filter
│   │   ├── state/             # AppState, JourneyState, LocationProvider, MapProvider
│   │   └── widgets/           # Sathi floating button/panel, stop details sheet
│   └── test/                  # 67 unit & widget tests
│
├── backend/                   # Go 1.27 cloud API (Aiven PostgreSQL + Railway)
│   ├── cmd/
│   │   ├── server/            # HTTP server entrypoint (auto-seeds empty transit tables)
│   │   └── gtfs-import/       # CLI importer for PostgreSQL (-dir or -zip)
│   ├── data/                  # Bundled staticData.zip for containerized auto-seeding
│   ├── internal/              # Auth (Firebase + JWT), transit, OSM proxy, favourites, nav
│   ├── migrations/            # Embedded PostgreSQL SQL migrations (001–005)
│   ├── Dockerfile             # Multi-stage Alpine container
│   └── railway.toml           # Railway deployment & /healthz config
│
├── tooling/                   # Dart CLI GTFS-to-SQLite pipeline
│   ├── gtfs/
│   │   ├── source/            # staticData.zip
│   │   ├── importer/          # Streaming CSV parser, validator, schema builder
│   │   ├── out/               # Uncompressed transit.db build output
│   │   ├── reports/           # delhi_import_report.json
│   │   └── build_gtfs_db.dart # Builds & gzip-compresses transit.db.gz
│   └── test/                  # GTFS parser & transit.db validation tests
│
└── data/                      # Extracted Delhi GTFS text files (agency, stops, routes, etc.)
```

---

## Key Features & Functionality

### 1. Offline-First Delhi GTFS Database
- **Dataset**: Delhi Transport Corporation (DTC) & Delhi Integrated Multi-Modal Transit System (DIMTS) — **2** agencies, **2,574** routes, **6,862** stops, **80,357** trips, **2,737,136** stop times, and **965,607** shape points.
- **Prebuilt & Compressed**: Built offline via `tooling/gtfs/build_gtfs_db.dart`, compacted with `VACUUM`, and gzip-compressed to `frontend/assets/database/transit.db.gz` (**106.08 MB**).
- **Safe Migrations & Fast Startup**: `DatabaseHelper` decompresses `transit.db.gz` in a background `Isolate` on first launch, configures SQLite WAL/mmap/cache pragmas, and runs idempotent v3 schema migrations (`DatabaseMigrations.migrate`) without wiping user `favourite_routes`.

### 2. Intelligent Offline Route Search & Autocomplete
- **Debounced Local Autocomplete** (`StopAutocompleteService`): Triggers after >= 2 characters with a 300ms debounce, ignores stale async responses, and uses `COLLATE NOCASE` + bounded in-memory caching in `GtfsStopRepository`.
- **Ranked & Typed Suggestions** (`StopSuggestionList`): Prioritizes prefix matches over mid-string matches, highlights matched text, deduplicates stop names (max 10 stops), and displays separate `Bus Stop · Delhi` and `Bus Route` badges.
- **FROM / TO Journey Planning** (`SearchProvider`, `LocationSearchField`, `RecentSearches`): Independent origin and destination stop selection (retaining original `stop_id` and coordinates), swap/clear controls, GPS origin selection, recent stop history in `SharedPreferences`, and same-stop validation.
- **Sequence & Calendar-Aware Routing** (`OfflineRouteService`):
  - **Direct trips**: Enforces `stop_sequence` order (`s1.stop_sequence < s2.stop_sequence`), trip direction, `service_calendar` weekday & `start_date`/`end_date`, and `>= 24:00:00` GTFS times.
  - **One-transfer trips**: Uses bounded CTEs (`origin_trips` / `dest_trips`) for fast transfer matching at shared stops.
  - **Results & Trip Inspection** (`RouteResultsScreen`, `OfflineBusRouteCard`): Displays route number, operator, departure/arrival times, duration, stop count, transfer stop, a **View Stops** ordered timetable sheet, and **Start Navigation** bound to the exact selected trip and shape.

### 3. Navigation Mode (Demo Bus Stops & Live GPS)
- **Demo Mode** (`DemoNavigationService`, `NavigationProvider`): Animates a `DemoBusMarker` (explicitly labeled `DEMO`) progressively along the trip's `shapes.txt` polyline (or stop-to-stop fallback), with Play/Pause, Reset, Prev/Next Stop, and polyline scrubbing.
- **Journey Bus Stop Markers** (`BusStopMarker`): Renders stops along the selected route with 4 visual states (`completed`, `current`, `next`, `upcoming`) and non-overlapping current/next labels.
- **Stop Information Sheet** (`StopInformationSheet`): Tapping any stop marker opens a bottom sheet showing stop sequence, journey status, and GTFS routes serving that stop from local SQLite.
- **Live GPS Mode** (`GpsNoiseFilter`): Filters low-accuracy (>35m) and impossible-speed GPS fixes and snaps valid positions to the active route polyline.
- **Offline Map Caching** (`TransitMapView`, `OfflineCacheService`): Caches OpenStreetMap tiles locally in SQLite for offline viewing.

### 4. Sathi Voice Assistant
- Bilingual (**English** & **Hindi**) voice announcements (`SathiVoiceService`, `SathiNavigationEngine`) for approaching stops, route changes, and arrival.
- Responsive `SathiFloatingButton` and `SathiAssistantPanel` supporting voice commands, mute/unmute, and navigation status queries.

### 5. Cloud Backend (`backend/`)
- **Tech Stack**: Go 1.27, `pgx/v5` (Aiven PostgreSQL), Firebase Admin SDK + JWT auth, OpenStreetMap Nominatim/Overpass proxy.
- **Auto-Seeding**: `cmd/server` runs SQL migrations, seeds `cities`, and asynchronously runs `database.EnsureTransitDataLoaded` from `data/staticData.zip` if `bus_stops`/`bus_routes` are empty.
- **API Endpoints**:
  - Public: `GET /healthz`, `GET /api/v1/cities`, `GET /api/v1/stops`, `GET /api/v1/routes`, `GET /api/v1/osm/places`, `GET /api/v1/osm/stops/nearby`
  - Auth & User Sync: `POST /api/v1/auth/firebase`, `POST /api/v1/auth/refresh`, `GET /api/v1/me`, `PATCH /api/v1/me/preferences`, `/api/favourites`, `/api/favourites/stops`, `/api/v1/navigation/sessions`

---

## Development & Verification

### 1. Rebuild the Offline GTFS SQLite Database (`tooling/`)
```powershell
cd tooling
dart pub get
dart run gtfs/build_gtfs_db.dart
dart test
```
This outputs `tooling/gtfs/out/transit.db`, compresses it to `frontend/assets/database/transit.db.gz`, and writes `tooling/gtfs/reports/delhi_import_report.json`.

### 2. Run the Go Backend (`backend/`)
Configure `backend/.env` (`DATABASE_URL`, `FIREBASE_PROJECT_ID`, `FIREBASE_CREDENTIALS_JSON`, `JWT_SECRET`), then:
```powershell
cd backend
go test ./...
go run ./cmd/server
```
To manually import GTFS into PostgreSQL:
```powershell
go run ./cmd/gtfs-import -zip data/staticData.zip
```

### 3. Run & Test the Flutter App (`frontend/`)
```powershell
cd frontend
flutter pub get
flutter analyze
flutter test
```
