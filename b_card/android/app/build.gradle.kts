plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.b_card"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"  // Updated to the higher NDK version

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11  // Updated from VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_11  // Updated from VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = "11"  // Updated from "1.8"
    }

    defaultConfig {
        applicationId = "com.example.b_card"
        minSdk = 26              
        targetSdk = 33           
        versionCode = flutter.versionCode ?: 1
        versionName = flutter.versionName ?: "1.0"
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Updated Kotlin version
    implementation("org.jetbrains.kotlin:kotlin-stdlib:1.8.22")
}