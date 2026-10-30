# Fearless Falcons

A mobile-first Flutter club app concept for Fearless Falcons Cricket Team. It uses local sample data and Material icons; no backend or external assets are required.

The fixtures area supports adding a match and launching its scoring setup. Setup includes editable squads for both teams, player role selection, opening batter/non-striker/bowler selection, and manually entered overs. Active scores appear on the home dashboard and fixture list; ending a match adds its result to both. Match results open a dedicated match centre with both innings, batting and bowling figures, player of the match, and venue/date/competition details. Older imported results without ball-by-ball data show the available innings totals. The active match and completed match results are persisted locally; scheduled prototype fixtures and sample club data are not yet migrated into the JSON database.

The app is currently an offline-first prototype. The active match and completed match results are stored in a local JSON database (application-support file on native platforms and browser local storage on web); the existing sample club/team/player and fixture data is still partly held in Dart collections. Pending local changes are recorded in an outbox, but a production cloud transport, account flow, and guest upload service are not connected yet. The Supabase schema and access policies are drafts and have not been applied. See [LIVE_APP_ROADMAP.md](./LIVE_APP_ROADMAP.md), [the local JSON schema](./docs/local-database.schema.json), [a sample local match](./docs/sample-local-match.json), and [supabase/README.md](./supabase/README.md).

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
