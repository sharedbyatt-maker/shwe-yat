import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Flutter passes --dart-define entries as comma-separated Base64 values.
// Match the Dart opt-in, so phone previews default to Google's sample ads.
val liveAds = providers.gradleProperty("dart-defines").orNull.orEmpty()
    .split(",")
    .any { String(Base64.getDecoder().decode(it), Charsets.UTF_8) == "SHWE_YAT_LIVE_ADS=true" }

// CI may build an unsigned live bundle for signing on a separate host.
// Never fall back to the debug key for a live-ads release.
val uploadProperties = Properties()
val uploadConfig = rootProject.file("key.properties")
if (uploadConfig.isFile) {
    uploadConfig.inputStream().use { uploadProperties.load(it) }
}

android {
    namespace = "com.sharedbyatt.shwe_yat"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.sharedbyatt.shwe_yat"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["shweYatAdMobAppId"] = "ca-app-pub-3940256099942544~3347511713"
    }

    signingConfigs {
        if (uploadConfig.isFile) {
            create("upload") {
                fun required(name: String) = requireNotNull(uploadProperties.getProperty(name)) {
                    "Missing $name in android/key.properties"
                }
                storeFile = rootProject.file(required("storeFile"))
                storePassword = required("storePassword")
                keyAlias = required("keyAlias")
                keyPassword = required("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            if (liveAds) {
                manifestPlaceholders["shweYatAdMobAppId"] = "ca-app-pub-7351657203026829~4454115162"
            }
            signingConfig = when {
                !liveAds -> signingConfigs.getByName("debug")
                uploadConfig.isFile -> signingConfigs.getByName("upload")
                else -> null
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
