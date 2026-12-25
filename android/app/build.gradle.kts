plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "org.webuddhist.academy"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Android 7, the oldest version the native app supports.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Each version has its own app ID, so all three fit on one phone.
    // Names, icons and network rules are in src/local, src/staging and src/production.
    flavorDimensions += "backend"
    productFlavors {
        create("local") {
            dimension = "backend"
            applicationId = "org.webuddhist.academy.local"
        }
        create("staging") {
            dimension = "backend"
            applicationId = "org.webuddhist.academy.staging"
        }
        create("production") {
            dimension = "backend"
            // The live Google Play app. Changing this would publish a different app.
            applicationId = "org.sherab.app"
        }
    }

    buildTypes {
        release {
            // Not store-ready: release builds use the debug key until the
            // automatic test builds are set up in stage 0c.
            signingConfig = signingConfigs.getByName("debug")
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
    // For LessonPagePlugin. The same version Flutter's web view uses.
    implementation("androidx.webkit:webkit:1.15.0")
}
