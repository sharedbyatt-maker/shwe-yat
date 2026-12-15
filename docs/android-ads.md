# Android AdMob builds

Debug, profile and ordinary release builds use Google's sample application and ad units. Use these builds for phone testing.

For a production release with the upload key configured, build with JDK 21 and run

```sh
flutter build appbundle --release --dart-define=SHWE_YAT_LIVE_ADS=true
```

Pass the flag once. Android Gradle and Dart both read it. Existing UMP consent controls still apply. Confirm the package and all four ad units (banner, interstitial, rewarded and app open) in AdMob before distribution. This flag does not configure Play signing.

The Android App Open ID defaults to the configured production unit for opted-in release builds. An optional `--dart-define=SHWE_YAT_APP_OPEN_ID=...` overrides this unit only for those builds.

## Signing a Play bundle

Use the upload key registered for this package. Keep it and its credentials outside source control. On a trusted machine, create the ignored file `android/key.properties` with the four fields below. Use an absolute path with forward slashes on Windows.

```properties
storeFile=/absolute/path/to/ShweYat-Upload.p12
storePassword=YOUR_LOCAL_STORE_PASSWORD
keyAlias=shweyat-upload
keyPassword=YOUR_LOCAL_KEY_PASSWORD
```

When the file is absent, live builds are unsigned for separate signing. Verify the bundle hash after transferring from CI. Sign only the verified unsigned AAB on a trusted machine with JDK 21. Let the tools prompt for the password.

```sh
jarsigner -keystore ShweYat-Upload.p12 -storetype PKCS12 -signedjar ShweYat.aab unsigned.aab shweyat-upload
jarsigner -verify -verbose -certs ShweYat.aab
keytool -printcert -jarfile ShweYat.aab
```

Compare the SHA-256 certificate fingerprint with the upload certificate before submitting. Never distribute an unsigned intermediate or test a live ad by clicking it. Use a higher version code for each subsequent Play upload.
