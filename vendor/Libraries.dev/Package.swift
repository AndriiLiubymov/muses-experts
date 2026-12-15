// swift-tools-version: 5.9
import PackageDescription

// A trimmed copy of https://github.com/Jakubantalik/Libraries.dev
// (commit 9194b0e), holding only the MIT-licensed SwiftUI kits this app uses.
// Some files are changed: see THIRD_PARTY.md at the root of this repository.
// The `.metal` shaders are compiled by Xcode's build system, so build through
// Xcode or xcodebuild, not `swift build`.

let package = Package(
    name: "Libraries.dev",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "BorderBeamKit", targets: ["BorderBeamKit"]),
        .library(name: "ThinkingOrbsKit", targets: ["ThinkingOrbsKit"]),
        .library(name: "VoiceGlowKit", targets: ["VoiceGlowKit"]),
        .library(name: "BotAvatarsKit", targets: ["BotAvatarsKit"]),
        .library(name: "MetalFxKit", targets: ["MetalFxKit"]),
        .library(name: "VoiceRingKit", targets: ["VoiceRingKit"]),
        .library(name: "DistortionWavesKit", targets: ["DistortionWavesKit"]),
    ],
    targets: [
        .target(
            name: "BorderBeamKit",
            path: "packages/border-beam/ports/ios/BorderBeamKit/Sources/BorderBeamKit",
            resources: [
                .copy("Resources/beam-spec.json"),
                .process("BeamShaders.metal"),
            ]
        ),
        .target(
            name: "ThinkingOrbsKit",
            path: "packages/thinking-orbs/ports/ios/ThinkingOrbsKit/Sources/ThinkingOrbsKit"
        ),
        .target(
            name: "VoiceGlowKit",
            path: "packages/voice-glow/ports/ios/VoiceGlowKit/Sources/VoiceGlowKit",
            resources: [.process("VoiceGlowShaders.metal")]
        ),
        // The local manifest adds -Ounchecked in release; unsafe flags are
        // refused in remote dependencies, so this one builds with plain -O.
        .target(
            name: "BotAvatarsKit",
            path: "packages/bot-avatars/ports/ios/BotAvatarsKit/Sources/BotAvatarsKit"
        ),
        .target(
            name: "MetalFxKit",
            path: "packages/metal-fx/ports/ios/MetalFxKit/Sources/MetalFxKit",
            resources: [.process("MetalFxShaders.metal")]
        ),
        // Voice ring, on its shared core.
        .target(
            name: "VoiceCore",
            path: "packages/voice-ring/ports/ios/VoiceRingKit/Sources/VoiceCore",
            resources: [.process("Render/Refract.metal")]
        ),
        .target(
            name: "VoiceRingKit",
            dependencies: ["VoiceCore"],
            path: "packages/voice-ring/ports/ios/VoiceRingKit/Sources/VoiceRingKit"
        ),
        // Distortion waves: SwiftUI only, no web package.
        .target(
            name: "DistortionWavesKit",
            path: "packages/distortion-waves/ports/ios/DistortionWavesKit/Sources/DistortionWavesKit",
            resources: [.process("DistortionWaveShaders.metal")]
        ),
    ]
)
