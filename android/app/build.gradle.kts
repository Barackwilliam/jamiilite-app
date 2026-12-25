plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "tz.co.jamiitek.jamiilite"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "tz.co.jamiitek.jamiilite"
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
    }

    // Ufunguo wa kusaini unakaa Codemagic tu (CM_KEYSTORE_*). Bila hiyo, release inatumia debug (majaribio ya ndani).
    val keystorePath = System.getenv("CM_KEYSTORE_PATH")
    signingConfigs {
        if (keystorePath != null) {
            create("release") {
                storeFile = file(keystorePath)
                storePassword = System.getenv("CM_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("CM_KEY_ALIAS")
                keyPassword = System.getenv("CM_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePath != null) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
        }
    }
}

// APK ya release iliyosainiwa kwa debug haiwezi kusasishwa na toleo halisi ("App not installed").
// Kwa hiyo bila ufunguo wa Codemagic, release inakataliwa, isipokuwa ALLOW_DEBUG_SIGNING=true (majaribio ya ndani).
gradle.taskGraph.whenReady {
    val wantsRelease = allTasks.any { it.name.startsWith("assemble") && it.name.endsWith("Release") }
    if (wantsRelease && System.getenv("CM_KEYSTORE_PATH") == null && System.getenv("ALLOW_DEBUG_SIGNING") != "true") {
        throw GradleException("Ufunguo wa kusaini haupo (CM_KEYSTORE_PATH). Weka ALLOW_DEBUG_SIGNING=true kwa majaribio ya ndani tu.")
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
    // FileProvider: kumpa installer APK iliyopakuliwa (sasisho ndani ya app)
    implementation("androidx.core:core:1.13.1")
    // Theme ya AppCompat: local_auth (alama ya kidole) inaihitaji kwenye Android 8 na chini
    implementation("androidx.appcompat:appcompat:1.7.0")
}
