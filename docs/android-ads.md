# Android AdMob builds

Debug, profile and ordinary release builds use Google's sample application and ad units. Use these builds for phone testing.

For a production release with the upload key configured, build with JDK 21 and run

```sh
flutter build appbundle --release --dart-define=SHWE_YAT_LIVE_ADS=true
```

Pass the flag once. Android Gradle and Dart both read it. Existing UMP consent controls still apply. Confirm the package and all four ad units (banner, interstitial, rewarded and app open) in AdMob before distribution. This flag does not configure Play signing.

The Android App Open ID defaults to the configured production unit for opted-in release builds. An optional `--dart-define=SHWE_YAT_APP_OPEN_ID=...` overrides this unit only for those builds.
