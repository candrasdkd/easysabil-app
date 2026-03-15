import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.easysabil"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    signingConfigs {
        create("release") {
            val envFile = project.rootProject.file("../.env")
            val env = Properties()
            if (envFile.exists()) {
                envFile.inputStream().use { stream ->
                    env.load(stream)
                }
            }

            keyAlias = env.getProperty("RELEASE_KEY_ALIAS")
            keyPassword = env.getProperty("RELEASE_KEY_PASSWORD")
            val storeFileName = env.getProperty("RELEASE_STORE_FILE")
            if (storeFileName != null) {
                // If it's a relative path, assume it's relative to android/app (where the keystore usually lives)
                val keystoreFile = project.file(storeFileName)
                if (keystoreFile.exists()) {
                    storeFile = keystoreFile
                } else {
                    // Try relative to the env file location (rootProject.parentFile)
                    storeFile = project.rootProject.file("../android/app/$storeFileName")
                }
            }
            storePassword = env.getProperty("RELEASE_STORE_PASSWORD")
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.easysabil"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

flutter {
    source = "../.."
}
