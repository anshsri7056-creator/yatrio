# Yatrio GTFS Tooling

Builds the prebuilt offline SQLite transit database (`frontend/assets/database/transit.db`) from a GTFS ZIP archive using streaming CSV parsing and batched SQLite transactions.

## Usage
```bash
cd tooling
dart pub get
dart run gtfs/build_gtfs_db.dart --zip gtfs/source/staticData.zip --out ../frontend/assets/database/transit.db --city Delhi
```

Use `--sample` for a smaller 1,500-trip development build.
