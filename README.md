# 📍 StudySpot Map

> Find, rate, and navigate to study spots around campus.

StudySpot Map is an Android app for anyone who needs a good place to study, such as students and remote workers. It shows study places such as libraries, cafes, classrooms, lounges, study hubs, and parks on a map. You can rate them on six criteria, warn others about problems like broken outlets or slow Wi-Fi, and get in-app directions to get there.

## Current version

![Version](https://img.shields.io/badge/version-2.0.0-blue) ![Platform](https://img.shields.io/badge/platform-Android-green) ![Flutter](https://img.shields.io/badge/frontend-Flutter-blue) ![Java](https://img.shields.io/badge/backend-Java%2021-orange)

Version **2.0.0 (build 20)** uses Flutter and Dart for the Android interface. The Java/Spring Boot backend runs on Render and uses Supabase PostgreSQL for shared data. The former React/Capacitor application remains in `frontend/` for reference; it is not the current mobile application.

## Features

- **Explore:** Search and filter study spots by place type and study preferences. Clear filters when no spots match.
- **Campus map:** View and add location pins using OpenStreetMap.
- **Ratings and reviews:** Rate six criteria using stars: Quiet, Outlets, Space, Clean, Wi-Fi, and Comfort. View numeric averages and submit written reviews.
- **Study spot recommendations:** Scores use place-type weights or the user's selected study criteria.
- **Opening hours:** Minute-level AM/PM schedules, overnight hours, 24-hour operation, and open/closed status based on Philippine time (UTC+8).
- **Bookmarks:** Save favorite spots locally on the device.
- **Issue reporting:** Report broken outlets, slow or unavailable Wi-Fi, noise, cleanliness issues, overcrowding, and other concerns.
- **GPS and navigation:** View location and distance, request routes, and follow foreground live guidance with pause and explicit recalculation.
- **Shared data:** Add spots, ratings, reviews, and reports through the online backend. Refresh to retrieve other users' updates.

### Supported place types

| | |
| --- | --- |
| Library | Cafe |
| Classrooms | Student Lounges |
| Study Hubs | Park or Botanical Gardens |

### Travel modes

| Mode | Current behavior |
| --- | --- |
| Walk | Mapped walking routes and estimated travel time |
| Car | Mapped driving routes and estimated travel time |
| Motorcycle | Clearly labeled car-route approximation; no motorcycle ETA |
| Jeepney | Journey-planning interface and backend; verified street paths are not yet published, so journeys are currently unavailable |

### Documented jeepney routes

The repository includes the following research routes, based on [Batangas City Ordinance No. 23, Series of 2019](https://www.batangascity.gov.ph/web/images/Ordinances2019/ORDINANCENO.23S.2019.pdf):

| Route | Signboard | Street geometry |
| --- | --- | --- |
| Batangas – Alangilan | Alangilan | Not yet verified |
| Batangas – Balagtas | Balagtas | Not yet verified |

These routes are included for documentation even though their street geometry, boarding landmarks, and directions are not yet verified. They remain unpublished in the app’s route database.

Jeepney route names alone do not establish verified street geometry. The planner supports direct rides and up to two transfers, but actual mapped-walking ranking and real journey validation remain pending. No fares, schedules, or live arrivals are provided.

## Technology stack

| Component | Technology |
| --- | --- |
| Android application | Flutter / Dart |
| Map | flutter_map, OpenStreetMap, latlong2 |
| Location | geolocator |
| Local bookmarks | shared_preferences |
| API communication | Dart http |
| Backend | Java 21, Spring Boot 3.5.16, JdbcClient |
| Database | Supabase PostgreSQL |
| Hosting | Render, Docker |
| Build tools | Flutter SDK, Android SDK/NDK, Gradle, Maven |
| Legacy frontend | React, Vite, Capacitor, Leaflet |

## System architecture

```mermaid
flowchart TD
    A[Flutter Android application] -->|HTTPS REST API| B[Java Spring Boot on Render]
    B -->|JDBC| C[(Supabase PostgreSQL)]
    A --> D[Local bookmarks]
    A --> E[Device GPS]
    A --> F[OpenStreetMap tiles]
    A --> G[FOSSGIS / OSRM routing]
```

The current application connects automatically to `https://studyspot-api-l67a.onrender.com`. It has no demo or connection setup screen. Allow up to two minutes for a cold backend startup. Internet access is required for shared data, map tiles, and route requests.

## Object-oriented programming principles

### Encapsulation

- `StudySpot` keeps its database dependency in a private final `JdbcClient` field and uses internal validation helpers.
- Java records represent request data and opening-hour values with immutable fields.
- Flutter state classes such as `_HomeState` and `_NavigationPageState` manage their screen state internally.

### Inheritance

- `StudySpotApp` and `SpotCard` extend Flutter's `StatelessWidget`.
- `Home`, `AddSpot`, and `NavigationPage` extend `StatefulWidget`; their state classes extend `State<T>`.
- The current native Android `MainActivity`, included in the source archive, extends Flutter's activity class.

### Polymorphism

- Flutter widgets override `build()` to provide different interfaces through the common widget framework.
- Stateful widgets override `createState()` to return their corresponding state implementations.
- `MobileCors` implements Spring's `WebMvcConfigurer` interface and overrides `addCorsMappings()`.

### Abstraction

- The Flutter `Api` class separates HTTP communication from the user interface.
- The `Spot` model provides methods for calculating scores and checking opening hours without exposing those calculations to every screen.
- `OpeningHours` centralizes schedule validation and compatibility with older clients.
- REST endpoints and `JdbcClient` hide database implementation details from the mobile application.

### UML class diagram (selected classes)

```mermaid
classDiagram
    class StatelessWidget
    class StatefulWidget
    class StudySpotApp
    class Home
    class AddSpot
    class NavigationPage
    class Spot {
        +average(index) double
        +score() double
        +isOpen(utc) bool
    }
    class Api
    class StudySpot {
        -JdbcClient db
        +list()
        +add(SpotInput)
        +locate(id, LocationInput)
        +rate(id, RatingInput)
        +report(id, ReportInput)
    }
    class OpeningHours {
        <<record>>
        +from()
    }
    class JeepneyController
    class MobileCors
    class WebMvcConfigurer {
        <<interface>>
    }
    StudySpotApp --|> StatelessWidget
    Home --|> StatefulWidget
    AddSpot --|> StatefulWidget
    NavigationPage --|> StatefulWidget
    Home ..> Spot
    StudySpot ..> OpeningHours
    MobileCors ..|> WebMvcConfigurer
    Api ..> StudySpot : REST API
    Api ..> JeepneyController : journey API
```

## Repository structure

```text
OOP_S.E.N/
├── README.md
├── Build-Flutter-Android.ps1
├── StudySpot-Flutter-source.zip
├── Dockerfile
├── Start-StudySpot.cmd          # Legacy local backend launcher
├── start-backend.ps1
├── mobile_flutter/             # Current Android application
│   ├── README.md
│   ├── pubspec.yaml
│   ├── pubspec.lock
│   ├── analysis_options.yaml
│   └── lib/
│       ├── main.dart           # Screens, map, forms and bookmarks
│       ├── data.dart           # Models, scoring and API client
│       └── navigation.dart     # Routing and GPS guidance
├── backend/
│   ├── pom.xml
│   ├── supabase-ca.crt
│   └── src/main/
│       ├── java/studyspot/
│       │   ├── StudySpot.java
│       │   ├── OpeningHours.java
│       │   ├── JeepneyController.java
│       │   └── MobileCors.java
│       └── resources/application.properties
├── supabase/
│   ├── setup.sql
│   └── add-map-coordinates.sql
├── frontend/                   # Legacy React/Capacitor application
└── docs/android-testing.md     # Historical Android 1.6.1 test report
```

The complete source archive also contains the Flutter native Android project, Gradle wrapper, Flutter tests, database migration scripts, and delivery verification notes. These files are not all present as standalone files in the repository snapshot. Keep the archive alongside the build helper.

## Getting started

### Requirements

- Git
- Flutter 3.50.1 (version specified in the mobile project documentation)
- Java JDK 21
- Android Studio with Android SDK and NDK
- Android device running API 24 or newer
- Maven 3.9+ for backend development

Clone the repository:

```powershell
git clone https://github.com/zero0no1one/OOP_S.E.N.git
cd OOP_S.E.N
flutter doctor
flutter doctor --android-licenses
```

### Build the current Android APK (Windows)

From the repository root, run:

```powershell
./Build-Flutter-Android.ps1
```

If the native Android project is missing, the helper restores missing Flutter files from `StudySpot-Flutter-source.zip` without overwriting existing files. It installs dependencies and builds a release APK.

Output:

```text
mobile_flutter/build/app/outputs/flutter-apk/app-release.apk
```

Alternatively, extract the complete archive into a separate folder, open its `mobile_flutter` directory, and run:

```powershell
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

Install the resulting APK on an Android device. For development with a connected device, use `flutter devices` and `flutter run` from the complete Flutter project.

### Updating an existing installation

The application ID remains `app.studyspot.map`. To update an existing installation, use the original private signing key via `STUDYSPOT_KEYSTORE` and the appropriate signing credentials. Do not commit signing keys or passwords. A differently signed APK cannot update the original installation. The native activity includes one-time migration of legacy WebView bookmarks; physical upgrade verification is still pending. Do not uninstall the old app before testing migration.

## Backend and database setup

The existing hosted API is used automatically by the Flutter client. A separate backend is only necessary for development or independent deployment.

### Supabase

For a fresh database, apply the following scripts in order using the Supabase SQL Editor:

1. `setup.sql`
2. `add-map-coordinates.sql`
3. `expand-place-types.sql`
4. `minute-hours-and-jeepneys.sql`

The last two scripts are inside `StudySpot-Flutter-source.zip`. For an existing project database, apply only outstanding migrations; never rerun the initial setup on existing data. The optional `jeepney-research.sql` seed is unpublished research data, not verified route coverage.

### Java backend

```powershell
cd backend
mvn package
cd ..
./start-backend.ps1 -DbHost 'YOUR-DATABASE-HOST' -DbUser 'YOUR-DATABASE-USERNAME'
```

Use your project's actual connection settings. The script prompts for the database password. Render deployment uses the root `Dockerfile` and server-side environment variables `DB_JDBC_URL`, `DB_USER`, and `DB_PASSWORD`. Use TLS certificate verification and keep credentials out of source control. The Flutter API origin is defined in `mobile_flutter/lib/data.dart`; change it for a separate deployment if necessary.

### REST API

| Method | Endpoint | Purpose |
| --- | --- | --- |
| GET | `/api/spots` | Retrieve spots, ratings and reports |
| POST | `/api/spots` | Create a study spot |
| PUT | `/api/spots/{id}/location` | Set map coordinates |
| POST | `/api/spots/{id}/ratings` | Submit a rating and review |
| POST | `/api/spots/{id}/reports` | Report an issue |
| GET | `/api/jeepney/journey` | Request a jeepney journey when verified coverage exists |

New spot requests support `opensMinute`, `closesMinute` (0–1439), and `open24Hours`. Legacy whole-hour requests remain supported. Older clients cannot represent exact overnight schedules.

## Testing and verification

After restoring or extracting the complete Flutter project:

```powershell
cd mobile_flutter
flutter pub get
flutter test
flutter analyze --no-fatal-infos
```

The bundled delivery notes report eight passing Flutter tests covering schedules, star inputs, save recovery, pending-save protection, minute selection, route errors, and navigation progress. They also report isolated database migration checks and transactional API write/readback checks. These are recorded project results, not a new test run.

Physical Android testing still needs to verify fresh installation, upgrade and bookmark migration, GPS movement, denied/approximate permissions, and Wi-Fi/mobile-data behavior. The [historical Android test report](docs/android-testing.md) concerns version 1.6.1 in demo mode and does not establish verification of version 2.0.0.

## Privacy and limitations

- GPS is requested with permission; live guidance stops when paused, closed, or backgrounded. GPS history is not stored.
- Explicit routing requests send endpoints to FOSSGIS/OSRM; jeepney planning sends endpoints to Java.
- Public map and routing services have usage limits and no guaranteed availability. No bulk/offline tile downloading is implemented.
- Shared submissions are anonymous; authentication and moderation are needed before broad public deployment.
- Bookmarks are device-local; shared records are refreshed rather than pushed in real time.
- The current supported platform is Android, not iOS.

## Legacy application

The `frontend/` directory contains the previous React/Vite/Capacitor application. For historical browser demo testing only:

```powershell
cd frontend
npm ci
npm run dev
```

Open `http://localhost:5173/?demo`. This is not the Flutter application. See [current mobile documentation](mobile_flutter/README.md) for the active build.

## Team members

| Name | Role | GitHub |
| --- | --- | --- |
| Edzel | Team Leader | [@zero0no1one](https://github.com/zero0no1one) |
| Sherwin | Android GPS & Navigation Testing | [@sherwinjrr](https://github.com/sherwinjrr) |
| Nicole | Features and Design | [@nxkolin](https://github.com/nxkolin) |


- [Flutter](https://flutter.dev/) and [Dart](https://dart.dev/)
- [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) and [tile usage policy](https://operations.osmfoundation.org/policies/tiles/)
- [FOSSGIS / OSRM routing service](https://routing.openstreetmap.de/about.html)
- [Spring Boot](https://spring.io/projects/spring-boot), [Supabase](https://supabase.com/), and [Render](https://render.com/)
- React, Capacitor, and Leaflet for the original prototype

Thank you for checking out **StudySpot Map**. Happy studying! 📚
