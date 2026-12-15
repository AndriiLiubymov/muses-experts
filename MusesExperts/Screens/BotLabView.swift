import SwiftUI
import BotAvatarsKit

/// Bot Lab: shape each expert's character (body, colour, face, material,
/// motion) and compare every option live. Changes apply app-wide at once.
struct BotLabView: View {
    @Environment(AppModel.self) private var app
    @Environment(EffectsConfig.self) private var fx
    @State private var expertID = "ava"
    @State private var state: BotAvatarState = .default
    @State private var lineup = false

    private var expert: Expert { .by(expertID) }
    private var design: BotDesign { fx.design(for: expert) }

    private func edit(_ change: (inout BotDesign) -> Void) {
        var d = design
        change(&d)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { fx.designs[expertID] = d }
    }

    var body: some View {
        ZStack {
            MuseBackground(tint: Color(hex: design.hex), glow: 0.28)
            NativeScreen(
                leading: [NavAction(id: "back", system: "chevron.left") { app.go(.list, forward: false) }],
                trailing: [NavAction(id: "lineup", title: lineup ? "Edit" : "Line-up", prominent: lineup) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { lineup.toggle() }
                }]
            ) {
                Text("Bot Lab").font(Muse.display(17, weight: .medium)).foregroundStyle(.white)
            } content: {
                WaveSafeScroll {
                    VStack(alignment: .leading, spacing: 26) {
                        expertStrip
                        hero
                        if lineup { lineupRow } else {
                            section("Body", note: "new = drawn for Muses") { shapeRow }
                            section("Colour") { colourRow }
                            section("Face & ink") { faceRow }
                            section("Material") { lookRow }
                            section("Personality in motion") { motionRow }
                            section("Fine-tune") { fineTune }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
        }
    }

    // MARK: Expert strip

    private var expertStrip: some View {
        HStack(spacing: 0) {
            ForEach(Expert.all) { e in
                let on = e.id == expertID
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { expertID = e.id; lineup = false }
                } label: {
                    VStack(spacing: 6) {
                        ExpertBot(expert: e, size: 40, state: on ? .default : .sleeping, interactive: false)
                            .frame(width: 52, height: 52)
                            .background(Circle().fill(on ? Color(hex: fx.design(for: e).hex).opacity(0.18) : .clear))
                            .overlay(Circle().strokeBorder(on ? Color(hex: fx.design(for: e).hex).opacity(0.7) : .clear, lineWidth: 1.2))
                        Text(e.name).font(Muse.ui(12, weight: on ? .semibold : .regular))
                            .foregroundStyle(on ? .white : Muse.text3)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PressScale())
            }
        }
    }

    // MARK: Hero

    private var hero: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Color(hex: design.hex).opacity(0.16), .clear], center: .center, startRadius: 0, endRadius: 150))
                    .frame(width: 300, height: 300)
                BotAvatarStage {
                    ExpertBot(expert: expert, size: 150, state: state, whirl: state == .default)
                        .id(design.shape)
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
                .frame(width: 220, height: 220)
            }
            .frame(height: 230)
            .frame(maxWidth: .infinity)

            VStack(spacing: 2) {
                Text(expert.name).font(Muse.display(24)).foregroundStyle(.white)
                Text("\(expert.role) · \(design.look.title) · \(design.motion.title)")
                    .font(Muse.ui(13)).foregroundStyle(Muse.text2)
            }

