import SwiftUI

// The opening. A glass ball rises from the bottom edge with the heart from the
// app icon inside; it floats up, shrinks and pops, and the experts fly out of
// it straight to their places on the first onboarding page, which is already
// mounted underneath. It plays by itself; a tap or a swipe up hurries it.

/// Everything that moves, stepped once per frame. Not observed: the timeline redraws.
@MainActor
final class SplashSim {
    struct Spring {
        var x: CGFloat = 0, v: CGFloat = 0, target: CGFloat = 0
        var stiffness: CGFloat, damping: CGFloat
        mutating func step(_ dt: CGFloat) {
            let n = max(1, Int((dt / 0.004).rounded(.up))), h = dt / CGFloat(n)
            for _ in 0..<n {
                v += (-stiffness * (x - target) - damping * v) * h
                x += v * h
            }
        }
    }
    struct Sprite {
        var image: Int, size: CGFloat, pos: CGPoint, v: CGVector, angle: Double, spin: Double
        var delay: CGFloat, age: CGFloat = 0, life: CGFloat
    }
    struct Mote { var pos: CGPoint; var v: CGVector; var age: CGFloat = 0; var life: CGFloat; var size: CGFloat; var tint: Int }

    static let images = ["splash_heart", "splash_flower", "splash_sparkle", "splash_bubble", "splash_cloud",
                         "splash_duo", "splash_star", "splash_drop", "splash_egg", "splash_clover",
                         "splash_note_miss", "splash_note_talk", "splash_note_night", "splash_note_sorry", "splash_note_date"]

    private(set) var t: CGFloat = 0
    private(set) var size: CGSize = .zero
    /// Where the heart lands: the centre place of the onboarding hero.
    var landing = CGPoint.zero
    private var last: Date?
    private(set) var rise = Spring(stiffness: 46, damping: 11)     // the ball coming in
    private(set) var peek = Spring(stiffness: 80, damping: 14)     // the heart looking out
    private(set) var p = Spring(stiffness: 34, damping: 10.4)      // the way up: 0 bottom, 1 landed
    private(set) var burst: CGFloat?                               // when the ball popped
    private(set) var sprites: [Sprite] = []
    private(set) var motes: [Mote] = []
    private(set) var slosh = CGVector.zero
    private var launched = false
    private var dragBase: CGFloat?
    private var lastTouch: CGFloat = 0
    private var moteDebt: CGFloat = 0
    var onBurst: () -> Void = {}
    var onEnd: () -> Void = {}
    private var ended = false
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let pop = UIImpactFeedbackGenerator(style: .medium)

    /// How long the heart waits for a touch before it leaves by itself.
    private let hold: CGFloat = 2.3

    // MARK: geometry

    private func mix(_ a: CGFloat, _ b: CGFloat, _ k: CGFloat) -> CGFloat { a + (b - a) * k }
    var sinceBurst: CGFloat { burst.map { t - $0 } ?? -1 }

    var ball: (centre: CGPoint, radius: CGFloat) {
        let r0 = size.width * 0.62, r1: CGFloat = 116
        let start = CGPoint(x: size.width / 2, y: size.height + (1 - rise.x) * r0 * 1.25)
        let c = CGPoint(x: mix(start.x, landing.x, p.x), y: mix(start.y, landing.y, p.x))
        // Shrinks faster than it climbs, so it is a ball by mid-screen.
        let k = 1 - pow(1 - min(1, max(0, p.x)), 1.5)
        var r = mix(r0, r1, k)
        if sinceBurst > 0 { r *= 1 + 0.45 * (1 - exp(-sinceBurst * 14)) }
        return (c, r)
    }
    /// 1 while the ball is whole; a pop is quick.
    var glass: CGFloat { sinceBurst < 0 ? 1 : max(0, 1 - sinceBurst / 0.16) }
    var ring: (radius: CGFloat, kick: CGFloat) {
        guard sinceBurst >= 0 else { return (0, 0) }
        return (90 + sinceBurst * 900, max(0, 1 - sinceBurst / 0.55))
    }
    var heart: (centre: CGPoint, size: CGFloat, tilt: Double) {
        let start = CGPoint(x: size.width / 2, y: size.height - 46 + (1 - peek.x) * size.width * 0.95)
        let k = min(1.1, max(0, p.x))
        let s = mix(size.width * 0.68, 150, 1 - pow(1 - min(1, k), 1.5))
        return (CGPoint(x: mix(start.x, landing.x, p.x), y: mix(start.y, landing.y, p.x)), s,
                -14 * Double(1 - min(1, k)) + Double(sin(t * 1.3)) * 2 * Double(1 - min(1, k)))
    }
    /// The sky hands over to the onboarding background.
    var skyOpacity: CGFloat { sinceBurst < 0.05 ? 1 : max(0, 1 - (sinceBurst - 0.05) / 0.5) }
    var heartOpacity: CGFloat { sinceBurst < 0.5 ? 1 : max(0, 1 - (sinceBurst - 0.5) / 0.25) }

