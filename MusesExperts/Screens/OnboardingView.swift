import SwiftUI
import BotAvatarsKit
import BorderBeamKit
import ThinkingOrbsKit
import MetalFxKit

struct OnboardingView: View {
    @Environment(AppModel.self) private var app
    @Environment(EffectsConfig.self) private var fx
    @GestureState private var drag: CGFloat = 0

    private let pages = 3
    /// Kept in the model, like the demos' progress below: the wave draws this
    /// screen in a view of its own, which would otherwise start from page 1.
    private var page: Int {
        get { app.onbPage }
        nonmutating set { app.onbPage = newValue }
    }

    var body: some View {
        ZStack {
            MuseBackground(tint: [Expert.by(app.heroID).color, Expert.by(app.heroID).color, Color(hex: 0xFFB08A)][page], glow: 0.38)
                .animation(.easeInOut(duration: 0.6), value: page)
                .animation(.easeInOut(duration: 0.7), value: app.heroID)

            VStack(spacing: 0) {
                header
                GeometryReader { geo in
                    HStack(spacing: 0) {
                        HeroPage().frame(width: geo.size.width).clipped().allowsHitTesting(page == 0)
                        VoicePage(active: page == 1).frame(width: geo.size.width).mask(Rectangle().padding(.vertical, -400)).allowsHitTesting(page == 1)
                        WordsPage(active: page == 2).frame(width: geo.size.width).clipped().allowsHitTesting(page == 2)
                    }
                    .offset(x: -CGFloat(page) * geo.size.width + drag)
                    .animation(.spring(response: 0.5, dampingFraction: 0.86), value: page)
                    .gesture(
                        DragGesture()
                            .updating($drag) { v, s, _ in s = v.translation.width }
                            .onEnded { v in
                                let t = v.predictedEndTranslation.width
                                if t < -80 { page = min(pages - 1, page + 1) }
                                if t > 80 { page = max(0, page - 1) }
                            }
                    )
                }
                footer
            }
        }
    }

    private var header: some View {
        HStack {
            Spacer()
            SkipButton { app.go(.picker, wave: .vertical, from: "onb.skip") }
                .waveSource("onb.skip", in: app)
                .opacity(page == pages - 1 ? 0 : 1)
        }
        .modifier(AfterSplash(delay: 0.85, rise: 0))
        .padding(.horizontal, Muse.barMargin)
        .frame(height: 44)
    }

