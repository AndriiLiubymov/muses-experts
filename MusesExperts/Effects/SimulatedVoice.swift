import Foundation
import QuartzCore

/// A synthetic speech envelope: syllables at ~4–5 Hz, phrase swells and short
/// pauses, so the voice effects move like someone talking without a microphone.
enum SimulatedVoice {
    static func level(seed: Double = 0, intensity: Double = 1) -> Double {
        let t = CACurrentMediaTime() + seed * 17.3
        let syllable = pow(max(0, sin(t * 2 * .pi * 4.4)), 0.7)
        let syllable2 = pow(max(0, sin(t * 2 * .pi * 2.9 + 1.3)), 1.2) * 0.5
        let phrase = 0.55 + 0.45 * sin(t * 1.35 + seed)
        let gate = smooth(sin(t * 0.85 + seed * 2.1) + 0.35)
        let jitter = 0.08 * sin(t * 23.1) * sin(t * 7.7)
        let v = (0.62 * syllable + syllable2) * phrase * gate + jitter * gate
        return min(1, max(0, v * intensity))
    }

    private static func smooth(_ x: Double) -> Double {
        let c = min(1, max(0, x * 2.2))
        return c * c * (3 - 2 * c)
    }
}
