plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val fileinfraReleaseKeystore = System.getenv("KEYSTORE_FILE")
val fileinfraUnsignedRelease = System.getenv("FILEINFRA_UNSIGNED_RELEASE") == "1"

android {
    namespace = "cc.merr.fileinfra"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "cc.merr.fileinfra"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val keystoreFilePath = fileinfraReleaseKeystore
            if (!keystoreFilePath.isNullOrBlank()) {
                storeFile = file(keystoreFilePath)
                storePassword = System.getenv("KEYSTORE_PASSWORD") ?: ""
                // The existing signing key retains its original alias after the app rename.
                keyAlias = System.getenv("KEY_ALIAS")?.takeIf { it.isNotBlank() } ?: "inout"
                keyPassword = System.getenv("KEY_PASSWORD") ?: ""
            }
        }
    }

    buildTypes {
        release {
            // F-Droid signs the APK after building it. Keep unsigned builds an
            // explicit opt-in; a release must never use the debug key.
            signingConfig = if (fileinfraUnsignedRelease) {
                null
            } else if (!fileinfraReleaseKeystore.isNullOrBlank()) {
                signingConfigs.getByName("release")
            } else {
                null
            }
        }
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }
}

flutter {
    source = "../.."
}

dependencies {
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.16.1")
}

// Check resolved tasks, including release dependencies selected by aggregate
// commands (assemble/build) or abbreviated task names such as aR. Debug-only
// tasks can still run without a release key.
tasks.configureEach {
    if (name.contains("Release", ignoreCase = true)) {
        doFirst {
            if (!fileinfraUnsignedRelease && fileinfraReleaseKeystore.isNullOrBlank()) {
                throw GradleException(
                    "KEYSTORE_FILE env must be set for release builds. " +
                        "See scripts/docker_build_android.sh or the CI secret setup."
                )
            }
        }
    }
}