    private var footer: some View {
        VStack(spacing: 40) {
            HStack(spacing: 6) {
                ForEach(0..<pages, id: \.self) { i in
                    Capsule()
                        .fill(i == page ? Muse.lilac : Color.white.opacity(0.22))
                        .frame(width: i == page ? 22 : 6, height: 6)
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: page)

            MetalFx(variant: .button, preset: fx.metalPreset, strength: fx.metalStrength, cornerRadius: 30,
                    fill: Color(hex: 0x1B1328)) {
                HStack(spacing: 8) {
                    Text(page == pages - 1 ? "Meet your experts" : "Continue")
                        .font(Muse.ui(17, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 60)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if page < pages - 1 { page += 1 } else { app.go(.picker, wave: .vertical, from: "onb.cta") }
            }
            .waveSource("onb.cta", in: app)
            .padding(.horizontal, 24)
        }
        .padding(.bottom, 12)
        .modifier(AfterSplash(delay: 0.75))
    }
}

// MARK: - Page 1: the family of experts

private struct HeroPage: View {
    @Environment(AppModel.self) private var app
    /// Slots: position and size. Slot 0 is the centre.
    private let slots: [(size: CGFloat, point: CGPoint)] = [
        (150, CGPoint(x: 0.50, y: 0.42)),
        (74, CGPoint(x: 0.18, y: 0.24)),
        (70, CGPoint(x: 0.82, y: 0.20)),
        (66, CGPoint(x: 0.20, y: 0.66)),
        (82, CGPoint(x: 0.80, y: 0.64)),
    ]
    /// Which expert sits in which slot.
    @State private var order = ["ava", "june", "stella", "nora", "lumi"]
    @State private var swaps = 0
    @State private var pokes: [String: Int] = [:]

    private func bringToCentre(_ id: String) {
        guard let i = order.firstIndex(of: id) else { return }
        // Tapping the centre bot: just its hop.
        guard i != 0 else { pokes[id, default: 0] += 1; return }
        swaps += 1
        withAnimation(.spring(response: 0.6, dampingFraction: 0.72)) {
            order.swapAt(0, i)
            app.heroID = id
        }
        app.selected = [id]
        // Once it has landed in the centre, play its tap reaction.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { pokes[id, default: 0] += 1 }
    }

    /// The expert whose bot is under (or nearest to) a tap.
    private func botAt(_ p: CGPoint, in size: CGSize) -> String? {
        var best: (id: String, d: CGFloat)?
        for (i, id) in order.enumerated() {
            let s = slots[i]
            let c = CGPoint(x: s.point.x * size.width, y: s.point.y * size.height - s.size * 0.08)
            let d = hypot(p.x - c.x, p.y - c.y)
            if d <= s.size * 0.7, d < (best?.d ?? .infinity) { best = (id, d) }
        }
        return best?.id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            GeometryReader { geo in
                BotAvatarStage {
                    ZStack {
                        ForEach(Expert.all) { e in
                            let slot = order.firstIndex(of: e.id) ?? 0
                            let s = slots[slot]
                            let centre = slot == 0
                            ZStack {
                                ZStack {
                                    Circle().fill(RadialGradient(colors: [e.color.opacity(centre ? 0.2 : 0.12), .clear], center: .center, startRadius: 0, endRadius: 150 * 0.9))
                                        .frame(width: 300, height: 300)
                                    // Rendered at the centre size and scaled, so the swap animates smoothly.
                                    ExpertBot(expert: e, size: 150, whirl: centre, interactive: false, poke: pokes[e.id, default: 0])
                                        .floating(seed: Double(e.id.count))
                                }
                                .allowsHitTesting(false)
                                // Until the splash's ball pops, everyone waits inside it.
                                .scaleEffect(app.heroOut || centre ? s.size / 150 : 0.05)

                                // The only tap target: a circle the size of the bot itself
                                // (the glows above overlap the neighbours).
                            }
                            .frame(width: s.size * 1.3, height: s.size * 1.3)
                            .zIndex(centre ? 1 : 0)
                            .position(x: (app.heroOut ? s.point.x : slots[0].point.x) * geo.size.width,
                                      y: (app.heroOut ? s.point.y : slots[0].point.y) * geo.size.height)
                            .animation(.spring(response: 0.75, dampingFraction: 0.62).delay(0.04 + Double(slot) * 0.05), value: app.heroOut)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    // One tap handler for the whole scene: the nearest bot within
                    // reach of the finger wins. Per-bot hit areas fought each other.
                    .contentShape(Rectangle())
                    .onTapGesture(coordinateSpace: .local) { p in
                        if let id = botAt(p, in: geo.size) { bringToCentre(id) }
                    }
                }
                .botAvatarPointer()
                .waveSource("hero.stage", in: app)
                .sensoryFeedback(.impact(weight: .medium), trigger: swaps)
            }
            .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 14) {
                SerifTitle(lead: "Meet your ", accent: "Muses", trail: "\nexperts", size: 40)
                Text("Five specialists for love, family and everything in between — by text or by voice, any hour.")
                    .font(Muse.ui(17))
                    .foregroundStyle(Muse.text2)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
            .modifier(AfterSplash(delay: 0.55))
        }
        .onAppear { app.selected = [app.heroID] }
    }
}

// MARK: - Page 2: voice

private struct VoicePage: View {
    var active: Bool
    @Environment(AppModel.self) private var app
    private var hero: Expert { .by(app.heroID) }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)
            // The ring draws inside ~60% of its box (the rest is glow room), so the
            // box is trimmed to the visible ring: the 40 pt gap is to what you see.
            UserVoiceGlow(expert: hero, type: .pill, active: active, cornerRadius: 28, seed: 7) {
                LiveTranscript(active: active, tint: hero.color)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(hex: 0x1A1325)))
            }
            // The ring hangs 40 pt above the transcript and takes no layout room,
            // so it can rise into the empty top of the screen.
            .overlay(alignment: .top) {
                ExpertRing(expert: hero, phase: .speaking, size: 341)
                    .overlay { ExpertBot(expert: hero, size: 96, interactive: false) }
                    .frame(height: 231)
                    .offset(y: -(231 + 29))  // box overhangs the visible ring by ~11 pt
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 139)

            VStack(alignment: .leading, spacing: 14) {
                SerifTitle(lead: "Talk it ", accent: "out loud", size: 40)
                Text("Switch to voice anytime. Your expert listens, reflects and answers in real time.")
                    .font(Muse.ui(17))
                    .foregroundStyle(Muse.text2)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }
}

/// Speech recognition, simulated: words resolve one by one out of a blur,
/// the way live dictation firms up, then the line clears for the next one.
private struct LiveTranscript: View {
    var active: Bool
    var tint: Color

