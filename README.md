# Fearless Falcons

A mobile-first Flutter club management and cricket scoring app for Fearless Falcons. Debug builds include example content for development; release builds start without seeded teams, players, fixtures, or results.

The fixtures area supports adding a match and launching its scoring setup. Setup includes editable squads for both teams, player role selection, opening batter/non-striker/bowler selection, and manually entered overs. Active scores appear on the home dashboard and fixture list; ending a match adds its result to both. Match results open a dedicated match centre with both innings, batting and bowling figures, player of the match, and venue/date/competition details. Older imported results without ball-by-ball data show the available innings totals. The active match and completed match results are persisted locally; scheduled prototype fixtures and sample club data are not yet migrated into the JSON database.

Release builds are local-first: team details, roster, fixtures, series, active scoring, and completed results are stored on the device. They do not sync across devices. The Supabase schema and access policies are drafts; authentication and production cloud synchronization are not connected. Debug builds retain illustrative example content for development and tests. See [LIVE_APP_ROADMAP.md](./LIVE_APP_ROADMAP.md), [Android release instructions](./docs/releasing-android.md), [the local JSON schema](./docs/local-database.schema.json), and [supabase/README.md](./supabase/README.md).

The Home header includes appearance settings for accent theme, system/light/dark mode, built-in font families, and text size. These preferences are saved on the device. The app uses the Scorepad artwork as its startup splash screen and as the basis for platform-specific launcher icons. To regenerate Android, iOS, web, Windows, and macOS icons after changing the source image, update `flutter_launcher_icons` in `pubspec.yaml` and run `dart run flutter_launcher_icons`. The Linux runner uses `linux/runner/resources/app_icon.png`.

## Run

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install), then from this directory run:

```sh
flutter pub get
flutter run
```

To check the project:

```sh
flutter analyze
flutter test
```

Flutter platform folders (Android/iOS) can be generated for your target platforms with `flutter create --platforms android,ios .`.
