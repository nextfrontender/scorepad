# Android release APK

## Build

From the repository root, run:

```powershell
flutter build apk --release
```

The APK is written under `build/app/outputs/flutter-apk/`. Release builds do not include the illustrative team, player, fixture, tournament, or result seed data used by debug builds. User-entered club details and match records are stored on the device.

## Signing

Without a configured release keystore, Gradle produces an unsigned release APK for signing or local packaging. Do not distribute an APK signed with Android's debug key.

For a signed build, place a private `key.properties` file in `android/` and configure it with:

```properties
storeFile=app/upload-keystore.jks
storePassword=...
keyAlias=...
keyPassword=...
```

Keep the keystore and passwords private and backed up. Both the properties file and the suggested keystore path are excluded from source control. Never commit signing credentials.

## Production distribution requirements

- The current Android application ID is `com.example.fearless_falcons`; choose the final, unique application ID before publishing because it cannot be changed for app updates.
- Supabase is not connected to the app's screens and its migration has not been applied to a hosted project. This APK stores user-created records locally and does not provide account login, cloud backup, or cross-device sync.
- Configure the production application ID, release keystore, backend, and operational policies before publishing through an app store.
