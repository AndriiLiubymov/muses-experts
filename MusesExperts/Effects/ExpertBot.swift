import SwiftUI
import BotAvatarsKit

/// A bot avatar for an expert, with every look knob read from the tuner.
struct ExpertBot: View {
    var expert: Expert
    var size: Double
    var state: BotAvatarState = .default
    var whirl: Bool = false
    var interactive: Bool = true
    /// A still pose (no idle motion, no hops).
    var paused: Bool = false
    /// Bump to play the tap reaction once.
    var poke: Int = 0
    /// Bot Lab previews a design before it is saved.
    var preview: BotDesign? = nil
    @Environment(EffectsConfig.self) private var fx

    var body: some View {
        let d = preview ?? fx.design(for: expert)
        let m = d.material
        var bot = BotAvatar(
            type: d.shape,
            face: d.face,
            state: state,
            size: size,
            color: BotColor(String(format: "#%06X", d.hex)),
            ink: d.ink.color,
            brightness: m.brightness,
            saturation: m.saturation,
            speed: d.motion.speed * fx.botSpeed,
            paused: paused,
            seed: Double(expert.id.unicodeScalars.reduce(0) { $0 + Int($1.value) }),
            shading: m.shading,
            shadow: m.shadow,
            highlight: m.highlight,
            depth: m.depth,
            light: m.light,
            rim: m.rim,
            spread: m.spread,
            interactive: interactive,
            whirl: whirl ? BotAvatarWhirl(strength: fx.botWhirlSelected) : .off,
            jump: d.motion.jump
        )
        bot.poke = poke
        // A non-interactive bot must not swallow taps meant for its card or row:
        // BotAvatar keeps its own tap handler even when `interactive` is off.
        return bot.allowsHitTesting(interactive)
    }
}
