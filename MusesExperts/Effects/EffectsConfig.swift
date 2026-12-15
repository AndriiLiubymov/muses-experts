import SwiftUI
import Observation
import BotAvatarsKit
import BorderBeamKit
import ThinkingOrbsKit
import MetalFxKit
import DistortionWavesKit

/// Every knob the debug panel exposes. Screens read from here, so tuning in the
/// simulator shows up live; "Copy as Swift" turns the final values into code.
@Observable
final class EffectsConfig {
    static let shared = EffectsConfig()

    // Bots — per-expert designs live in Bot Lab; these are global multipliers.
    var designs: [String: BotDesign] = Dictionary(uniqueKeysWithValues: Expert.all.map { ($0.id, $0.defaultDesign) })
    var botSpeed: Double = 1.0
    var botWhirlSelected: Double = 0.9

    // Border beam
    var beamFollowExpert: Bool = true
    var beamVariant: BeamColorVariant = .colorful
    var beamStrength: Double = 1.0
    var beamDuration: Double = 2.6
    var beamHueRange: Double = 30
    var beamOnComposer: Bool = true
    var beamOnStreaming: Bool = true

    // Thinking orb
    var orbFollowExpert: Bool = true
    var orbState: OrbState = .weaving
    var orbSpeed: Double = 1.0

    // Voice glow (user's voice)
    var glowFollowExpert: Bool = true
    var glowVariant: String = "colorful"
    var glowSensitivity: Double = 3.1
    var glowStrength: Double = 1.2
    var glowReach: Double = 1.0

    // Voice ring (expert's voice)
    var ringMono: Bool = false
    var ringSensitivity: Double = 0.85
    var ringSpeed: Double = 1.0
    var ringDots: Double = 1.0
    var ringSaturation: Double = 2.0
    var ringFollowExpertHue: Bool = true

    // Distortion waves (screen transitions)
    var wavesEnabled: Bool = true
    var wavePalette: WavePaletteChoice = .muse
    var waveTravel: Double = 2.28
    var waveAmplitude: Double = 34
    var waveBlur: Double = 18
    var waveParticles: Double = 64

    // Metal CTA
    var metalPreset: MetalPreset = .chromatic
    var metalStrength: Double = 0.9

    // Simulation
    var voiceIntensity: Double = 0.9
    var typingSpeed: Double = 1.0

    // MARK: resolved values

    func beam(for e: Expert?) -> BeamColorVariant { beamFollowExpert ? (e?.beam ?? beamVariant) : beamVariant }
    func orb(for e: Expert?) -> OrbState { orbFollowExpert ? (e?.thinking ?? orbState) : orbState }
    func glow(for e: Expert?) -> String { glowFollowExpert ? (e?.glow ?? glowVariant) : glowVariant }
    func design(for e: Expert) -> BotDesign { designs[e.id] ?? e.defaultDesign }
    func color(for e: Expert) -> Color { Color(hex: design(for: e).hex) }

    func waveStyle(_ type: DistortionWaveType, expert: Expert?) -> DistortionWaveStyle {
        var s = DistortionWaveStyle(type: type)
        s.cornerRadius = 62
        s.travel = waveTravel
        s.amplitude = waveAmplitude
        s.blur = waveBlur
        s.particleCount = Int(waveParticles)
        switch wavePalette {
        case .muse: s.palette = .muse
        case .expert: s.palette = expert.map { .expertPalette($0) } ?? .muse
        case .colorful: s.palette = .colorful
        case .ocean: s.palette = .ocean
        case .sunset: s.palette = .sunset
        case .mono: s.palette = .mono
        }
        return s
    }

    private var botLines: String {
        Expert.all.map { e in
            let d = design(for: e), m = d.material
            return "// \(e.name): BotAvatar(type: .\(d.shape), face: .\(d.face), color: BotColor(\"#\(String(format: "%06X", d.hex))\"), ink: \(d.ink.rawValue), shading: .\(m.shading), saturation: \(f(m.saturation)), brightness: \(f(m.brightness)), shadow: \(f(m.shadow)), highlight: \(f(m.highlight)), depth: \(f(m.depth)), light: \(f(m.light)), rim: \(f(m.rim)), spread: \(f(m.spread))) // motion \(d.motion.rawValue)"
        }.joined(separator: "\n")
    }

    func swiftSnippet() -> String {
        """
        // Muses Experts — effect tuning
        \(botLines)
        // bot speed ×\(f(botSpeed)), selected whirl \(f(botWhirlSelected))
        BorderBeam(colorVariant: \(beamFollowExpert ? "expert.beam" : ".\(beamVariant)"), duration: \(f(beamDuration)), hueRange: \(f(beamHueRange)), strength: \(f(beamStrength)))
        ThinkingOrb(state: \(orbFollowExpert ? "expert.thinking" : ".\(orbState)"), speed: \(f(orbSpeed)))
        VoiceGlow(type: .mobile, colorVariant: \(glowFollowExpert ? "expert.glow" : ".\(glowVariant)")) // sensitivity \(f(glowSensitivity)), strength \(f(glowStrength)), reach \(f(glowReach))
        VoiceRing(\(ringMono ? ".mono" : ".ring")) // sensitivity \(f(ringSensitivity)), speed \(f(ringSpeed)), dots \(f(ringDots)), saturation \(f(ringSaturation))
        DistortionWaveStyle // palette \(wavePalette.rawValue), travel \(f(waveTravel)), amplitude \(f(waveAmplitude)), blur \(f(waveBlur)), particles \(Int(waveParticles))
        MetalFx(preset: .\(metalPreset), strength: \(f(metalStrength)))
        """
    }

    private func f(_ v: Double) -> String { String(format: "%.2f", v) }
}

enum WavePaletteChoice: String, CaseIterable, Identifiable {
    case muse, expert, colorful, ocean, sunset, mono
    var id: String { rawValue }
}

extension DistortionWavePalette {
    /// The Muses palette: lavender, rose, peach, gold and a soft sky.
    static let muse = DistortionWavePalette(
        colors: [
            DistortionWaveColor(hex: 0xC4A9FF), DistortionWaveColor(hex: 0xFF7FB0),
            DistortionWaveColor(hex: 0x8F6CF5), DistortionWaveColor(hex: 0xFFB08A),
            DistortionWaveColor(hex: 0xFFD37A), DistortionWaveColor(hex: 0x9FC3FF),
            DistortionWaveColor(hex: 0xE59BFF),
        ],
        ahead: DistortionWaveColor(hex: 0xFF8FC8),
        behind: DistortionWaveColor(hex: 0x7A5CFF)
    )

    static func expertPalette(_ e: Expert) -> DistortionWavePalette {
        let c = e.waveColor
        return DistortionWavePalette(
            colors: [c, DistortionWaveColor(hex: 0xC4A9FF), c, DistortionWaveColor(hex: 0xFFFFFF), c],
            ahead: c, behind: DistortionWaveColor(hex: 0x8F6CF5)
        )
    }
}
