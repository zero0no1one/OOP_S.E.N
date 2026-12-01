<div align="center">

<img src="docs/readme-assets/studyspot-logo.png" alt="StudySpot Book and Pin logo" width="128" />

# 🌿 StudySpot
### Find your place to focus.

**A better study session starts with the right spot.**

`Android 7.0+` · `Flutter & Dart` · `Java 21` · `Spring Boot` · `Supabase`

### [📥 Download the latest Android APK](https://github.com/zero0no1one/OOP_S.E.N/releases/latest/download/StudySpot.apk)

*Requires Android 7.0 or later. Install over your existing app when updating to retain local data.*

[Features](#features) · [Preview](#preview) · [OOP Principles](#oop) · [Project Structure](#structure) · [Download & Run](#run) · [Team](#team)

</div>

---

## 📖 The idea behind StudySpot

Sometimes the hardest part of studying is finding somewhere to begin.

StudySpot helps students discover, compare, save, and navigate to study-friendly locations—from quiet libraries to comfortable cafes and outdoor spaces. It began with inspiration from Batangas State University – The National Engineering University, Alangilan, and supports spots beyond one campus.

**Find the right environment. Settle in. Make progress.**

<a id="features"></a>
## 📍 Find your next study spot

| Feature | What you can do |
|---|---|
| **Explore the map** | Recognize spots through icons matching their place type. |
| **Find your fit** | Search and filter by place type; prioritize the study conditions you need. |
| **Share your experience** | Rate six criteria with stars and leave a review. |
| **Compare ratings** | Read numeric averages inside circular score rings. |
| **Save favorites** | Bookmark places for your next study session. |
| **Check opening hours** | View minute-level schedules, overnight hours, and 24-hour locations. |
| **Navigate inside the app** | Preview routes and follow foreground GPS guidance. |
| **Help the community** | Add study spots and report issues. |

### Six types. More ways to study.

📖 **Library** · ☕ **Cafe** · 🏫 **Classrooms**  
🛋️ **Student Lounges** · 💡 **Study Hubs** · 🌳 **Park or Botanical Gardens**

### What makes a good study spot?

**Quiet · Outlets · Space · Clean · Wi-Fi · Comfort**

Each criterion accepts one to five stars. Overall ratings remain numeric. Selecting study needs changes the comparison score used to rank spots, so students can prioritize what matters to them.

<a id="preview"></a>
## 🎨 A calmer place to start

Warm cream surfaces, forest-green accents, a Book + Pin logo, and rounded icons bring the interface together.

<div align="center">
<img src="docs/readme-assets/app-preview.png" alt="Rendered StudySpot Flutter interface showing cream and green cards, bookmarks, and numeric score rings" width="320" />
</div>

*Rendered Flutter interface preview with illustrative sample data. It is not a screenshot of live community records.*

> **Stars collect your ratings. Numbers communicate the average.**

<a id="oop"></a>
## 🧩 OOP in action

StudySpot applies object-oriented programming through its Java backend, Android activity, and Flutter interface.

| Principle | Application in StudySpot |
|---|---|
| **Encapsulation** | The Java `StudySpot` controller holds its database dependency in a `private final JdbcClient db` field. Private helpers such as `clean` and `validateLocation` keep validation details within the controller. |
| **Inheritance** | Android's Java `MainActivity` extends `FlutterActivity`, inheriting Flutter's Android integration and specializing it for bookmark migration. |
| **Polymorphism** | `MobileCors` implements `WebMvcConfigurer` and overrides `addCorsMappings`. Spring invokes the implementation through the interface contract. Flutter's custom painters similarly override `paint`. |
| **Abstraction** | Flutter's `Api` class handles HTTP requests and JSON processing behind a small interface. The mobile app uses Java REST endpoints rather than accessing database credentials or SQL directly. |

### UML class diagram

```mermaid
classDiagram
    FlutterActivity <|-- MainActivity
    WebMvcConfigurer <|.. MobileCors
    StudySpot --> JdbcClient : accesses database
    StudySpot ..> OpeningHours : validates schedules
    StudySpot ..> SpotInput : accepts requests
    Api ..> StudySpot : HTTP requests

    class Api {
        <<Dart>>
        request()
        spots()
    }
    class StudySpot {
        <<Java>>
        -JdbcClient db
        list()
        add()
        rate()
        report()
    }
    class OpeningHours {
        <<record>>
        opensMinute
        closesMinute
        allDay
    }
```

*The diagram shows selected classes and their relationships, rather than every class in the project.*

<a id="structure"></a>
## 🏗️ Behind the app

```text
StudySpot/
├── mobile_flutter/            # Current Android application
│   ├── lib/                   # Screens, data, navigation, and design
│   ├── android/               # Android configuration and native activity
│   ├── branding/              # Book + Pin logo artwork
│   └── test/                  # Behavior and interface checks
├── backend/                   # Java / Spring Boot REST API
├── supabase/                  # Database setup and migration scripts
├── Dockerfile                 # Backend deployment configuration
└── Build-Flutter-Android.ps1   # Repository build helper
```

The complete Android project is available in `StudySpot-Flutter-source.zip`. The repository build helper restores missing files from that archive and refreshes managed Android branding resources. The legacy `frontend/` folder is retained for reference; `mobile_flutter/` is the current app.

### How everything connects

```mermaid
flowchart LR
    App[Flutter Android App] -->|HTTPS| API[Java API on Render]
    API -->|JDBC over TLS| DB[(Supabase PostgreSQL)]
    App --> Tiles[OpenStreetMap Tiles]
    App --> Routes[FOSSGIS / OSRM Routing]
    App --> GPS[Device GPS]
```

Shared **spots, ratings, reviews, and reports** are stored in Supabase's `studyspot` schema. Bookmarks remain on each user's device.

<a id="run"></a>
## 📥 Download & Run

1. Download the Android APK using the link at the top.
2. Open it on an Android 7.0+ phone and complete installation.
3. Launch StudySpot—it connects to the public server automatically.
4. Allow location access when you want GPS features.

**Updating?** Install over the existing app to retain its local data. The update must use the same signing certificate.

<details>
<summary><strong>For developers: build from source</strong></summary>

Install Flutter, Java 21, and the Android SDK components requested by the build. Extract the complete source ZIP, then run:

```powershell
cd mobile_flutter
flutter pub get
flutter test
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

From a repository checkout with the bundled source archive, you can instead run `./Build-Flutter-Android.ps1`. Use the original private signing keystore to build an update for an existing installation; do not upload it to GitHub.

The Java backend builds with `mvn package` inside `backend/`. Render runs it through the root Dockerfile. Database settings belong in the server's private environment: `DB_JDBC_URL`, `DB_USER`, and `DB_PASSWORD`.

For a new database, apply `setup.sql`, `add-map-coordinates.sql`, `expand-place-types.sql`, and `minute-hours-and-jeepneys.sql` in that order. For an existing database, apply only outstanding migrations—do not rerun initial setup. `jeepney-research.sql` is an optional unpublished research seed.

</details>

## 🌐 Services powering StudySpot

| Service | Purpose |
|---|---|
| **flutter_map + OpenStreetMap** | Display maps and study-spot markers. |
| **FOSSGIS / OSRM** | Calculate walking and car routes. |
| **Device GPS through geolocator** | Read location with permission. |
| **Java / Spring Boot on Render** | Validate requests and provide the shared REST API. |
| **Supabase PostgreSQL** | Store shared study-spot data. |

No paid map or routing API is required. Free-service quotas, usage policies, and availability still apply. Map attribution stays visible; the app does not implement bulk or offline tile downloads.

## 🌱 Current limitations

- **Android only:** iOS is not currently supported.
- **Server wake-up:** the free Render instance may need up to two minutes to wake.
- **Refresh-based updates:** shared records load when refreshed; there is no real-time push.
- **Local bookmarks:** saved spots remain on each device.
- **Motorcycle approximation:** motorcycle navigation uses a labeled car route without a motorcycle-specific ETA.
- **Jeepney coverage:** guidance remains unavailable until directional street routes are verified.
- **Device verification:** physical installation, upgrade, and GPS movement checks still require Android devices.

<a id="team"></a>
## 👥 Meet the team

| Team member | GitHub |
|---|---|
| **Edzel Manalo** | [@zero0no1one](https://github.com/zero0no1one) |
| **Sherwin Jimenez Jr.** | [@sherwinjrr](https://github.com/sherwinjrr) |
| **Nicole Constantino** | [@nxkolin](https://github.com/nxkolin) |

## 💚 Acknowledgments

Thank you to our instructor for the guidance and feedback, and to **Batangas State University – The National Engineering University, Alangilan**, which inspired this project.

We also thank the **Flutter, Spring Boot, Supabase, OpenStreetMap, and OSRM/FOSSGIS** communities for the tools that make StudySpot possible.

---

<div align="center">

## Thanks for stopping by!

**Find a spot. Settle in. Make progress.** 🌿

<img src="docs/readme-assets/thank-you.gif" alt="Smiling dog with the message THANK YOU!" width="480" />

</div>
