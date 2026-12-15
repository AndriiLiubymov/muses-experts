import SwiftUI
import BotAvatarsKit
import BorderBeamKit
import ThinkingOrbsKit

struct ChatView: View {
    var expert: Expert
    @Environment(AppModel.self) private var app
    @Environment(ChatStore.self) private var store
    @Environment(EffectsConfig.self) private var fx
    @Environment(\.inWave) private var inWave
    @State private var draft = ""
    @FocusState private var focused: Bool
    @State private var showProfile = false
    @State private var dragStart: CGFloat?
    @State private var offsetNow: CGFloat = 0

    private var convo: Conversation { store.conversation(expert.id) }

    var body: some View {
        ZStack {
            MuseBackground(tint: expert.color, glow: 0.22)
            NativeScreen(
                leading: [NavAction(id: "back", system: "chevron.left") { app.go(.list, forward: false) }],
                trailing: [NavAction(id: "call", system: "waveform", tint: expert.color,
                                     effect: .breathe, waveKey: "chat.call") {
                    app.go(.voice(expert.id), wave: .center, from: "chat.call")
                }]
            ) {
                Button { showProfile = true } label: { titleView }
                    .buttonStyle(.plain)
                    .accessibilityHint("Shows \(expert.name)'s profile")
            } content: {
                VStack(spacing: 0) {
                    messages
                    composer
                }
            }
        }
        .expertProfile(expert, isPresented: $showProfile)
    }

    // MARK: header

    private var titleView: some View {
        ExpertTitle(expert: expert, indicator: convo.thinking ? .thinking : .online) {
            Text(convo.thinking ? "thinking" : expert.role)
                .contentTransition(.opacity)
        }
    }

    // MARK: messages

    private var messageColumn: some View {
        VStack(spacing: 14) {
            VStack(spacing: 10) {
                ExpertBot(expert: expert, size: 76)
                Text(expert.about)
                    .font(Muse.ui(13))
                    .foregroundStyle(Muse.text3)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                Text("TODAY").font(.system(size: 10, weight: .semibold)).tracking(1.2).foregroundStyle(Muse.text3).padding(.top, 8)
            }
            .padding(.top, 20)

            ForEach(convo.messages) { m in
                Bubble(message: m, expert: expert).id(m.id)
                    .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
            }
            if convo.thinking {
                ThinkingBubble(expert: expert).id("thinking")
                    .transition(.scale(scale: 0.6, anchor: .bottomLeading).combined(with: .opacity))
            }
            Color.clear.frame(height: 4).id("bottom")
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private var messages: some View {
        if inWave {
            GeometryReader { geo in
                messageColumn
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
                    .clipped()
            }
        } else {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) { messageColumn }
                    .defaultScrollAnchor(.bottom)
                    .scrollDismissesKeyboard(.interactively)
                    // Any pull down through the messages puts the keyboard away,
                    // not only a drag that reaches the keyboard itself.
                    .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, new in
                        offsetNow = new
                        if focused, let start = dragStart, new < start - 12 { focused = false }
                    }
                    .onScrollPhaseChange { _, phase in dragStart = phase == .interacting ? offsetNow : nil }
                    // A tap on the conversation also closes it.
                    .simultaneousGesture(TapGesture().onEnded { focused = false })
                    .onChange(of: convo.messages.last?.text) { _, _ in proxy.scrollTo("bottom", anchor: .bottom) }
                    .onChange(of: convo.thinking) { _, _ in withAnimation { proxy.scrollTo("bottom", anchor: .bottom) } }
            }
        }
    }

    // MARK: composer

    private var composer: some View {
        VStack(spacing: 10) {
            if convo.messages.count < 5 && !convo.thinking {
                suggestions
            }
            HStack(alignment: .bottom, spacing: 10) {
                HStack {
                    if inWave {
                        Text(draft.isEmpty ? "Message \(expert.name)…" : draft)
                            .font(Muse.ui(16))
                            .foregroundStyle(draft.isEmpty ? Muse.text3 : .white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        TextField("", text: $draft, prompt: Text("Message \(expert.name)…").foregroundStyle(Muse.text3), axis: .vertical)
                            .font(Muse.ui(16))
                            .foregroundStyle(.white)
                            .tint(expert.color)
                            .lineLimit(1...5)
                            .focused($focused)
                            // From the call's keyboard button: arrive ready to type.
                            .task {
                                guard app.focusComposer else { return }
                                app.focusComposer = false
                                try? await Task.sleep(for: .milliseconds(300))
                                focused = true
                            }
                            .submitLabel(.send)
                            .onSubmit(send)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(hex: 0x1C1527)))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Muse.stroke, lineWidth: 0.7))
                .borderBeam(.sm, colorVariant: fx.beam(for: expert), theme: .dark, duration: fx.beamDuration,
                            active: fx.beamOnComposer && (focused || !draft.isEmpty),
                            borderRadius: 24, hueRange: fx.beamHueRange, strength: fx.beamStrength)

                Group {
                    if draft.trimmingCharacters(in: .whitespaces).isEmpty {
                        GlassIconButton(system: "mic.fill", size: 48, symbolColor: expert.color, effect: .bounce) {
                            app.go(.voice(expert.id), wave: .center, from: "chat.mic")
                        }
                        .waveSource("chat.mic", in: app)
                    } else {
                        GlassIconButton(system: "arrow.up", size: 48, tint: expert.color, symbolColor: Muse.bg0, effect: .bounceUp, action: send)
                    }
                }
                .transition(.scale.combined(with: .opacity))
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: draft.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    private var suggestions: some View {
        // Edge to edge: the row cancels the composer's 16 pt side padding and
        // insets only its content, so chips scroll out under the screen edges.
        Group {
            if inWave {
                // Flat stand-in while the wave runs: same layout, chips never squeeze.
                // The row is drawn in an overlay, so its natural (wider) width
                // never pushes the composer, and the screen, past the edge.
                Text("Ag").font(Muse.ui(13, weight: .medium)).padding(.vertical, 8)
                    .hidden()
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .leading) {
                        HStack(spacing: 8) { chips }.padding(.leading, 16)
                    }
                    .clipped()
            } else {
                ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 8) { chips } }
                    .contentMargins(.horizontal, 16, for: .scrollContent)
            }
        }
        .padding(.horizontal, -16)
    }

    private var chips: some View {
        ForEach(expert.prompts, id: \.self) { p in
            Text(p)
                .font(Muse.ui(13, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Capsule().fill(expert.color.opacity(0.12)))
                .overlay(Capsule().strokeBorder(expert.color.opacity(0.35), lineWidth: 0.7))
                .onTapGesture { store.send(p, to: expert, typingSpeed: fx.typingSpeed) }
        }
    }

    private func send() {
        let t = draft
        draft = ""
        store.send(t, to: expert, typingSpeed: fx.typingSpeed)
    }
}