    private static let lines = [
        "I just want him to really hear me when I talk about my day",
        "How do I tell my mom I need more space without hurting her",
        "We keep having the same fight and I don't know why",
    ]
    @Environment(AppModel.self) private var app
    @Environment(\.inWave) private var inWave
    @State private var listening = false
    private var line: Int { app.onbLine }
    private var shown: Int { app.onbShown }

    private var words: [String] { Self.lines[line].split(separator: " ").map(String.init) }

    private var transcript: Text {
        words.enumerated().reduce(Text("")) { acc, item in
            let (i, w) = item
            let alpha: Double = i >= shown ? 0 : (i >= shown - 2 ? 0.55 : 0.95)
            return acc + Text(i == 0 ? w : " " + w).foregroundColor(.white.opacity(alpha))
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "waveform")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
                .symbolEffect(.variableColor.iterative.dimInactiveLayers, options: .repeat(.continuous), isActive: listening)
                .frame(height: 22)
            // The whole line is laid out from the start (unheard words are
            // clear), so nothing reflows; words fade in and firm up in place.
            // The card is as tall as the longest phrase needs, not a fixed 4 lines:
            // the hidden copies size it, so nothing jumps when the line changes.
            ZStack(alignment: .topLeading) {
                ForEach(Self.lines, id: \.self) { Text($0).hidden() }
                transcript.contentTransition(.interpolate)
            }
            .font(Muse.ui(16))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .task(id: active) {
            guard !inWave else { return }
            app.onbShown = 0
            listening = false
            guard active else { return }
            try? await Task.sleep(for: .milliseconds(500))
            while !Task.isCancelled {
                listening = true
                for i in 1...words.count {
                    // Speech has rhythm: short words come quicker.
                    let w = words[i - 1]
                    try? await Task.sleep(for: .milliseconds(140 + w.count * 28 + Int.random(in: 0...90)))
                    if Task.isCancelled { return }
                    withAnimation(.smooth(duration: 0.45)) { app.onbShown = i }
                }
                listening = false
                try? await Task.sleep(for: .seconds(1.8))
                if Task.isCancelled { return }
                withAnimation(.smooth(duration: 0.4)) { app.onbShown = 0 }
                try? await Task.sleep(for: .milliseconds(450))
                if Task.isCancelled { return }
                app.onbLine = (line + 1) % Self.lines.count
            }
        }
    }
}

private struct BlurFade: ViewModifier {
    var radius: CGFloat
    var opacity: Double
    var y: CGFloat
    func body(content: Content) -> some View {
        content.blur(radius: radius).opacity(opacity).offset(y: y)
    }
}

extension AnyTransition {
    static var blurFade: AnyTransition {
        .modifier(active: BlurFade(radius: 6, opacity: 0, y: 4), identity: BlurFade(radius: 0, opacity: 1, y: 0))
    }
}

// MARK: - Page 3: words that land

private struct WordsPage: View {
    var active: Bool
    @Environment(EffectsConfig.self) private var fx

    private static let reply = "“Three years of your laugh in the kitchen and your cold feet — I'd choose all of it again. Here's to the next three, and every ordinary Tuesday in between.”"
    private var replyWords: [String] { Self.reply.split(separator: " ").map(String.init) }

