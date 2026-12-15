import SwiftUI
import BotAvatarsKit
import BorderBeamKit
import MetalFxKit

struct ExpertPickerView: View {
    @Environment(AppModel.self) private var app
    @Environment(EffectsConfig.self) private var fx
    @Environment(\.dismiss) private var dismiss
    /// Opened from "+" on Your experts: full screen, with Close and Done.
    var isSheet = false

    /// The expert picked on onboarding's first page leads the list.
    private var ordered: [Expert] {
        let hero = Expert.all.filter { $0.id == app.heroID }
        return hero + Expert.all.filter { $0.id != app.heroID }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            MuseBackground()

            WaveSafeScroll {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 12) {
                        // Large Title 36, in the button row (y 62), like Your experts.
                        SerifTitle(lead: "Grow your ", accent: "circle", size: 36)
                        Text("Add anyone else you want close — each one texts and talks, and you can change this anytime.")
                            .font(Muse.ui(15))
                            .foregroundStyle(Muse.text2)
                            .lineSpacing(3)
                    }
                    .padding(.top, isSheet ? 22 : 0)
                    .padding(.bottom, 24)

                    BotAvatarStage {
                        VStack(spacing: 12) {
                            ForEach(ordered) { e in
                                ExpertCard(expert: e, selected: app.selected.contains(e.id)) {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                        if app.selected.contains(e.id) { app.selected.remove(e.id) } else { app.selected.insert(e.id) }
                                    }
                                }
                            }
                        }
                    }
                    Color.clear.frame(height: 130)
                }
                .padding(.horizontal, 20)
            }

            LinearGradient(colors: [Muse.bg0.opacity(0), Muse.bg0], startPoint: .top, endPoint: .bottom)
                .frame(height: 150)
                .allowsHitTesting(false)
                .ignoresSafeArea(edges: .bottom)

            MetalFx(variant: .button, preset: fx.metalPreset, strength: fx.metalStrength, cornerRadius: 30,
                    fill: Color(hex: 0x1B1328)) {
                HStack(spacing: 8) {
                    Text(ctaTitle)
                        .font(Muse.ui(17, weight: .semibold))
                }
                .foregroundStyle(.white.opacity(app.selected.isEmpty ? 0.4 : 1))
                .frame(maxWidth: .infinity)
                .frame(height: 60)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                guard !app.selected.isEmpty else { return }
                if isSheet { dismiss() } else { app.go(.list, wave: .vertical, from: "picker.cta") }
            }
            .waveSource("picker.cta", in: app)
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        .overlay(alignment: .topTrailing) {
            if isSheet {
                GlassIconButton(system: "chevron.down", size: 44) { dismiss() }
                    .padding(.trailing, Muse.barMargin)
                    .padding(.top, 18)
            }
        }
        // The onboarding hero always arrives selected.
        .onAppear { if !isSheet { app.selected.insert(app.heroID) } }
    }

    private var ctaTitle: String {
        if app.selected.isEmpty { return "Pick at least one" }
        if isSheet { return "Done" }
        return "Continue with \(app.selected.count) expert\(app.selected.count == 1 ? "" : "s")"
    }
}

private struct ExpertCard: View {
    var expert: Expert
    var selected: Bool
    var toggle: () -> Void
    @Environment(EffectsConfig.self) private var fx
    @State private var waking = false

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [expert.color.opacity(selected ? 0.22 : 0.08), .clear], center: .center, startRadius: 0, endRadius: 52))
                    .frame(width: 104, height: 104)
                ExpertBot(expert: expert, size: 68, state: waking ? .working : (selected ? .default : .sleeping), whirl: selected, interactive: false)
            }
            .frame(width: 78, height: 78)

            VStack(alignment: .leading, spacing: 5) {
                Text(expert.name).font(Muse.display(22, weight: .medium)).foregroundStyle(.white)
                Text(expert.tagline)
                    .font(Muse.ui(14))
                    .foregroundStyle(Muse.text2)
                    .fixedSize(horizontal: false, vertical: true)
                // Coaching type as a tag in the expert's colour.
                Text(expert.role.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(expert.color)
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Capsule().fill(expert.color.opacity(0.16)))
                    .padding(.top, 4)
            }
            Spacer(minLength: 0)
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 24, weight: .regular))
                .foregroundStyle(selected ? AnyShapeStyle(expert.color) : AnyShapeStyle(Color.white.opacity(0.3)))
                .contentTransition(.symbolEffect(.replace.magic(fallback: .downUp.byLayer)))
                .symbolEffect(.bounce, value: selected)
                .sensoryFeedback(.selection, trigger: selected)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(selected ? Color(hex: 0x1F1630) : Color(hex: 0x15101E)))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Muse.stroke, lineWidth: 0.7))
        .borderBeam(.md, colorVariant: fx.beam(for: expert), theme: .dark, duration: fx.beamDuration, active: selected,
                    borderRadius: 26, hueRange: fx.beamHueRange, strength: fx.beamStrength)
        .contentShape(Rectangle())
        .onTapGesture {
            let wasSelected = selected
            toggle()
            guard !wasSelected else { return }
            waking = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { waking = false }
        }
    }
}

private struct TinyLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.font(.system(size: 9, weight: .semibold))
            configuration.title.font(.system(size: 11, weight: .medium))
        }
        .foregroundStyle(Muse.text3)
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Capsule().fill(Color.white.opacity(0.06)))
    }
}