    // MARK: touch

    func drag(_ dy: CGFloat) {
        guard burst == nil else { return }
        if dragBase == nil { dragBase = p.x; soft.impactOccurred(intensity: 0.6) }
        let x = (dragBase ?? 0) - dy / max(1, size.height - landing.y)
        p.x = x < 0 ? x * 0.2 : min(1, x)
        p.v = 0
        lastTouch = t
    }
    func release(velocity: CGFloat) {
        guard burst == nil, dragBase != nil else { return }
        dragBase = nil
        launch(velocity: max(0, -velocity / max(1, size.height - landing.y)))
    }
    private func launch(velocity: CGFloat = 0) {
        launched = true
        p.target = 1
        p.v = min(4, velocity)
        soft.impactOccurred()
    }

    // MARK: step

    func step(_ now: Date, size: CGSize) {
        guard let last else { self.last = now; self.size = size; pop.prepare(); return }
        self.last = now
        self.size = size
        let dt = min(1.0 / 30, CGFloat(now.timeIntervalSince(last)))
        guard dt > 0, !ended else { return }
        t += dt
        rise.target = t > 0.12 ? 1 : 0
        peek.target = t > 0.55 ? 1 : 0
        rise.step(dt); peek.step(dt)
        if dragBase == nil {
            if !launched, t > hold { launch() }
            p.step(dt)
        }
        // The picture inside lags behind the ball.
        let want = p.v * 14
        slosh.dy += (max(-26, min(26, want)) - slosh.dy) * min(1, dt * 7)

        if burst == nil, launched, p.x > 0.985 { popBall() }
        trail(dt)
        stepParts(dt)
        if sinceBurst > 1.6 { ended = true; DispatchQueue.main.async { self.onEnd() } }
    }

    private func trail(_ dt: CGFloat) {
        guard burst == nil, t > 0.5 else { return }
        let b = ball
        moteDebt += dt * (8 + min(90, abs(p.v) * 60))
        while moteDebt > 1 {
            moteDebt -= 1
            let a = CGFloat.random(in: 0.1...0.9) * .pi            // off the lower rim
            let spread = p.x < 0.05
            let at = spread ? CGPoint(x: .random(in: 0...size.width), y: size.height - .random(in: 0...260))
                            : CGPoint(x: b.centre.x + cos(a) * b.radius, y: b.centre.y + sin(a) * b.radius)
            motes.append(Mote(pos: at, v: CGVector(dx: .random(in: -18...18), dy: .random(in: -46 ... -10)),
                              life: .random(in: 0.9...2), size: .random(in: 1.2...3), tint: .random(in: 0..<5)))
        }
    }

