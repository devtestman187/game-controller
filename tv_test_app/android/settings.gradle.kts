pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.1.0" apply false
    id("org.jetbrains.kotlin.android") version "2.4.0" apply false
}

include(":app")
// The Godot test module is part of a build only with ORG_GRADLE_PROJECT_godotTest=true.
// On Windows, Flutter upper-cases the names of the variables it passes on, so
// that spelling never reaches Gradle; GODOT_TEST=true is the same switch there.
if (providers.gradleProperty("godotTest").orNull == "true" ||
    providers.environmentVariable("GODOT_TEST").orNull == "true"
) {
    include(":godot_host")
    project(":godot_host").projectDir = file("../../packages/godot_host/android")
    // The step 0 test apk is built offline: a missing part fails the build instead of being fetched.
    if (providers.environmentVariable("STEP0").orNull == "true") gradle.startParameter.isOffline = true
}
