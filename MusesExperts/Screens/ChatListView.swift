import SwiftUI
import BotAvatarsKit
import ThinkingOrbsKit

struct ChatListView: View {
    @Environment(AppModel.self) private var app
    @Environment(ChatStore.self) private var store
    @Environment(EffectsConfig.self) private var fx
    @State private var showAdd = false
    @State private var voiceTaps = 0
    @State private var stripTaps: [String: Int] = [:]

    private var experts: [Expert] {
        let list = app.selectedExperts.isEmpty ? Expert.all : app.selectedExperts
        return list.sorted { store.conversation($0.id).lastActive > store.conversation($1.id).lastActive }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            MuseBackground(glow: 0.26)

            // Title and "+" share the button row (y 62); "+" opens Grow your circle full screen.
            NativeScreen(trailing: [NavAction(id: "add", system: "plus", effect: .rotate) { showAdd = true }],
                         largeTitle: AnyView(SerifTitle(lead: "Your ", accent: "experts", size: 36))) {
            WaveSafeScroll {
                BotAvatarStage {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Talk now")
                            .textCase(.uppercase)
                            .font(Muse.ui(14, weight: .semibold))
                            .tracking(0.6)
                            .foregroundStyle(Muse.text3)
                            .padding(.top, 14)
                            .padding(.bottom, 10)
                        strip
                        Text("Conversations")
                            .textCase(.uppercase)
                            .font(Muse.ui(14, weight: .semibold))
                            .tracking(0.6)
                            .foregroundStyle(Muse.text3)
                            .padding(.top, 28)
                            .padding(.bottom, 8)
                        VStack(spacing: 4) {
                            ForEach(experts) { e in
                                ConversationRow(expert: e, convo: store.conversation(e.id))
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        store.markRead(e.id)
                                        app.go(.chat(e.id))
                                    }
                            }
                        }
                        Color.clear.frame(height: 120)
                    }
                    .padding(.horizontal, 20)
                }
            }
            }

            voiceBar
        }
        // A full-height sheet, so a swipe down closes it as well as the button.
        .sheet(isPresented: $showAdd) {
            ExpertPickerView(isSheet: true)
                .presentationDetents([.large])
                .presentationBackground(Muse.bg0)
        }
    }

    private var strip: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(experts) { e in
                VStack(spacing: 8) {
                    ZStack {
                        Circle().fill(Color(hex: 0x1A1324))
                        Circle().strokeBorder(
                            AngularGradient(colors: [e.color, e.color.opacity(0.2), e.color], center: .center),
                            lineWidth: store.conversation(e.id).unread > 0 ? 2 : 0.7
                        )
                        ExpertBot(expert: e, size: 44, state: store.conversation(e.id).resting ? .sleeping : .default, interactive: false, paused: true)
                    }
                    .frame(width: 62, height: 62)
                    // Voice badge: this row starts a call, the list below opens chats.
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "waveform")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Muse.bg0)
                            .tapSymbolEffect(.bounce, trigger: stripTaps[e.id, default: 0])
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(e.color))
                            .overlay(Circle().strokeBorder(Muse.bg0, lineWidth: 2))
                            .offset(x: 2, y: 2)
                    }
                    .waveSource("strip.\(e.id)", in: app)
                    Text(e.name).font(Muse.ui(12, weight: .medium)).foregroundStyle(Muse.text2)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    stripTaps[e.id, default: 0] += 1
                    app.go(.voice(e.id), wave: .center, from: "strip.\(e.id)")
                }
                .sensoryFeedback(.impact(weight: .medium), trigger: stripTaps[e.id, default: 0])
            }
        }
    }

    private var voiceBar: some View {
        let e = experts.first ?? .ava
        return HStack(spacing: 12) {
            ExpertBot(expert: e, size: 30, interactive: false)
            VStack(alignment: .leading, spacing: 2) {
                Text("Talk to \(e.name)").font(Muse.ui(15, weight: .semibold)).foregroundStyle(.white)
                Text("Voice session · \(e.role)").font(Muse.ui(12)).foregroundStyle(Muse.text3)
            }
            Spacer()
            // Call: just the animated glyph in the expert's colour, no disc.
            Image(systemName: "waveform")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(e.color)
                .symbolEffect(.variableColor.iterative.dimInactiveLayers, options: .repeat(.continuous))
                .tapSymbolEffect(.bounce, trigger: voiceTaps)
                .frame(width: 40, height: 40)
        }
        .padding(.leading, 14).padding(.trailing, 8)
        .frame(height: 60)
        .background(Capsule().fill(Color(hex: 0x1D1528)))
        .overlay(Capsule().strokeBorder(Muse.stroke, lineWidth: 0.7))
        .waveSource("list.voice", in: app)
        .contentShape(Capsule())
        .onTapGesture { voiceTaps += 1; app.go(.voice(e.id), wave: .center, from: "list.voice") }
        .sensoryFeedback(.impact(weight: .medium), trigger: voiceTaps)
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
    }
}

private struct ConversationRow: View {
    var expert: Expert
    var convo: Conversation
    @Environment(EffectsConfig.self) private var fx

    var body: some View {
        HStack(spacing: 14) {
            ExpertBot(expert: expert, size: 50, state: convo.thinking ? .working : (convo.resting ? .sleeping : .default), interactive: false)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(expert.name).font(Muse.ui(16, weight: .semibold)).foregroundStyle(.white)
                    Text(expert.role.uppercased())
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(0.7)
                        .foregroundStyle(expert.color)
                        .lineLimit(1)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Capsule().fill(expert.color.opacity(0.16)))
                    Spacer(minLength: 6)
                    Text(convo.lastActive, format: .dateTime.hour().minute())
                        .font(Muse.ui(12)).foregroundStyle(convo.unread > 0 ? expert.color : Muse.text3)
                }
                HStack(alignment: .top) {
                    if convo.thinking {
                        HStack(spacing: 6) {
                            ThinkingOrb(state: fx.orb(for: expert), size: .px20, theme: .dark, speed: fx.orbSpeed)
                            Text("\(expert.name) is thinking…").font(Muse.ui(14)).foregroundStyle(expert.color)
                        }
                    } else {
                        Text(lastLine)
                            .font(Muse.ui(14))
                            .foregroundStyle(Muse.text2)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 8)
                    if convo.unread > 0 {
                        Text("\(convo.unread)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Muse.bg0)
                            .frame(minWidth: 20, minHeight: 20)
                            .background(Circle().fill(expert.color))
                    }
                }
            }
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(Muse.stroke).frame(height: 0.5).padding(.leading, 70) }
    }

    private var lastLine: String {
        guard let m = convo.messages.last else { return "" }
        return (m.role == .user ? "You: " : "") + m.text
    }
}
