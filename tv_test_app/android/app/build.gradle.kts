import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing (PRD v2 M8): the Play upload key, described by a
// key.properties file (storeFile, storePassword, keyAlias, keyPassword). Its
// path comes from THUMBPARTY_KEY_PROPERTIES (CI writes it there) or
// android/key.properties. Neither is ever committed. Without it, release
// builds fall back to the debug key, so local builds still work, but Play
// rejects them. See docs/release.md.
val keyPropertiesFile = System.getenv("THUMBPARTY_KEY_PROPERTIES")?.let { file(it) } ?: rootProject.file("key.properties")
val keyProperties = Properties().apply {
    if (keyPropertiesFile.exists()) FileInputStream(keyPropertiesFile).use { load(it) }
}

// A test build of the Godot map: godotTest=true, or GODOT_TEST=true in the environment. On Windows, Flutter
// upper-cases the names of the variables it passes on, so ORG_GRADLE_PROJECT_godotTest never reaches Gradle there.
val godotTest = providers.gradleProperty("godotTest").orNull == "true" ||
    providers.environmentVariable("GODOT_TEST").orNull == "true"

// STEP0=true, with godotTest (newgame/tools/build-android.sh): the step 0 speed test apk.
val step0 = godotTest && providers.environmentVariable("STEP0").orNull == "true"

// For a device test beside the store's app: THUMB_ID_SUFFIX (for example ".trial") ends the app id, and the name
// says " test". Unset or empty changes nothing.
val thumbIdSuffix = providers.environmentVariable("THUMB_ID_SUFFIX").orNull.orEmpty()
require(thumbIdSuffix.isEmpty() || thumbIdSuffix.matches(Regex("\\.[a-z][a-z0-9_]*"))) {
    "THUMB_ID_SUFFIX must be a dot and a lower-case name, like .trial (got: $thumbIdSuffix)."
}

android {
    namespace = "com.thumbparty.tv"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // CrashFilter, shared by every app (party_host calls it before crash reports start).
    sourceSets.getByName("main").java.srcDir("../../../packages/party_host/android_shared/java")

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Play never lets an app ID change (PRD v2 Names and IDs).
        applicationId = "com.thumbparty.tv"
        // Android TV 12 (API 31) is the test TV's version. Only use APIs available at 31.
        minSdk = 31
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The test builds install beside the TV's real app.
        var idEnd = thumbIdSuffix
        if (godotTest) idEnd = (if (step0) ".step0" else ".godottest") + idEnd
        if (idEnd.isNotEmpty()) applicationIdSuffix = idEnd
        manifestPlaceholders["thumbLabelEnd"] = if (thumbIdSuffix.isEmpty()) "" else " test"
    }

    // Godot maps res:// onto the APK assets and reads the pack from there directly, so it is stored uncompressed.
    androidResources {
        noCompress += "pck"
    }

    signingConfigs {
        if (keyPropertiesFile.exists()) {
            create("upload") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keyPropertiesFile.exists()) {
                signingConfigs.getByName("upload")
            } else {
                signingConfigs.getByName("debug")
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

// The Godot module is in every build: its GameActivity is the new game.
dependencies {
    implementation(project(":godot_host"))
}

if (godotTest) {
    // The test build has no game pack, so MainActivity stays its launcher.
    // STEP0=true (newgame/tools/build-android.sh): the step 0 speed test apk. It has its own id and label, the one
    // CPU type named by STEP0_ABI, and a Godot test activity that can be started from outside (with step0_args).
    val step0Abi = providers.environmentVariable("STEP0_ABI").orNull
    if (step0 && step0Abi != "armeabi-v7a" && step0Abi != "arm64-v8a") {
        throw GradleException("STEP0=true needs STEP0_ABI to be armeabi-v7a or arm64-v8a (got: ${step0Abi ?: "unset"}).")
    }
    val keptAbi = if (step0) step0Abi else "armeabi-v7a"
    if (step0) {
        androidComponents {
            onVariants { variant -> variant.sources.manifests.addStaticManifestFile("src/step0/AndroidManifest.xml") }
        }
    }
    android {
        // The shared host channel handler (packages/godot_host/android/wiring) joins the app only here.
        sourceSets.getByName("main").java.srcDir("../../../packages/godot_host/android/wiring")
        // The test build is 32-bit only (build it with --target-platform android-arm).
        packaging {
            jniLibs {
                excludes += listOf("armeabi-v7a", "arm64-v8a", "x86_64", "x86")
                    .filter { it != keptAbi }
                    .map { "lib/$it/**" }
            }
        }
    }
} else {
    // Release: the TV's home screen starts the new game, on ARM devices only. Debug builds keep x86_64 for the
    // emulators.
    androidComponents {
        onVariants(selector().withBuildType("release")) { variant ->
            variant.sources.manifests.addStaticManifestFile("src/godot/AndroidManifest.xml")
            variant.packaging.jniLibs.excludes.addAll("lib/x86/**", "lib/x86_64/**")
        }
    }
}

// A build with an id suffix is for a device only, never for the store.
if (thumbIdSuffix.isNotEmpty()) {
    gradle.taskGraph.whenReady {
        if (allTasks.any { it.project == project && it.name == "bundleRelease" }) {
            throw GradleException("THUMB_ID_SUFFIX is for a test apk only: unset it to build the app bundle.")
        }
    }
}