    private func popBall() {
        burst = t
        pop.impactOccurred()
        for i in 0..<36 {
            let note = i < 5
            // All round, but more of it upwards and to the sides.
            let a = CGFloat(i) * 2.39996 + .random(in: -0.25...0.25)   // golden angle: even, never in a row
            let sp = CGFloat.random(in: 620...1650)
            sprites.append(Sprite(image: note ? 10 + i : i % 10, size: note ? 168 : .random(in: 44...104),
                                  pos: CGPoint(x: landing.x + cos(a) * 30, y: landing.y + sin(a) * 30),
                                  v: CGVector(dx: cos(a) * sp * 0.8, dy: sin(a) * sp - 320),
                                  angle: .random(in: -25...25), spin: note ? .random(in: -30...30) : .random(in: -160...160),
                                  delay: .random(in: 0...0.12), life: .random(in: 0.95...1.35)))
        }
        for _ in 0..<90 {
            let a = CGFloat.random(in: 0...(2 * .pi)), sp = CGFloat.random(in: 120...900)
            motes.append(Mote(pos: CGPoint(x: landing.x + cos(a) * 110, y: landing.y + sin(a) * 110),
                              v: CGVector(dx: cos(a) * sp, dy: sin(a) * sp), life: .random(in: 0.5...1.3),
                              size: .random(in: 1.5...4), tint: .random(in: 0..<5)))
        }
        DispatchQueue.main.async { self.onBurst() }
    }

    private func stepParts(_ dt: CGFloat) {
        let drag = pow(0.13, dt)
        for i in sprites.indices {
            if sprites[i].delay > 0 { sprites[i].delay -= dt; continue }
            sprites[i].age += dt
            sprites[i].v.dx *= drag
            sprites[i].v.dy = sprites[i].v.dy * drag + 1500 * dt
            sprites[i].pos.x += sprites[i].v.dx * dt
            sprites[i].pos.y += sprites[i].v.dy * dt
            sprites[i].angle += sprites[i].spin * Double(dt)
        }
        let md = pow(0.18, dt)
        for i in motes.indices {
            motes[i].age += dt
            motes[i].v.dx *= md; motes[i].v.dy = motes[i].v.dy * md - 14 * dt
            motes[i].pos.x += motes[i].v.dx * dt; motes[i].pos.y += motes[i].v.dy * dt
        }
        motes.removeAll { $0.age >= $0.life }
        sprites.removeAll { $0.age >= $0.life || $0.pos.y > size.height + 90 }
    }
}