    /// 0 nothing · 1 user · 2 second user · 3 typing · 4 reply streaming · 5 reply done + follow-up
    private var step: Int { app.onbStep }
    private var streamed: Int { app.onbStreamed }
    private var liked: Bool { app.onbLiked }
    @Environment(AppModel.self) private var app
    @Environment(\.inWave) private var inWave
    @State private var arrivals = 0
    @State private var lumiPoke = 0
    /// Where the conversation starts, from the top of the page.
    static let top: CGFloat = 72

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                if step >= 1 {
                    HStack {
                        Spacer()
                        Text("Anniversary note — 3 years, not cheesy 🙏")
                            .font(Muse.ui(15))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LinearGradient(colors: [Muse.lilacDeep, Color(hex: 0x6B4BD6)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                    }
                    .transition(.bubble(from: .bottomTrailing))
                }
                if step >= 2 {
                    HStack {
                        Spacer()
                        Text("He hates big words. Keep it real ❤️")
                            .font(Muse.ui(15))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LinearGradient(colors: [Muse.lilacDeep, Color(hex: 0x6B4BD6)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                    }
                    .transition(.bubble(from: .bottomTrailing))
                }
                if step == 3 {
                    typing("Lumi is writing…")
                        .transition(.bubble(from: .bottomLeading))
                }
                if step >= 4 {
                    HStack(alignment: .bottom, spacing: 8) {
                        ExpertBot(expert: .lumi, size: 40, poke: lumiPoke)
                        Text(Self.reply)
                            .font(.system(size: 17))
                            .hidden()
                            .overlay(alignment: .topLeading) {
                                Text(replyWords.prefix(streamed).joined(separator: " "))
                                    .font(.system(size: 17))
                                    .foregroundStyle(.white)
                            }
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: 0x1E1629)))
                            .borderBeam(.md, colorVariant: fx.beam(for: .lumi), theme: .dark, duration: fx.beamDuration,
                                        active: step == 4,
                                        borderRadius: 20, hueRange: fx.beamHueRange, strength: fx.beamStrength)
                            // The user's reaction, tapped once Lumi finishes.
                            .overlay(alignment: .bottomTrailing) {
                                if liked { LikeBadge().offset(x: 10, y: 14).transition(.likePop) }
                            }
                    }
                    .padding(.trailing, 40)  // + page 24 = 64 pt from the screen edge
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.bubble(from: .bottomLeading))
                }
                if step >= 5 {
                    typing("Lumi is writing a cheekier version…")
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, WordsPage.top)
            .frame(maxHeight: .infinity, alignment: .top)
            .sensoryFeedback(.impact(weight: .light), trigger: arrivals)

            VStack(alignment: .leading, spacing: 14) {
                SerifTitle(lead: "Words that ", accent: "land", size: 40)
                Text("Scripts for hard talks, love notes that sound like you, calm plans for family chaos.")
                    .font(Muse.ui(17))
                    .foregroundStyle(Muse.text2)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .task(id: active) {
            guard !inWave else { return }
            app.onbStep = 0; app.onbStreamed = 0; app.onbLiked = false
            guard active else { return }
            let pop = Animation.spring(response: 0.5, dampingFraction: 0.68)
            try? await Task.sleep(for: .milliseconds(450))
            if Task.isCancelled { return }
            withAnimation(pop) { app.onbStep = 1 }; arrivals += 1
            try? await Task.sleep(for: .milliseconds(900))
            if Task.isCancelled { return }
            withAnimation(pop) { app.onbStep = 2 }; arrivals += 1
            try? await Task.sleep(for: .milliseconds(800))
            if Task.isCancelled { return }
            withAnimation(pop) { app.onbStep = 3 }
            try? await Task.sleep(for: .milliseconds(1500))
            if Task.isCancelled { return }
            withAnimation(pop) { app.onbStep = 4; app.onbStreamed = 1 }; arrivals += 1
            Task { try? await Task.sleep(for: .milliseconds(250)); lumiPoke += 1 }
            for i in 2...replyWords.count {
                try? await Task.sleep(for: .milliseconds(85))
                if Task.isCancelled { return }
                withAnimation(.easeOut(duration: 0.15)) { app.onbStreamed = i }
            }
            try? await Task.sleep(for: .milliseconds(550))
            if Task.isCancelled { return }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.5)) { app.onbLiked = true }
            try? await Task.sleep(for: .milliseconds(900))
            if Task.isCancelled { return }
            withAnimation(pop) { app.onbStep = 5 }
        }
    }

    private func typing(_ text: String) -> some View {
        HStack(spacing: 8) {
            ThinkingOrb(state: fx.orb(for: .lumi), size: .px20, theme: .dark, speed: fx.orbSpeed)
            Text(text)
                .font(Muse.ui(13))
                .foregroundStyle(Muse.text3)
        }
        .padding(.leading, 48)  // bot 40 + gap 8: the bubble's left edge
    }
}

