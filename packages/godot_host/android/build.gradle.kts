// The Godot test module. Only part of a build made with the Gradle property
// godotTest=true (see settings.gradle.kts); a normal build never reads this file.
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
    }

}

// The Godot test pack is copied here at build time and never committed. A static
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

// Copies the pack named by the environment variable GODOT_TEST_PCK into the
// module's generated assets, as godot-test.pck, before assets are merged.
val godotPackPath = providers.environmentVariable("GODOT_TEST_PCK")
// Its own task, so it runs even when the Copy below has no real source (variable unset).
val checkGodotPack by tasks.registering {
    doLast {
        val path = godotPackPath.orNull
        if (path.isNullOrBlank() || !file(path).isFile) {
            throw GradleException(
                "godotTest=true needs the environment variable GODOT_TEST_PCK to name an existing .pck file" +
                    " (got: ${path ?: "unset"}).",
            )
        }
    }
}
val copyGodotPack by tasks.registering(Copy::class) {
    dependsOn(checkGodotPack)
    from(godotPackPath.map { file(it) }.orElse(layout.buildDirectory.file("missing-godot-test.pck").map { it.asFile }))
    rename { "godot-test.pck" }
    into(layout.buildDirectory.dir("generated/godotAssets"))
}
tasks.named("preBuild") { dependsOn(copyGodotPack) }
