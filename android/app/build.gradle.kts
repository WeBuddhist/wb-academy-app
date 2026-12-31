plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Only GitHub has the key for test builds. See docs/TEST_BUILDS.md.
val uploadKeyFile: String? = System.getenv("ANDROID_UPLOAD_KEY_FILE")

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

    signingConfigs {
        if (uploadKeyFile != null) {
            create("upload") {
                storeFile = file(uploadKeyFile)
                storePassword = System.getenv("ANDROID_UPLOAD_KEY_PASSWORD")
                keyAlias = "upload"
                keyPassword = System.getenv("ANDROID_UPLOAD_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // On a developer's computer the debug key will do. Google Play refuses it.
            signingConfig = signingConfigs.findByName("upload") ?: signingConfigs.getByName("debug")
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
    // For WebPagesPlugin. The same version as Flutter's web view uses.
    implementation("androidx.webkit:webkit:1.15.0")
}

// A release needs all four languages. Everyday builds work without them.
val requireTranslations by tasks.registering(Exec::class) {
    commandLine("sh", rootProject.file("../tool/require_translations.sh"))
}
tasks.configureEach {
    if (name.startsWith("pre") && name.endsWith("ReleaseBuild")) {
        dependsOn(requireTranslations)
    }
}