/// A tapback-style "Like" the user leaves on Lumi's message.
private struct LikeBadge: View {
    @State private var bounce = 0
    var body: some View {
        Image(systemName: "hand.thumbsup.fill")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .symbolEffect(.bounce.up, value: bounce)
            .frame(width: 32, height: 32)
            .background(Circle().fill(LinearGradient(colors: [Muse.lilacDeep, Color(hex: 0x6B4BD6)], startPoint: .topLeading, endPoint: .bottomTrailing)))
            .shadow(color: Muse.lilacDeep.opacity(0.5), radius: 8, y: 2)
            .sensoryFeedback(.impact(weight: .medium), trigger: bounce)
            .task { try? await Task.sleep(for: .milliseconds(120)); bounce += 1 }
    }
}

private extension AnyTransition {
    /// Pops out of the bubble's corner with a little overshoot and tilt.
    static var likePop: AnyTransition {
        .modifier(active: LikePopFx(t: 0), identity: LikePopFx(t: 1))
    }
}

private struct LikePopFx: ViewModifier {
    var t: CGFloat
    func body(content: Content) -> some View {
        content
            .scaleEffect(0.2 + 0.8 * t, anchor: .topLeading)
            .rotationEffect(.degrees(-25 * (1 - t)))
            .opacity(Double(t))
    }
}

extension AnyTransition {
    /// A chat bubble popping in from its tail corner.
    static func bubble(from anchor: UnitPoint) -> AnyTransition {
        .asymmetric(
            insertion: .scale(scale: 0.55, anchor: anchor).combined(with: .opacity).combined(with: .offset(y: 18)),
            removal: .opacity.combined(with: .scale(scale: 0.95, anchor: anchor))
        )
    }
}

// MARK: - helpers

/// Held back until the splash's ball has popped, then eased in.
private struct AfterSplash: ViewModifier {
    var delay: Double
    var rise: CGFloat = 26
    @Environment(AppModel.self) private var app
    func body(content: Content) -> some View {
        content
            .opacity(app.heroOut ? 1 : 0)
            .blur(radius: app.heroOut ? 0 : 8)
            .offset(y: app.heroOut ? 0 : rise)
            .animation(.spring(response: 0.7, dampingFraction: 0.9).delay(delay), value: app.heroOut)
    }
}

private struct Floating: ViewModifier {
    var seed: Double
    func body(content: Content) -> some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            content.offset(x: sin(t * 0.6 + seed) * 5, y: sin(t * 0.9 + seed * 1.7) * 8)
        }
    }
}

extension View {
    func floating(seed: Double) -> some View { modifier(Floating(seed: seed)) }
}

/// Native glass "Skip" (flat while a wave runs).
private struct SkipButton: View {
    var action: () -> Void
    @Environment(\.inWave) private var inWave
    @State private var taps = 0
    var body: some View {
        let b = Button {
            taps += 1
            action()
        } label: {
            // A 44 pt capsule in the shared button row (y 62–106, 16 from the edge).
            Text("Skip").font(Muse.ui(15, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 17)
                .frame(minWidth: 64, minHeight: 44)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        if inWave {
            b.background(Capsule().fill(Muse.surfaceHi))
                .overlay(Capsule().strokeBorder(Muse.stroke, lineWidth: 0.7))
        } else {
            b.glassEffect(.regular.interactive(), in: .capsule)
        }
    }
}
