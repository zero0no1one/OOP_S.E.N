# StudySpot 2.1.1 — Place-type map markers

Map spots display their own category icon: Library, Cafe, Classrooms, Student Lounges, Study Hubs, and Park or Botanical Gardens. Add spot previews the selected category. GPS and route-start markers remain distinct. This uses the existing stored place types and needs no new API or database migration.

The full source is in **StudySpot-Flutter-source.zip**; use the root build helper or extract the archive to build the complete Android project.

---

# StudySpot 2.1 — Cream and forest green

The Android redesign adds logo 1 (Book + Pin), bundled rounded outline icons, cream/green surfaces, and circular numeric score rings. App ID and signing certificate are retained for upgrades. Eleven Flutter tests cover the existing flows plus the phone-size design, larger text and accessible unrated state.

The complete current source is in **StudySpot-Flutter-source.zip**. Run `./Build-Flutter-Android.ps1` from the repository, or extract the source ZIP to a fresh directory and build `mobile_flutter/`. The helper restores missing source and refreshes managed Android branding resources without replacing other source edits.

---

# Current Flutter Android build

The complete buildable Flutter/Java source is in **StudySpot-Flutter-source.zip**. Extract it to a new folder, or run `./Build-Flutter-Android.ps1` from this repository after installing Flutter and the Android SDK. The script restores missing Android project files from the bundled archive without replacing existing source edits, then builds the APK. Keep the archive beside the script.

The `mobile_flutter` screens are the current app; `frontend` and the team documentation below remain legacy reference. Android only. Java on Render and Supabase remain in use. Minute/AM–PM hours, stars for criterion input, numeric averages, bookmarks, and in-app travel modes are implemented. Jeepney street paths remain unpublished pending verification.

---

# 📍 StudySpot Map

> **Find, rate, and navigate to the best study spots on campus.**

An Android study-spot app centered on Batangas State University – The National Engineering University, Alangilan. React provides the interface, Capacitor packages it as an Android app, Java 21 / Spring Boot provides the REST API, and Supabase PostgreSQL stores spots, ratings, reviews, reports, and map pins.

## Features

- Leaflet and OpenStreetMap campus map with no map API key.
- Add spots, pin locations, rate six criteria, write reviews, report issues, and bookmark spots.
- Navigation stays inside StudySpot. Open a pinned spot, tap **Navigate here**, then **Use GPS & route** or **Choose start on map**. The app draws a walking route, estimates walking time, and provides a scrollable directions list. **Start live guidance** follows foreground GPS; **Pause guidance**, closing navigation, or hiding the app stops the watch. **Recalculate** explicitly requests a new route. Routes follow mapped paths and can stop short of an indoor destination; the app displays the remaining gap.
- Opening and closing times use a compact popup with a scrollable list capped at 220px (about five choices).
- Tap **Use my location** for a GPS snapshot, a map marker, and straight-line distances to pinned spots. Tap **Refresh my location** after moving.
- GPS uses the free Capacitor Geolocation plugin and the device's location service. Distances are calculated on the device with the Haversine formula; they are not walking routes or travel times.
- GPS is requested on tap. Normal GPS distance snapshots expire after five minutes. Live navigation watches run only while its screen is active and visible. Position is not saved to Java or Supabase. Map tiles load for the visible area; routing sends coordinates as described below.
- Demo mode starts empty and resets changes on reload. Live records persist in Supabase.

## OOP Principles Applied

The object-oriented code is in the Java / Spring Boot backend (`backend/src/main/java/studyspot/`) and the Android shell (`MainActivity.java`). The React frontend is built from modules and function components that follow the same ideas of hiding details and exposing a small interface.

### Encapsulation
- `StudySpot.java` keeps its database handle as a `private final JdbcClient db`, injected through the constructor, so outside code cannot replace or change it.
- Allowed values are kept in `private static final Set<String>` constants (`ZONES`, `TYPES`, `ISSUES`).
- Validation helpers (`clean`, `require`, `validateLocation`, `addToSpot`) are `private static`, so they cannot be called from outside the class.
- Request bodies are Java `record`s (`SpotInput`, `RatingInput`, `ReportInput`, `LocationInput`) whose fields are private and final, so a request cannot be changed after it is received.
- On the frontend, `useLocation.js` keeps GPS state and watch handling to itself, and `routeClient.js` hides how a route is fetched.

### Inheritance
- `MainActivity extends BridgeActivity` inherits Capacitor's Android web-view and plugin behavior, so the app's activity is a one-line class.
- `MobileCors implements WebMvcConfigurer` inherits Spring MVC's configuration contract and only supplies the CORS rules for the Android app.

