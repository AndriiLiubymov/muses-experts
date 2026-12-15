import SwiftUI
import VoiceRingKit

// VoiceRingKit lives in its own file: its VoiceMood / VoiceMeter share names
// with VoiceGlowKit's.

enum RingPhase { case idle, listening, speaking, thinking }

/// The expert's voice ring, driven by a simulated level.
struct ExpertRing: View {
    var expert: Expert
    var phase: RingPhase
    var size: CGFloat = 280
    @Environment(EffectsConfig.self) private var fx

    var body: some View {
        var style = VoiceStyle()
        style.theme = .dark
        style.sensitivity = fx.ringSensitivity
        style.speed = fx.ringSpeed
        style.dots = fx.ringDots
        style.saturation = fx.ringSaturation
        style.colorHue = fx.ringFollowExpertHue ? expert.ringHue : 0
        let seed = phase == .speaking ? 3.0 : 0.0
        let intensity = fx.voiceIntensity
        return VoiceRing(
            fx.ringMono ? .mono : .ring,
            state: state,
            source: .level { SimulatedVoice.level(seed: seed, intensity: intensity) },
            style: style,
            size: size
        )
    }

    private var state: VoiceState {
        switch phase {
        case .idle: return .idle
        case .listening: return .listening
        case .speaking: return .speaking
        case .thinking: return .processing
        }
    }
}
