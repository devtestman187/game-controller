// swift-tools-version:5.9
// Built and run on an iPhone. No test on a PC runs it, so a change needs a device check.
//
// The iOS side of the Godot map home. The binary targets below are the three engine zips under Engine/.
import PackageDescription

let package = Package(
    name: "GodotHostIOS",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "GodotHost", targets: ["GodotHost"]),
    ],
    targets: [
        .binaryTarget(name: "libgodot", path: "Engine/libgodot.ios.release.xcframework.zip"),
        .binaryTarget(name: "MoltenVK", path: "Engine/MoltenVK.xcframework.zip"),
        .binaryTarget(name: "AccessKit", path: "Engine/AccessKit.xcframework.zip"),
        // Objective-C++ glue: SwiftPM cannot mix it with Swift in one target. No unsafe flags (not allowed in
        // dependencies), no -ObjC, no force-load.
        .target(
            name: "GodotHostShim",
            dependencies: ["libgodot", "MoltenVK", "AccessKit"],
            path: "Sources/GodotHostShim",
            publicHeadersPath: "include",
            cxxSettings: [],
            linkerSettings: [
                .linkedFramework("Metal"),
                // The engine looks its classes up by name; unlinked, it just reports "not supported". iOS 16.
                .linkedFramework("MetalFX"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("OpenGLES"),
                .linkedFramework("AVFAudio"),
                .linkedFramework("AudioToolbox"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("CoreMotion"),
                .linkedFramework("CoreHaptics"),
                .linkedFramework("GameController"),
                .linkedFramework("CoreText"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("CoreLocation"),
                .linkedFramework("Security"),
                .linkedFramework("UserNotifications"),
                .linkedFramework("Network"),
                .linkedFramework("IOSurface"),
                .linkedFramework("UIKit"),
                .linkedFramework("Foundation"),
                .linkedLibrary("c++"),
            ]
        ),
        .target(
            name: "GodotHost",
            dependencies: ["GodotHostShim"],
            path: "Sources/GodotHost",
            resources: [
                .copy("Resources/PrivacyInfo.xcprivacy"),
                .copy("Resources/GodotLicenses.txt"),
                .copy("Resources/LoadingMap.jpg"),
            ]
        ),
    ],
    cxxLanguageStandard: .cxx17
)