### Polymorphism
- `MobileCors` overrides `addCorsMappings(CorsRegistry)`. Spring calls it through the `WebMvcConfigurer` type without knowing the concrete class.
- Spring picks a different `@ExceptionHandler` depending on the exception type: `ResponseStatusException` returns its own status and message, and `DataIntegrityViolationException` returns `409 Conflict`.
- `StudySpot` depends on `JdbcClient` rather than a specific database driver.

### Abstraction
- The REST API (`GET/POST /api/spots`, `/ratings`, `/reports`, `PUT /location`) is a simple contract. The frontend never sees SQL or JDBC.
- `JdbcClient` hides JDBC connections, statements, and result sets behind `db.sql(...).query(...)`.
- Frontend modules separate concerns: `distance.js` (Haversine math), `navigation.js` (route parsing and progress), `routeClient.js` (route requests), and `model.js` (rating scores and open/closed rules).

## Project Structure

```text
OOP_S.E.N/
├─ .gitignore
├─ README.md
├─ Start-StudySpot.cmd
├─ start-backend.ps1
├─ backend/
│  ├─ pom.xml
│  ├─ supabase-ca.crt
│  └─ src/main/
│     ├─ java/studyspot/
│     │  ├─ StudySpot.java
│     │  └─ MobileCors.java
│     └─ resources/
│        └─ application.properties
├─ frontend/
│  ├─ index.html
│  ├─ package.json
│  ├─ capacitor.config.json
│  ├─ vite.config.js
│  ├─ android/
│  │  └─ app/src/main/java/app/studyspot/map/MainActivity.java
│  ├─ ios/
│  └─ src/
│     ├─ main.jsx
│     ├─ CampusMap.jsx
│     ├─ NavigationScreen.jsx
│     ├─ NavigationLink.jsx
│     ├─ TimePicker.jsx
│     ├─ useLocation.js
│     ├─ routeClient.js
│     ├─ navigation.js
│     ├─ distance.js
│     ├─ model.js
│     ├─ style.css
│     ├─ distance.test.js
│     └─ navigation.test.js
├─ supabase/
│  ├─ setup.sql
│  └─ add-map-coordinates.sql
└─ docs/
   └─ android-testing.md
```

### UML Class Diagram

```mermaid
classDiagram
    class StudySpot {
        -JdbcClient db
        +list()
        +add(SpotInput)
        +locate(id, LocationInput)
        +rate(id, RatingInput)
        +report(id, ReportInput)
    }
    class SpotInput {
        <<record>>
    }
    class RatingInput {
        <<record>>
    }
    class ReportInput {
        <<record>>
    }
    class WebMvcConfigurer {
        <<interface>>
    }
    class MobileCors {
        +addCorsMappings()
    }
    class BridgeActivity
    class MainActivity

    StudySpot ..> SpotInput : receives
    StudySpot ..> RatingInput : receives
    StudySpot ..> ReportInput : receives
    MobileCors ..|> WebMvcConfigurer : implements
    MainActivity --|> BridgeActivity : extends
```

## How to Run the Program

The steps below cover the requirements, the browser demo, the Java backend, and the Android APK.

### Requirements

- Node.js 22.12+ and npm
- Java JDK 21 and Maven 3.9+
- Android Studio with Android SDK 36 for an APK build
- A configured Supabase database for live mode; demo mode needs no database

### Run the browser demo

```powershell
cd frontend
npm ci
npm run dev
```

Open http://localhost:5173/?demo. Browser location requires permission and HTTPS or localhost. An ordinary HTTP LAN address does not support browser GPS; use the Android APK on a phone. Internet access is needed for map tiles.

### Run the Java backend

The database schema scripts are in `supabase/`. For a **new database**, run `setup.sql` and then `add-map-coordinates.sql` once using the Supabase SQL Editor. These scripts are already applied to the original project's database; do not rerun them there. Set a password for the dedicated `studyspot_api` database login privately in Supabase. No database password or API secret is included in this repository.

Build the backend:

```powershell
cd backend
mvn package
cd ..
./start-backend.ps1 -DbHost 'YOUR-DATABASE-HOST' -DbUser 'YOUR-DATABASE-USERNAME'
```

The script prompts for the database password without displaying it. It defaults to the original project's public database hostname and `studyspot_api` username. For a Session pooler, pass its hostname, port, and the `studyspot_api.PROJECT_REF` username using `-DbHost`, `-DbPort`, and `-DbUser`. Use the connection settings from your project's dashboard. The bundled public CA certificate is used for TLS certificate verification; use `-CertificatePath` if your project requires a different CA.

For local browser live mode, keep Java on port 8080, run the frontend, and open http://localhost:5173 without `?demo`. Vite proxies `/api` to Java on port 8080.

For Android testing, start Java on your local network:

```powershell
./start-backend.ps1 -LocalNetwork -Port 8081
```

