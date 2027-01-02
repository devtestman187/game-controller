// The Godot module: the game activity with its pack, and the activities of the test builds (godotTest=true).
plugins {
    id("com.android.library")
}

android {
    namespace = "com.thumbparty.godothost"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = 31
        consumerProguardFiles("consumer-rules.pro")
    }

}

// The pack is copied here at build time and never committed a second time. A static
// directory carries no task dependency, so preBuild (below) runs the copy first.
androidComponents {
    onVariants { variant ->
        variant.sources.assets?.addStaticSourceDirectory(
            layout.buildDirectory.dir("generated/godotAssets").get().asFile.path,
        )
    }
}

// No ABI stripping yet: the tablet emulator check needs x86_64, and the TV's ABI is chosen later.
dependencies {
    implementation("org.godotengine:godot:4.8.0.stable")
    // The Godot POM lists fragment as runtime only; the host activity's
    // supertype chain needs it at compile time.
    api("androidx.fragment:fragment:1.8.6")
}

// One pack goes into the module's generated assets before they are merged. A test build (the same switch as in
// the apps' settings.gradle.kts) takes the pack named by the environment variable GODOT_TEST_PCK, as
// godot-test.pck. Every other build takes the pack the iPhone app starts, as game.pck.
val testBuild = providers.gradleProperty("godotTest").orNull == "true" ||
    providers.environmentVariable("GODOT_TEST").orNull == "true"
val testPackPath = providers.environmentVariable("GODOT_TEST_PCK").orNull
val gamePack = layout.projectDirectory.file("../../../controller_app/ios/GodotMap/Runner.pck").asFile
val packSource = if (testBuild) testPackPath?.takeIf { it.isNotBlank() }?.let { file(it) } else gamePack
val packName = if (testBuild) "godot-test.pck" else "game.pck"
val packMissing = if (testBuild) {
    "godotTest=true needs the environment variable GODOT_TEST_PCK to name an existing .pck file" +
        " (got: ${testPackPath ?: "unset"})."
} else {
    "The game pack is missing: this build needs the file controller_app/ios/GodotMap/Runner.pck."
}
// Its own task, so it runs even when the copy below has no source.
val checkGodotPack by tasks.registering {
    doLast {
        if (packSource?.isFile != true) throw GradleException(packMissing)
    }
}
// Sync, not Copy: the other kind of build's pack must not stay behind in the assets.
val copyGodotPack by tasks.registering(Sync::class) {
    dependsOn(checkGodotPack)
    packSource?.let { from(it) }
    // Gradle does not see what rename does: without this, a changed name alone leaves the old file.
    inputs.property("packName", packName)
    rename { packName }
    into(layout.buildDirectory.dir("generated/godotAssets"))
}
tasks.named("preBuild") { dependsOn(copyGodotPack) }
