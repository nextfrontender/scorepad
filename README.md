# Fearless Falcons

A mobile-first Flutter club app concept for Fearless Falcons Cricket Team. The prototype uses local in-memory data and Material icons; no backend or external assets are required.

The fixtures area supports adding a match and launching its scoring setup. Setup includes editable squads for both teams, player role selection, opening batter/non-striker/bowler selection, and manually entered overs. Active scores appear on the home dashboard and fixture list; ending a match adds its result to both. Created fixtures and results are session-only and are cleared when the app restarts.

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
