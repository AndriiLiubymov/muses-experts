import SwiftUI
import BotAvatarsKit
import MetalFxKit
import ThinkingOrbsKit

struct VoiceView: View {
    var expert: Expert
    @Environment(AppModel.self) private var app
    @Environment(EffectsConfig.self) private var fx

    private var phase: RingPhase {
        get { app.callPhase }
        nonmutating set { app.callPhase = newValue }
    }
    private var botCaption: String {
        get { app.callBotCaption }
        nonmutating set { app.callBotCaption = newValue }
    }
    private var userCaption: String {
        get { app.callUserCaption }
        nonmutating set { app.callUserCaption = newValue }
    }
    private var botShown: Int {
        get { app.callBotShown }
        nonmutating set { app.callBotShown = newValue }
    }
    private var userShown: Int {
        get { app.callUserShown }
        nonmutating set { app.callUserShown = newValue }
    }

    /// The whole line is laid out from the start, so nothing reflows. Words
    /// firm up along a soft ramp four words long, so each one takes several
    /// steps to arrive: a smooth wash rather than word-by-word pops.
    private static let ramp = 4.0
    private func fading(_ line: String, shown: Int, base: Double) -> Text {
        line.split(separator: " ").enumerated().reduce(Text("")) { acc, item in
            let (i, w) = item
            let t = min(1, max(0, (Double(shown) - Double(i)) / Self.ramp))
            let a = base * t * t * (3 - 2 * t)  // smoothstep
            return acc + Text(i == 0 ? String(w) : " " + w).foregroundColor(.white.opacity(a))
        }
    }
    @State private var muted = false
    @State private var showProfile = false
    @Environment(\.inWave) private var inWave
    private var started: Date { app.callStarted }