struct SplashView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sim = SplashSim()
    @State private var calm = false

    private static let tints: [Color] = [.white, Muse.lilac, Color(hex: 0xFF7FB0), Color(hex: 0xFFD37A), Color(hex: 0x8FE3C0)]

    var body: some View {
        GeometryReader { geo in
            if reduceMotion { still(geo.size) } else { film(geo.size) }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Muses")
    }

    private func film(_ size: CGSize) -> some View {
        TimelineView(.animation) { tl in
            let _ = sim.step(tl.date, size: size)
            let ball = sim.ball, ring = sim.ring
            ZStack {
                Rectangle().fill(.black)
                    .colorEffect(ShaderLibrary.splashSky(.float2(size), .float(sim.t), .float(min(1, max(0, sim.p.x))),
                                                         .float(min(1, sim.t / 0.7))))
                    .opacity(sim.skyOpacity)
                wordmark(size)
                heart
                parts
            }
            .frame(width: size.width, height: size.height)
            .clipped()
            // One flat picture first: otherwise SwiftUI runs the shader over the
            // pieces separately, and the glass shows seams and cut-outs.
            .compositingGroup()
            .layerEffect(ShaderLibrary.splashGlass(.float2(size), .float2(ball.centre), .float(ball.radius),
                                                   .float2(sim.slosh), .float(sim.glass), .float(sim.t),
                                                   .float(ring.radius), .float(ring.kick)),
                         maxSampleOffset: CGSize(width: 230, height: 230))
        }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { sim.drag($0.translation.height) }
            .onEnded { sim.release(velocity: $0.velocity.height) })
        .allowsHitTesting(!app.heroOut)
        .onAppear {
            aim(size)
            sim.onBurst = { app.heroOut = true }
            sim.onEnd = { app.splash = false }
        }
        .onChange(of: app.frames["hero.stage"]) { aim(size) }
    }

    private func aim(_ size: CGSize) {
        if let f = app.frames["hero.stage"], f.height > 0 {
            sim.landing = CGPoint(x: f.minX + f.width * 0.5, y: f.minY + f.height * 0.42)
        } else {
            sim.landing = CGPoint(x: size.width / 2, y: size.height * 0.32)
        }
    }

    private func wordmark(_ size: CGSize) -> some View {
        HStack(spacing: 0) {
            ForEach(Array("Muses".enumerated()), id: \.offset) { i, ch in
                let raw = min(1, max(0, (sim.t - 0.35 - CGFloat(i) * 0.09) / 0.75))
                let show = 1 - pow(1 - raw, 3)
                // The ball sweeps over the word, then it dissolves behind it.
                let gone = min(1, max(0, (sim.p.x - 0.42) / 0.38))
                Text(String(ch))
                    .font(Muse.display(84, weight: .medium)).italic()
                    .foregroundStyle(LinearGradient(colors: [.white, Muse.lilac], startPoint: .init(x: 0.5, y: 0.25), endPoint: .bottom))
                    .blur(radius: (1 - show) * 16 + gone * 14)
                    .opacity(show * (1 - gone))
                    .offset(y: (1 - show) * 26)
            }
        }
        .shadow(color: Muse.lilacDeep.opacity(0.55), radius: 26)
        .position(x: size.width / 2, y: size.height * 0.34)
    }

    private var heart: some View {
        let h = sim.heart
        let k = min(1, max(0, sim.p.x))
        // Drawn large and scaled down, so it stays sharp at the size it starts at.
        // Not interactive: its own tap and drag would take the touch from the ball.
        return ExpertBot(expert: .by(app.heroID), size: 300, interactive: false)
            .scaleEffect(h.size / 300)
            .rotationEffect(.degrees(h.tilt))
            .modifier(FloatingIn(seed: Double(app.heroID.count), amount: k))
            .opacity(sim.heartOpacity)
            .position(h.centre)
    }

    private var parts: some View {
        // Captured as values: a canvas that only holds the (unobserved) sim never redraws.
        let sprites = sim.sprites, motes = sim.motes
        return Canvas { ctx, _ in
            for m in motes {
                let k = m.age / m.life
                var c = ctx
                c.opacity = Double(min(1, k * 6) * (1 - k)) * 0.9
                let r = m.size
                c.fill(Path(ellipseIn: CGRect(x: m.pos.x - r, y: m.pos.y - r, width: r * 2, height: r * 2)), with: .color(Self.tints[m.tint]))
            }
            let art = SplashSim.images.map { ctx.resolve(Image($0)) }
            for s in sprites where s.delay <= 0 {
                let img = art[s.image]
                var c = ctx
                c.translateBy(x: s.pos.x, y: s.pos.y)
                c.rotate(by: .degrees(s.angle))
                let grow = min(1, s.age / 0.22)
                let scale = 0.15 + 0.85 * (1 - pow(1 - grow, 3))
                c.opacity = Double(min(1, (s.life - s.age) / 0.35))
                let w = s.size * scale, h = w * img.size.height / img.size.width
                c.draw(img, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
            }
        }
        .allowsHitTesting(false)
    }

    /// Reduce Motion: the word on the night sky, then a cross-fade.
    private func still(_ size: CGSize) -> some View {
        ZStack {
            Rectangle().fill(.black)
                .colorEffect(ShaderLibrary.splashSky(.float2(size), .float(3), .float(0), .float(1)))
            Text("Muses").font(Muse.display(84, weight: .medium)).italic().foregroundStyle(Muse.lilac)
                .position(x: size.width / 2, y: size.height * 0.34)
        }
        .opacity(calm ? 0 : 1)
        .task {
            try? await Task.sleep(for: .seconds(1.4))
            app.heroOut = true
            withAnimation(.easeInOut(duration: 0.5)) { calm = true }
            try? await Task.sleep(for: .seconds(0.6))
            app.splash = false
        }
    }
}

/// The onboarding bots' hover, faded in, so the heart lands already in step with them.
private struct FloatingIn: ViewModifier {
    var seed: Double
    var amount: CGFloat
    func body(content: Content) -> some View {
        let t = Date.timeIntervalSinceReferenceDate
        content.offset(x: sin(t * 0.6 + seed) * 5 * amount, y: sin(t * 0.9 + seed * 1.7) * 8 * amount)
    }
}
