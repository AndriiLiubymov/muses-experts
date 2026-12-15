import SwiftUI
import DistortionWavesKit

@main
struct MusesExpertsApp: App {
    @State private var app = AppModel()
    @State private var store = ChatStore()
    private let fx = EffectsConfig.shared

    init() {
        // Launch arguments for screenshots: -route list|picker|chat:ava|voice:lumi
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-route"), i + 1 < args.count {
            let r = args[i + 1]
            let model = AppModel()
            if r == "picker" { model.route = .picker }
            else if r == "list" { model.route = .list }
            else if r == "botlab" { model.route = .botLab }
            else if r.hasPrefix("chat:") { model.route = .chat(String(r.dropFirst(5))) }
            else if r.hasPrefix("voice:") { model.route = .voice(String(r.dropFirst(6))) }
            _app = State(initialValue: model)
        } else if !AssetExporter.enabled {
            let model = AppModel()
            model.splash = true
            model.heroOut = false
            _app = State(initialValue: model)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .environment(store)
                .environment(fx)
                .preferredColorScheme(.dark)
                .task { if AssetExporter.enabled { await AssetExporter.run(fx: fx) } }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(EffectsConfig.self) private var fx

    var body: some View {
        GeometryReader { geo in
            wave(insets: geo.safeAreaInsets)
        }
    }

    // The wave fills the whole screen, so it ignores the safe area; the
    // screens get it back as safe-area padding (backgrounds still bleed).
    @ViewBuilder
    private func wave(insets: EdgeInsets) -> some View {
        @Bindable var app = app
        let expert = (app.pending?.expertID ?? app.route.expertID).map(Expert.by)
        ZStack {
            // The live screen: always here except during the wave's first part,
            // so handing over and finishing never remount it.
            if !app.waveMounted || app.waveHandedOver {
                // Each screen keeps its identity here, whether it is the live one,
                // sliding off or uncovered by a back swipe: none is remounted.
                ForEach(layers, id: \.self) { r in
                    ZStack {
                        Muse.bg0
                        screen(r).safeAreaPadding(insets)
                    }
                    .overlay { Color.black.opacity(0.35 * depth(r)).allowsHitTesting(false) }
                    .offset(x: onTop(r) ? topX : -screenWidth * 0.3 * depth(r))
                    .shadow(color: .black.opacity(onTop(r) && layers.count > 1 ? 0.4 : 0), radius: 18)
                    .zIndex(onTop(r) ? 1 : 0)
                    .allowsHitTesting(r == app.route)
                    .transition(.identity)
                }
            }
            if app.waveMounted {
                let handedOver = app.waveHandedOver
                // A wave replaced before its edges cleared still reports its end:
                // it must not end the wave that replaced it.
                let epoch = app.waveEpoch
                DistortionWave(
                    isRevealed: app.waveOn,
                    source: app.waveSource,
                    style: fx.waveStyle(app.waveType, expert: expert),
                    appearance: .dark,
                    onFinish: { if app.waveEpoch == epoch { app.finishWave() } },
                    onCleared: { if app.waveEpoch == epoch { app.handOverWave() } }
                ) {
                    ZStack {
                        if !handedOver {
                            Muse.bg0
                            screen(app.route).safeAreaPadding(insets)
                        }
                    }
                } revealed: {
                    // Once handed over the live screen shows through; only the
                    // wave's edges and sparks are still drawn on top of it.
                    ZStack {
                        if !handedOver || app.waveCovering {
                            Muse.bg0
                            screen(app.pending ?? app.route).safeAreaPadding(insets)
                        }
                    }
                }
                .environment(\.inWave, true)
                .allowsHitTesting(!handedOver)
                .onAppear { app.launchWave() }
                .id(app.waveEpoch)
            }
        }
        .ignoresSafeArea()
        .gesture(EdgeSwipe(began: beginBack, changed: { dragX = max(0, $0) }, ended: endBack))
        .overlay(alignment: .trailing) {
            Button { app.showTuner = true } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 18, height: 46)
                    .background(UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 9, style: .continuous).fill(Color.white.opacity(0.14)))
            }
            .offset(y: 120)
            .opacity(app.waveMounted || !app.heroOut || Self.demo ? 0 : 1)
            .allowsHitTesting(!Self.demo)
        }
        .overlay { if app.splash { SplashView() } }
        .sheet(isPresented: $app.showTuner) {
            TunerPanel()
                .presentationDetents([.medium, .large])
                .presentationBackground(Muse.bg1)
        }
    }

    /// The tuner handle is hidden, so screenshots are clean. `-tuner` brings it back.
    private static let demo = !ProcessInfo.processInfo.arguments.contains("-tuner")

    // MARK: back swipe from the left edge

    @State private var dragX: CGFloat = 0
    @State private var backing: Route?

    private var screenWidth: CGFloat {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 402
    }

    /// The live screen and, during a slide or a back swipe, the one it shares the screen with.
    private var other: Route? { backing ?? app.leaving }
    private var layers: [Route] { other.map { $0 == app.route ? [app.route] : [$0, app.route] } ?? [app.route] }

    private func onTop(_ r: Route) -> Bool {
        guard layers.count > 1 else { return true }
        if backing != nil { return r == app.route }
        return (r == app.route) == app.slideForward
    }

    /// Where the upper screen is.
    private var topX: CGFloat {
        if backing != nil { return dragX }
        guard app.leaving != nil else { return 0 }
        return screenWidth * (app.slideForward ? 1 - app.slide : app.slide)
    }

    /// How far behind the lower screen is: 1 fully covered, 0 in place.
    private func depth(_ r: Route) -> CGFloat { onTop(r) ? 0 : 1 - min(1, topX / screenWidth) }

    private func beginBack() {
        guard !app.waveMounted, app.leaving == nil, let b = app.route.back else { return }
        backing = b
    }

    private func endBack(_ x: CGFloat, _ velocity: CGFloat) {
        guard let b = backing else { return }
        let w = screenWidth
        let commit = x > w * 0.35 || (velocity > 500 && x > 20)
        withAnimation(.spring(response: 0.3, dampingFraction: 1)) {
            dragX = commit ? w : 0
        } completion: {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                if commit { app.route = b }
                dragX = 0
                backing = nil
            }
        }
    }

    @ViewBuilder
    private func screen(_ r: Route) -> some View {
        switch r {
        case .onboarding: OnboardingView()
        case .botLab: BotLabView()
        case .picker: ExpertPickerView()
        case .list: ChatListView()
        case .chat(let id): ChatView(expert: .by(id))
        case .voice(let id): VoiceView(expert: .by(id))
        }
    }
}

/// The system's screen-edge pan, from the left edge, for going back.
private struct EdgeSwipe: UIGestureRecognizerRepresentable {
    var began: () -> Void
    var changed: (CGFloat) -> Void
    var ended: (CGFloat, CGFloat) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIScreenEdgePanGestureRecognizer {
        let g = UIScreenEdgePanGestureRecognizer()
        g.edges = .left
        return g
    }

    func handleUIGestureRecognizerAction(_ g: UIScreenEdgePanGestureRecognizer, context: Context) {
        let x = g.translation(in: g.view).x
        switch g.state {
        case .began: began(); changed(x)
        case .changed: changed(x)
        case .ended: ended(x, g.velocity(in: g.view).x)
        case .cancelled, .failed: ended(0, 0)
        default: break
        }
    }
}