// MARK: - bubbles

private struct Bubble: View {
    var message: Message
    var expert: Expert
    @Environment(EffectsConfig.self) private var fx

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if message.role == .user {
                Spacer(minLength: 60)
                Text(message.text)
                    .font(Muse.ui(16))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(
                        UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 20, bottomTrailingRadius: 6, topTrailingRadius: 20, style: .continuous)
                            .fill(LinearGradient(colors: [Muse.lilacDeep, Color(hex: 0x6A4AD8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    )
            } else {
                Text(message.text.isEmpty ? " " : message.text)
                    .font(Muse.ui(16))
                    .foregroundStyle(.white.opacity(0.94))
                    .lineSpacing(3)
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: 0x1E1629)))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Muse.stroke, lineWidth: 0.6))
                    .borderBeam(.line, colorVariant: fx.beam(for: expert), theme: .dark, duration: fx.beamDuration,
                                active: fx.beamOnStreaming && message.streaming,
                                borderRadius: 20, hueRange: fx.beamHueRange, strength: fx.beamStrength)
                Spacer(minLength: 40)
            }
        }
    }
}

/// The bot is typing: the same bubble as its messages, three dots in its colour.
private struct ThinkingBubble: View {
    var expert: Expert

    var body: some View {
        HStack {
            TimelineView(.animation) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        // A soft wave: each dot rises and brightens a beat after the last.
                        let phase = (t / 1.2 - Double(i) * 0.15).truncatingRemainder(dividingBy: 1)
                        let k = max(0, sin(phase * .pi * 2 / 0.6)) * (phase < 0.3 ? 1 : 0)
                        Circle()
                            .fill(expert.color)
                            .frame(width: 8, height: 8)
                            .opacity(0.35 + 0.65 * k)
                            .offset(y: -4 * k)
                    }
                }
            }
            .frame(height: 21)
            .padding(.horizontal, 16).padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: 0x1E1629)))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Muse.stroke, lineWidth: 0.6))
            .accessibilityLabel("\(expert.name) is typing")
            Spacer()
        }
    }
}

private struct Shimmer: ViewModifier {
    func body(content: Content) -> some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let x = (t.truncatingRemainder(dividingBy: 1.6)) / 1.6
            content.mask(
                LinearGradient(stops: [
                    .init(color: .white.opacity(0.45), location: 0),
                    .init(color: .white, location: max(0, min(1, x))),
                    .init(color: .white.opacity(0.45), location: min(1, x + 0.25)),
                ], startPoint: .leading, endPoint: .trailing)
            )
        }
    }
}

extension View {
    func shimmer() -> some View { modifier(Shimmer()) }
}