    var body: some View {
        NativeScreen(leading: [NavAction(id: "down", system: "chevron.down") { app.go(.chat(expert.id), forward: false) }]) {
            Button { showProfile = true } label: { titleView }
                .buttonStyle(.plain)
                .accessibilityHint("Shows \(expert.name)'s profile")
        } content: {
            ZStack {
                MuseBackground(tint: expert.color, glow: 0.30)
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    stage
                    Spacer(minLength: 0)
                    captions
                    controls
                }
                // As high above the home indicator as in the design.
                .padding(.bottom, Muse.windowInsets.bottom)
            }
        }
        // The glow runs along the physical edges of the screen. Inside the
        // navigation container UIKit kept it above the home indicator, 34 pt
        // short of the bottom, so it is its own layer over the whole screen.
        .overlay {
            UserVoiceGlow(expert: expert, type: .mobile, active: phase == .listening && !muted, cornerRadius: 62, seed: 11) {
                Color.clear
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .expertProfile(expert, isPresented: $showProfile)
        .task(id: inWave) {
            // The wave draws a stand-in of this screen; the call itself runs
            // only on the real one, so it doesn't restart when the wave ends.
            guard !inWave else { return }
            await runScript()
        }
    }

    private var titleView: some View {
        ExpertTitle(expert: expert, indicator: .live) {
            TimelineView(.periodic(from: .now, by: 1)) { tl in
                let s = Int(tl.date.timeIntervalSince(started))
                Text(String(format: "%d:%02d · %@", s / 60, s % 60, expert.role))
                    .contentTransition(.numericText())
            }
        }
    }

    private var stage: some View {
        VStack(spacing: 26) {
            ZStack {
                ExpertRing(expert: expert, phase: muted && phase == .listening ? .idle : phase, size: 310)
                ExpertBot(expert: expert, size: 96, state: phase == .thinking ? .working : .default)
                    .scaleEffect(phase == .speaking ? 1.04 : 1)
                    .animation(.spring(response: 0.5, dampingFraction: 0.6), value: phase)
            }
            .frame(width: 310, height: 310)

            HStack(spacing: 8) {
                if phase == .thinking {
                    ThinkingOrb(state: fx.orb(for: expert), size: .px20, theme: .dark, speed: fx.orbSpeed)
                } else {
                    Circle().fill(phaseColor).frame(width: 7, height: 7)
                }
                Text(phaseLabel)
                    .font(Muse.ui(14, weight: .medium))
                    .foregroundStyle(Muse.text2)
                    .contentTransition(.opacity)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .glass(18)
            .animation(.easeInOut(duration: 0.25), value: phase)
        }
    }

    private var captions: some View {
        VStack(spacing: 12) {
            fading(botCaption, shown: botShown, base: 1)
                .font(Muse.display(22).italic())
                .multilineTextAlignment(.center)
                .contentTransition(.interpolate)
                .frame(maxWidth: .infinity, minHeight: 60)
            // What you said, as it's recognised.
            fading(userCaption.isEmpty ? " " : "“\(userCaption)”", shown: userShown, base: 0.72)
                .font(Muse.ui(19))
                .lineSpacing(2)
                .multilineTextAlignment(.center)
                .contentTransition(.interpolate)
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .padding(.horizontal, 30)
        .padding(.bottom, 26)
    }

    private var controls: some View {
        HStack(spacing: 34) {
            GlassIconButton(system: muted ? "mic.slash.fill" : "mic.fill", size: 62,
                            tint: muted ? Color.white.opacity(0.85) : nil,
                            symbolColor: muted ? Muse.bg0 : .white, effect: .none) {
                withAnimation(.snappy) { muted.toggle() }
            }

            GlassIconButton(system: "phone.down.fill", size: 78, tint: Muse.danger, effect: .wiggle) {
                app.go(.chat(expert.id), wave: .center, from: "voice.end")
            }
            .waveSource("voice.end", in: app)

            GlassIconButton(system: "keyboard", size: 62, effect: .bounce) {
                app.focusComposer = true
                app.go(.chat(expert.id), forward: false)
            }
        }
        .padding(.bottom, 26)
    }

    private var phaseLabel: String {
        switch phase {
        case .idle: return "Connecting…"
        case .listening: return muted ? "Muted" : "Listening"
        case .speaking: return "\(expert.name) is speaking"
        case .thinking: return "\(expert.name) is thinking"
        }
    }

    private var phaseColor: Color {
        switch phase {
        case .listening: return muted ? Muse.text3 : Color(hex: 0x6BE3A0)
        case .speaking: return expert.color
        default: return Muse.text3
        }
    }

    // MARK: script

    @MainActor
    private func runScript() async {
        // -voicePhase listening|speaking|thinking pins one phase (for stills).
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-voicePhase"), i + 1 < args.count {
            phase = ["listening": .listening, "speaking": .speaking, "thinking": .thinking][args[i + 1]] ?? .idle
            botCaption = expert.voiceLines[0]
            botShown = 99
            userCaption = phase == .listening ? expert.userVoiceLines[0] : ""
            userShown = 99
            return
        }
        phase = .idle
        // "Connecting…" lasts 1.2 s from the call's start, the wave included.
        // At least 0.5 s after this view has come: the wave's copy covers it at first.
        let left = max(0.5, 1.2 - Date().timeIntervalSince(started))
        if left > 0 { try? await Task.sleep(for: .seconds(left)) }
        var i = 0
        while !Task.isCancelled {
            let line = expert.voiceLines[i % expert.voiceLines.count]
            phase = .speaking
            userCaption = ""
            await reveal(line, into: { botCaption = $0 }, shown: { botShown = $0 })
            try? await Task.sleep(for: .seconds(0.6))

            phase = .listening
            await reveal(expert.userVoiceLines[i % expert.userVoiceLines.count], into: { userCaption = $0 }, shown: { userShown = $0 }, pace: 0.34)
            try? await Task.sleep(for: .seconds(1.2))

            phase = .thinking
            try? await Task.sleep(for: .seconds(1.6))
            i += 1
        }
    }

    @MainActor
    private func reveal(_ text: String, into set: (String) -> Void, shown: (Int) -> Void, pace: Double = 0.2) async {
        shown(0)
        set(text)
        // The user line gets quote marks, which ride on its first and last word.
        let count = text.split(separator: " ").count
        for n in 1...max(1, count) {
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.7)) { shown(n) }
            try? await Task.sleep(for: .seconds(pace / max(0.2, fx.typingSpeed)))
        }
        // The line is complete: the tail of the ramp settles, word by word.
        for n in (count + 1)...(count + Int(Self.ramp)) {
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.7)) { shown(n) }
            try? await Task.sleep(for: .seconds(pace / max(0.2, fx.typingSpeed)))
        }
    }
}