Keep the PC and phone on the same Wi-Fi. Enter `http://YOUR-PC-WIFI-IP:8081` on the app's Connection screen. Windows may ask whether to allow Java on your private network. The Java server must remain running. `Start-StudySpot.cmd` launches this mode after the backend has been built.

For other hosts, Java also supports `DB_JDBC_URL`, `DB_USER`, `DB_PASSWORD`, and `SERVER_ADDRESS` environment variables. The JDBC URL must use `sslmode=verify-full` and the appropriate `sslrootcert` path. Store credentials in the hosting environment, never in frontend variables.

### Build an Android APK

```powershell
cd frontend
npm ci
npm run build
npx cap sync android
npx cap open android
```

In Android Studio, install the requested SDK, let Gradle sync, and build the debug APK. Alternatively, with JDK 21, `ANDROID_HOME`, and the SDK configured:

```powershell
cd android
./gradlew.bat assembleDebug
```

The output is `frontend/android/app/build/outputs/apk/debug/app-debug.apk`. The debug build allows local HTTP for Wi-Fi testing. For public use, host the Java backend at an HTTPS URL. This prototype uses anonymous submissions; authentication and moderation need to be added before a public deployment.

Location permissions are declared in the Android manifest. Test on a physical phone with Location enabled: allow or deny permission, refresh after moving, and compare distances to a known pin. No background location permission is requested. iOS source is included but has not been built or tested here; run `npx cap sync ios` on a Mac before building with Xcode.

### Tests

```powershell
cd frontend
node --test src/distance.test.js src/navigation.test.js
npm run build
```

Tests cover distance math, invalid coordinates, the dedicated foot-route endpoint, missing routes, maneuver instructions, route progress, and off-route detection. A public-campus route request also succeeded. Test both scrollable time pickers and GPS navigation on a physical Android phone.

## Sample Screenshots / Output / Highlights

| Campus Map | Spot Details & Ratings |
| :---: | :---: |
| ![Campus map](docs/screenshots/map.png) | ![Spot details](docs/screenshots/spot-details.png) |

| Walking Navigation | Add a Spot |
| :---: | :---: |
| ![Navigation](docs/screenshots/navigation.png) | ![Add spot](docs/screenshots/add-spot.png) |

**Highlights**
- Walking routes with turn-by-turn directions drawn right on the campus map.
- Live GPS guidance that stops when you pause or leave the screen.
- Demo mode works with no database, which is great for quick trials.
- Android GPS and navigation results are documented in [`docs/android-testing.md`](docs/android-testing.md).

## APIs and free services

- [Leaflet](https://leafletjs.com/) renders the map.
- [OpenStreetMap](https://www.openstreetmap.org/copyright) supplies map tiles, subject to its [tile usage policy](https://operations.osmfoundation.org/policies/tiles/). Attribution remains visible. No bulk/offline downloading is implemented.
- [Capacitor Geolocation](https://capacitorjs.com/docs/apis/geolocation) reads device location with permission. No paid routing API is used.
- The free FOSSGIS / OSRM foot service calculates routes without an API key. Pressing a route button sends the start and destination coordinates to that service, which logs requests. Live GPS updates stay in memory until the user explicitly recalculates. Route requests are limited to one every 1.2 seconds per app, with no automatic rerouting or bulk requests. Public service availability is not guaranteed; heavy usage requires arranging hosting. See https://routing.openstreetmap.de/about.html for attribution, privacy, and usage terms.
- The Java backend connects to Supabase through JDBC. Your Supabase plan's quotas still apply.

| Method | Route | Purpose |
| --- | --- | --- |
| GET | `/api/spots` | Load spots, ratings, and reports |
| POST | `/api/spots` | Create a spot |
| POST | `/api/spots/{id}/ratings` | Add a rating and review |
| POST | `/api/spots/{id}/reports` | Report an issue |
| PUT | `/api/spots/{id}/location` | Set a spot's map coordinates |

## Thank You

Thank you for checking out **StudySpot Map**! We built it to make finding a quiet, comfortable place to study on campus a little easier for every student. Happy studying! 📚

## Team Members

| Name | Role | GitHub |
| --- | --- | --- |
| Edzel | Team Leader | [@zero0no1one](https://github.com/zero0no1one) |
| *Member name* | *Role* | *@username* |
| *Member name* | *Role* | *@username* |

## Acknowledgment

We would like to thank:

- **Our instructor**, *[Instructor name]*, for the guidance and feedback throughout this project.
- **Batangas State University – The National Engineering University, Alangilan**, for the campus that inspired this app.
- The open-source communities behind **Leaflet**, **OpenStreetMap**, **OSRM / FOSSGIS**, **Capacitor**, **React**, and **Spring Boot**.
- **Supabase** for the free PostgreSQL hosting used by live mode.

