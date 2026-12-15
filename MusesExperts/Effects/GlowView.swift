import SwiftUI
import VoiceGlowKit

// VoiceGlowKit lives in its own file: its VoiceMood / VoiceMeter share names
// with VoiceRingKit's.

/// Wraps content in the voice glow that rises with the (simulated) user voice.
struct UserVoiceGlow<Content: View>: View {
    var expert: Expert?
    var type: GlowHost = .mobile
    var active: Bool
    var cornerRadius: Double = 62
    var seed: Double = 0
    @ViewBuilder var content: () -> Content
    @Environment(EffectsConfig.self) private var fx

    enum GlowHost { case mobile, standard, pill }

    var body: some View {
        var options = VoiceGlowOptions()
        options.sensitivity = fx.glowSensitivity
        // Multipliers over the host preset (mobile: reach 3, strength 1).
        if type == .mobile {
            options.strength = fx.glowStrength
            options.reach = 3 * fx.glowReach
        }
        let intensity = fx.voiceIntensity
        let on = active
        let seed = self.seed
        return VoiceGlow(
            type: glowType,
            levelProvider: { on ? SimulatedVoice.level(seed: seed, intensity: intensity) : 0 },
            active: active,
            colorVariant: VoiceGlowColorVariant(rawValue: fx.glow(for: expert)) ?? .colorful,
            theme: .dark,
            cornerRadius: cornerRadius,
            options: options,
            content: content
        )
    }

    private var glowType: VoiceGlowType {
        switch type {
        case .mobile: return .mobile
        case .standard: return .standard
        case .pill: return .pill
        }
    }
}

enum GlowVariants {
    static let all: [String] = VoiceGlowColorVariant.allCases.map(\.rawValue)
}
