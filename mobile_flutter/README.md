## Version 2.1.1 place markers

Map spots now use the corresponding place-type icon: book, cafe cup, classroom board, lounge chair, study lamp or tree. The same badge is used in map previews and navigation destinations. Add spot previews the selected type; GPS and manually selected route starts keep their separate symbols. Tapping a browsing marker still opens its spot details. No database migration or additional API is required.

## Version 2.1 visual redesign

Cream and forest green, Book + Pin logo (option 1), locally drawn rounded outline icons, adaptive Android launcher artwork, and numeric circular score rings. Unrated spots show an empty ring. Existing rating calculations, stars, bookmarks, API and database remain in use. SVG logo source is in branding/. No new external API or icon dependency is introduced.

# StudySpot Android — Flutter 2.1

The active mobile app uses Flutter/Dart. Android only (API 24+); no supported iOS build. Java 21/Spring Boot remains on Render, with Supabase PostgreSQL for shared spots, ratings and reports. Flutter still uses Gradle to build Android.

The app opens https://studyspot-api-l67a.onrender.com automatically. No demo or setup screen. Allow up to two minutes for Render wake-up. Refresh to see other users' updates; there is no real-time push. Bookmarks remain on each device.

## Build and test

Install Flutter 3.50.1, Java 21 and Android SDK/NDK. Accept the SDK license with flutter doctor --android-licenses.

```powershell
cd mobile_flutter
flutter pub get
flutter test
flutter analyze --no-fatal-infos
flutter build apk --release
```

Output: build/app/outputs/flutter-apk/app-release.apk.

For an upgrade, set STUDYSPOT_KEYSTORE to the original private keystore before building. Optional STUDYSPOT_STORE_PASSWORD and STUDYSPOT_KEY_PASSWORD default to android for the existing prototype key (alias androiddebugkey). Never commit the key. A different local signing key cannot update the existing installation.

Application ID app.studyspot.map is retained; version 2.1.1 uses code 22. MainActivity reads studyspot-saved from the former WebView origin https://localhost/ and migrates bookmarks once. Physical upgrade testing must retain the old app's data: do not uninstall first.

## Database and backend

For the existing database apply supabase/minute-hours-and-jeepneys.sql, then the optional unpublished supabase/jeepney-research.sql seed. Existing records are preserved. For a fresh database first apply setup.sql, add-map-coordinates.sql and expand-place-types.sql. Never rerun setup.sql on existing data.

Build backend with mvn package. Render uses the root Dockerfile and existing DB_JDBC_URL, DB_USER and DB_PASSWORD environment variables. Keep credentials on the server.

POST /api/spots accepts opensMinute/closesMinute (0–1439) and open24Hours; legacy opens/closes requests remain supported. GET includes new snake_case minute fields and legacy whole-hour equivalents. Overnight schedules use a 0–24 envelope for older APKs, which cannot show exact overnight times. Equal times require Open 24 hours. Schedules use Philippine time (UTC+8).

## Free services and limitations

- flutter_map renders OpenStreetMap tiles with attribution; no bulk/offline downloads. https://operations.osmfoundation.org/policies/tiles/
- Free FOSSGIS/OSRM foot and car routes: https://routing.openstreetmap.de/about.html . Requests are spaced by 1.2 seconds. Public service availability is not guaranteed.
- Motorcycle uses a clearly labeled car-route approximation, without a motorcycle ETA.
- GPS requires permission on tap. Guidance stops when paused, leaving navigation, or backgrounding. GPS history is not stored. Explicit route requests send endpoints to FOSSGIS; Jeepney planning also sends endpoints to Java.
- Jeepney coverage is limited to verified Batangas City paths. No street paths/directions currently meet verification, so the app explicitly reports unavailable. The official city ordinance establishes route names only; research seeds stay unpublished. No invented paths, fares, timetables or live arrivals.
- The Java planner supports direct rides and up to two transfers, ranking by transfers then estimated straight-line access walking. Flutter resolves mapped walking connectors before drawing journeys. Ranking by actual mapped walking distance remains a prerequisite before publishing coverage.
- Shared records use anonymous submissions under the existing backend design; bookmarks are local.

The legacy React/Capacitor frontend can remain for reference in the repository. Build mobile_flutter for the current app. Six place types, horizontally scrolling filters and the team's Clear filters behavior carry forward.

Desktop tests do not prove physical upgrade/bookmark migration, GPS movement, or Wi-Fi/mobile-data behavior. Complete those checks on Android devices.
