import SwiftUI
import Observation
import DistortionWavesKit

enum Route: Hashable {
    case onboarding
    case picker
    case list
    case chat(String)
    case voice(String)
    case botLab

    var expertID: String? {
        switch self {
        case .chat(let id), .voice(let id): return id
        default: return nil
        }
    }

    /// Where a back swipe from the left edge goes.
    var back: Route? {
        switch self {
        case .chat: return .list
        case .voice(let id): return .chat(id)
        default: return nil
        }
    }
}

/// Navigation. Big moments travel on a distortion wave; everything else
/// slides. A wave renders the current screen and the next one; when it has
/// finished, the next screen becomes current and the wave is remounted at rest.
@Observable
final class AppModel {
    var route: Route = .onboarding
    var pending: Route?
    var waveOn = false
    /// The wave is only in the view tree while a transition runs: its shader
    /// can't draw UIKit-backed views (scroll views, text fields) even at rest.
    var waveMounted = false
    var waveSource: CGRect = .zero
    var waveType: DistortionWaveType = .vertical
    var waveEpoch = 0
    /// The front has crossed the screen: the live screen is mounted under the
    /// wave, which only finishes clearing the edges on top and takes no touches.
    var waveHandedOver = false
    /// The wave still draws its own copy of the new screen over the live one,
    /// until that has drawn: without it the hand-over shows a black flash.
    var waveCovering = false
    /// The screen a plain slide is leaving: it stays in the tree, moving off,
    /// until the slide ends.
    var leaving: Route?
    var slideForward = true
    /// How far the slide has come, 0–1.
    var slide: CGFloat = 1
    private var slideRun = 0
    /// The onboarding's page and how far its demos have played, for the same
    /// reason as the call's state below.
    var onbPage = 0
    var onbLine = 0
    var onbShown = 0
    var onbStep = 0
    var onbStreamed = 0
    var onbLiked = false
    var frames: [String: CGRect] = [:]
    var showTuner = false
    /// The opening animation is on screen, over the onboarding.
    var splash = false
    /// The splash's ball has popped: the onboarding's bots fly out and its controls come in.
    var heroOut = true
    /// When the current call began. Kept here, not in VoiceView: the screen is
    /// drawn by a different view during the wave, and its state would reset.
    var callStarted = Date()
    /// What the call shows right now, for the same reason.
    var callPhase: RingPhase = .idle
    var callBotCaption = ""
    var callUserCaption = ""
    /// How many words of each caption are revealed (the full line is laid out from the start).
    var callBotShown = 0
    var callUserShown = 0
    /// Set by the call's keyboard button: the chat opens with the composer focused.
    var focusComposer = false

    var selected: Set<String> = ["ava", "lumi", "stella"]
    /// The expert in the middle of the onboarding hero; it arrives in the
    /// picker as the only one selected.
    var heroID = "ava"

    var inWave: Bool { waveMounted }

    func go(_ next: Route, wave: DistortionWaveType? = nil, from key: String? = nil, forward: Bool = true) {
        // Only the wave's own first part blocks navigation; its fading edges don't.
        guard !waveMounted || waveHandedOver, next != route else { return }
        if waveMounted { finishWave() }
        if case .voice = next {
            callStarted = Date()
            callPhase = .idle
            callBotCaption = ""
            callUserCaption = ""
            callBotShown = 0
            callUserShown = 0
        }
        if let wave, EffectsConfig.shared.wavesEnabled, let key, let frame = frames[key] {
            leaving = nil
            pending = next
            waveType = wave
            waveSource = frame
            waveMounted = true
            // The wave is sent out from its view's onAppear (launchWave), once it
            // is really on screen: a fixed delay could fire before a heavy screen
            // has mounted, and a wave mounted already "revealed" never runs.
            let epoch = waveEpoch
            let limit = EffectsConfig.shared.waveStyle(wave, expert: nil).duration + 1.5
            // Safety net: whatever happens to the animation, never stay stuck in a wave.
            DispatchQueue.main.asyncAfter(deadline: .now() + limit) {
                if self.waveMounted, self.waveEpoch == epoch { self.finishWave() }
            }
        } else {
            slideForward = forward
            leaving = route
            slide = 0
            route = next
            slideRun += 1
            let run = slideRun
            // The new screen mounts off screen first and moves on the next turn,
            // so building it doesn't cost the slide its first frames.
            DispatchQueue.main.async {
                guard self.slideRun == run else { return }
                withAnimation(.spring(response: 0.48, dampingFraction: 1)) {
                    self.slide = 1
                } completion: {
                    if self.slideRun == run { self.leaving = nil }
                }
            }
        }
    }

    /// Called by the wave's view once it is on screen, at rest.
    func launchWave() {
        guard waveMounted, !waveOn else { return }
        DispatchQueue.main.async { if self.waveMounted { self.waveOn = true } }
    }

    /// The front has crossed: the next screen goes live now, not when the edges
    /// have cleared, ~2 s later, so it answers touches straight away.
    func handOverWave() {
        guard let pending, waveMounted, !waveHandedOver else { return }
        route = pending
        self.pending = nil
        waveCovering = true
        waveHandedOver = true
        let epoch = waveEpoch
        // Counted in short turns of the main thread, not as one delay: mounting
        // the live screen can hold the thread for longer than any fixed delay.
        Task { @MainActor in
            for _ in 0..<12 { try? await Task.sleep(for: .milliseconds(16)) }
            if self.waveEpoch == epoch { self.waveCovering = false }
        }
    }

    func finishWave() {
        guard waveMounted else { return }
        if !waveHandedOver, let pending { route = pending }
        pending = nil
        waveOn = false
        waveMounted = false
        waveHandedOver = false
        waveCovering = false
        waveEpoch += 1
    }

    var selectedExperts: [Expert] { Expert.all.filter { selected.contains($0.id) } }
}

/// True while the screen is being drawn through a distortion wave: swap
/// UIKit-backed views (text fields, scroll views) for plain SwiftUI then.
private struct InWaveKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var inWave: Bool {
        get { self[InWaveKey.self] }
        set { self[InWaveKey.self] = newValue }
    }
}

/// A ScrollView that becomes a clipped stack while a wave passes over it.
struct WaveSafeScroll<Content: View>: View {
    var bottomAnchored = false
    @ViewBuilder var content: () -> Content
    @Environment(\.inWave) private var inWave

    var body: some View {
        if inWave {
            GeometryReader { geo in
                VStack(spacing: 0) { content() }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: bottomAnchored ? .bottom : .top)
                    .clipped()
            }
        } else {
            ScrollView(showsIndicators: false) { content() }
                .defaultScrollAnchor(bottomAnchored ? .bottom : .top)
        }
    }
}
