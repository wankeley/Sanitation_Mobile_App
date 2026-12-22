# SaniTrack

Modern sanitation monitoring, inspection, and compliance tracking mobile app built with Flutter and Supabase.

## Features

- **Field Officer Workspace**: Dashboard KPIs, completion tracking, new & assigned site inspections with geo-tagging and photo evidence, offence reporting, personal case history, interactive patrol area map/list view, and SMS notices.
- **Supervisor Command Center**: Live overview & weekly summary, pending case approval queue (Approve / Reject / Refer to Court), officer directory management, inspection assignment with map coordinates & officer notifications, hotspot map, analytics charts, and PDF report export.
- **Modern UI/UX**: Unified Material 3 design system (`Inter` typography), adaptive iOS/Android page transitions, full Light & Dark mode persisted via `SharedPreferences`.
- **Built-in Demo Mode**: Explore both roles immediately offline with realistic pre-seeded Accra sanitation data.

## Demo Accounts

Tap **Demo Officer** or **Demo Supervisor** on the Sign In screen, or enter these credentials directly:

| Role | Email | Password |
| :--- | :--- | :--- |
| Field Officer | `officer@sanitrack.com` | `password123` |
| Supervisor | `supervisor@sanitrack.com` | `password123` |

When in Demo Mode, use the **Switch Role** banner on the dashboard or in **Profile** to toggle between Officer and Supervisor views seamlessly.

## Xcode 16.4 & iOS Compatibility

- Minimum deployment target: **iOS 14.0** (`project.pbxproj`, `Podfile`, `AppFrameworkInfo.plist`)
- Configured for the required iOS **`UIScene` lifecycle** (`SceneDelegate` + `FlutterImplicitEngineDelegate` + `UIApplicationSceneManifest`)
- Includes **`ios/Runner/PrivacyInfo.xcprivacy`** privacy manifest
- Includes required usage descriptions in **`ios/Runner/Info.plist`** (Camera, Photo Library, Location) and `LSApplicationQueriesSchemes` (`tel`, `sms`, `mailto`, `https`, `http`)
- C++20 / C11 language standards, `ENABLE_USER_SCRIPT_SANDBOXING = NO`, and `LastUpgradeCheck = 1640`

### Running on iOS (macOS with Xcode 16.4+)

```bash
flutter pub get
cd ios && pod install && cd ..
flutter run
```

## Supabase Backend Setup

1. Create a Supabase project and run [`supabase_schema.sql`](supabase_schema.sql) in the SQL Editor.
2. Optionally uncomment the seed block at the bottom of `supabase_schema.sql` to create matching live demo accounts in `auth.users`.
3. Update the Supabase URL and anon key in `lib/main.dart` if pointing to a different project.

## Verification

```bash
flutter analyze
flutter test
```