            HStack(spacing: 8) {
                ForEach(BotAvatarState.allCases) { s in
                    pill(s == .default ? "Awake" : s == .working ? "Thinking" : "Resting", on: state == s) {
                        withAnimation { state = s }
                    }
                }
            }
            Text("Tap the bot to make it hop").font(Muse.ui(12)).foregroundStyle(Muse.text3)
        }
    }

    // MARK: Sections

    private func section<C: View>(_ title: String, note: String? = nil, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title.uppercased()).font(Muse.overline).foregroundStyle(Muse.text3)
                Spacer()
                if let note { Text(note).font(Muse.ui(12)).foregroundStyle(Muse.text3) }
            }
            content()
        }
    }

    private var shapeRow: some View {
        HStack(spacing: 10) {
            ForEach(expert.shapeOptions) { t in
                let d = design.with { $0.shape = t }
                optionTile(on: design.shape == t, label: t.rawValue.capitalized, badge: t == expert.shapeOptions.first ? "new" : nil) {
                    ExpertBot(expert: expert, size: 48, interactive: false, preview: d)
                } action: { edit { $0.shape = t } }
            }
        }
    }

    private var colourRow: some View {
        HStack(spacing: 0) {
            ForEach(Expert.swatches, id: \.self) { hex in
                let on = design.hex == hex
                Button { edit { $0.hex = hex } } label: {
                    Circle().fill(Color(hex: hex))
                        .frame(width: 28, height: 28)
                        .padding(4)
                        .overlay(Circle().strokeBorder(on ? .white : .clear, lineWidth: 2))
                }
                .buttonStyle(PressScale())
                .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var faceRow: some View {
        HStack(spacing: 8) {
            ForEach(BotAvatarFace.allCases) { f in
                pill(f == .eyes ? "Eyes" : "Eyes + smile", on: design.face == f) { edit { $0.face = f } }
            }
            Spacer(minLength: 4)
            ForEach(BotInk.allCases) { ink in
                Button { edit { $0.ink = ink } } label: {
                    Circle().fill(ink.swatch).frame(width: 24, height: 24)
                        .overlay(Circle().strokeBorder(Muse.stroke, lineWidth: 1))
                        .padding(3)
                        .overlay(Circle().strokeBorder(design.ink == ink ? Muse.lilac : .clear, lineWidth: 2))
                }
                .buttonStyle(PressScale())
            }
        }
    }

    private var lookRow: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(BotLook.allCases) { look in
                let d = design.with { $0.look = look; $0.material = look.material }
                wideTile(on: design.look == look, title: look.title, note: look.note) {
                    ExpertBot(expert: expert, size: 44, interactive: false, preview: d)
                } action: { edit { $0.look = look; $0.material = look.material } }
            }
        }
    }

    private var motionRow: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(BotMotion.allCases) { m in
                let d = design.with { $0.motion = m }
                wideTile(on: design.motion == m, title: m.title, note: m.note) {
                    ExpertBot(expert: expert, size: 44, interactive: true, preview: d)
                } action: { edit { $0.motion = m } }
            }
        }
    }

    private var fineTune: some View {
        VStack(spacing: 14) {
            Picker("Shading", selection: Binding(get: { design.material.shading }, set: { v in edit { $0.material.shading = v } })) {
                ForEach(BotAvatarShading.allCases) { Text($0.rawValue.capitalized).tag($0) }
            }
            .pickerStyle(.segmented)
            slider("Saturation", \.saturation, 0...2.5)
            slider("Brightness", \.brightness, 0.5...1.6)
            slider("Depth", \.depth, 0...1)
            slider("Highlight", \.highlight, 0...2)
            slider("Rim light", \.rim, 0...1.5)
            slider("Light angle", \.light, 180...360)
            Button {
                edit { $0 = expert.defaultDesign }
            } label: {
                Text("Reset \(expert.name)").font(Muse.ui(14, weight: .medium)).foregroundStyle(Muse.text2)
                    .frame(maxWidth: .infinity).padding(.vertical, 12).glass(14)
            }
            .buttonStyle(PressScale())
        }
        .padding(16)
        .glass(20)
    }

    private func slider(_ title: String, _ kp: WritableKeyPath<BotMaterial, Double>, _ range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(Muse.ui(13)).foregroundStyle(Muse.text2)
                Spacer()
                Text(String(format: "%.2f", design.material[keyPath: kp])).font(Muse.ui(12).monospacedDigit()).foregroundStyle(Muse.text3)
            }
            Slider(value: Binding(get: { design.material[keyPath: kp] }, set: { v in
                var d = design; d.material[keyPath: kp] = v; fx.designs[expertID] = d
            }), in: range)
            .tint(Color(hex: design.hex))
        }
    }

    // MARK: Line-up

    private var lineupRow: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("THE CIRCLE").font(Muse.overline).foregroundStyle(Muse.text3)
            BotAvatarStage {
                VStack(spacing: 18) {
                    HStack(spacing: 0) {
                        ForEach(Expert.all.prefix(3)) { lineupCell($0) }
                    }
                    HStack(spacing: 0) {
                        ForEach(Expert.all.suffix(2)) { lineupCell($0) }
                    }
                }
            }
            Text("Check that the five read as one family: similar weight, distinct silhouettes, readable at 40 pt in the chat list.")
                .font(Muse.ui(13)).foregroundStyle(Muse.text3)
            HStack(spacing: 14) {
                ForEach(Expert.all) { e in
                    ExpertBot(expert: e, size: 40, interactive: false)
                        .frame(width: 52, height: 52)
                        .glass(26)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .transition(.opacity)
    }

    private func lineupCell(_ e: Expert) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { expertID = e.id; lineup = false }
        } label: {
            VStack(spacing: 8) {
                ExpertBot(expert: e, size: 82)
                    .frame(height: 96)
                Text(e.name).font(Muse.display(17)).foregroundStyle(.white)
                Text(e.role).font(Muse.ui(11)).foregroundStyle(Muse.text3)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    // MARK: Building blocks

    private func pill(_ text: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(Muse.ui(13, weight: .medium))
                .foregroundStyle(on ? .black : Muse.text2)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Capsule().fill(on ? Muse.lilac : Muse.surface))
                .overlay(Capsule().strokeBorder(on ? .clear : Muse.stroke, lineWidth: 0.7))
        }
        .buttonStyle(PressScale())
    }

    private func optionTile<C: View>(on: Bool, label: String, badge: String? = nil, @ViewBuilder _ content: () -> C, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                content().frame(height: 56)
                Text(label).font(Muse.ui(12, weight: on ? .semibold : .regular)).foregroundStyle(on ? .white : Muse.text2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .glass(18, fill: on ? Muse.surfaceHi : Muse.surface)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(on ? Color(hex: design.hex) : .clear, lineWidth: 1.5))
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(badge).font(.system(size: 9, weight: .bold)).foregroundStyle(.black)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Capsule().fill(Muse.lilac))
                        .padding(6)
                }
            }
        }
        .buttonStyle(PressScale())
    }

    private func wideTile<C: View>(on: Bool, title: String, note: String, @ViewBuilder _ content: () -> C, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                content().frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Muse.ui(14, weight: .semibold)).foregroundStyle(.white)
                    Text(note).font(Muse.ui(11)).foregroundStyle(Muse.text3).lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .glass(18, fill: on ? Muse.surfaceHi : Muse.surface)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(on ? Color(hex: design.hex) : .clear, lineWidth: 1.5))
        }
        .buttonStyle(PressScale())
    }
}
