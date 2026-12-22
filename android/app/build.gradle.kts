import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.isFile) {
        keystorePropertiesFile.inputStream().use(::load)
    }
}

val signingStoreFilePath = keystoreProperties.getProperty("storeFile")
val signingStorePassword = keystoreProperties.getProperty("storePassword")
val signingKeyAlias = keystoreProperties.getProperty("keyAlias")
val signingKeyPassword = keystoreProperties.getProperty("keyPassword")
val hasReleaseSigning = !signingStoreFilePath.isNullOrBlank() &&
    !signingKeyAlias.isNullOrBlank()

// Same switch as lib/config/features.dart, read from Flutter's own dart-defines.
val storelyAi = (project.findProperty("dart-defines") as String?).orEmpty()
    .split(",").filter { it.isNotBlank() }
    .any { String(Base64.getDecoder().decode(it)) == "STORELY_AI=true" }

android {
    if (storelyAi) sourceSets.getByName("release").manifest.srcFile("src/ai/AndroidManifest.xml")

    namespace = "com.storely"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Needed by flutter_local_notifications (store reminders).
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.storely"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(signingStoreFilePath!!)
                if (signingStoreFilePath.endsWith(".p12")) {
                    storeType = "pkcs12"
                }
                storePassword = signingStorePassword ?: ""
                keyAlias = signingKeyAlias
                keyPassword = signingKeyPassword ?: ""
            }
        }
    }

    buildTypes {
        release {
            // Never fall back to the debug key: without android/key.properties
            // a release build stops (see the check below) instead of producing
            // an APK anyone with the public debug key could re-sign.
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

// A release build (apk or app bundle) needs the upload key. Checked when the
// release variant actually builds, so debug builds and IDE syncs still work
// without key.properties.
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    val signingReady = hasReleaseSigning
    doFirst {
        if (!signingReady) {
            throw GradleException(
                "Release builds must be signed with the upload key. Create " +
                    "android/key.properties (storeFile, storePassword, keyAlias, " +
                    "keyPassword); see docs/release.md.",
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("com.google.mlkit:text-recognition:16.0.1")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
