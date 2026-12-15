import SwiftUI
import BotAvatarsKit
import BorderBeamKit
import ThinkingOrbsKit
import MetalFxKit

/// Live tuning for every effect. Open it with the slider button on the right edge.
struct TunerPanel: View {
    @Environment(EffectsConfig.self) private var fx
    @Environment(AppModel.self) private var app
    @State private var copied = false

    var body: some View {
        @Bindable var fx = fx
        NavigationStack {
            Form {
                Section("Bots") {
                    Button {
                        app.showTuner = false
                        app.go(.botLab)
                    } label: {
                        Label("Open Bot Lab: shape, look, motion per expert", systemImage: "face.smiling")
                    }
                    Knob("Motion speed", value: $fx.botSpeed, in: 0.2...2.5)
                    Knob("Whirl (selected)", value: $fx.botWhirlSelected, in: 0...2)
                }

                Section("Border beam") {
                    Toggle("Palette per expert", isOn: $fx.beamFollowExpert)
                    if !fx.beamFollowExpert {
                        Picker("Palette", selection: $fx.beamVariant) {
                            ForEach(BeamColorVariant.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                    }
                    Knob("Strength", value: $fx.beamStrength, in: 0...1.5)
                    Knob("Duration, s", value: $fx.beamDuration, in: 0.8...8)
                    Knob("Hue range", value: $fx.beamHueRange, in: 0...180)
                    Toggle("On composer focus", isOn: $fx.beamOnComposer)
                    Toggle("On streaming reply", isOn: $fx.beamOnStreaming)
                }

                Section("Thinking orb") {
                    Toggle("State per expert", isOn: $fx.orbFollowExpert)
                    if !fx.orbFollowExpert {
                        Picker("State", selection: $fx.orbState) {
                            ForEach(OrbState.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                    }
                    Knob("Speed", value: $fx.orbSpeed, in: 0.2...3)
                    Knob("Reply typing speed", value: $fx.typingSpeed, in: 0.3...3)
                }

                Section("Voice glow · user") {
                    Toggle("Palette per expert", isOn: $fx.glowFollowExpert)
                    if !fx.glowFollowExpert {
                        Picker("Palette", selection: $fx.glowVariant) {
                            ForEach(GlowVariants.all, id: \.self) { Text($0).tag($0) }
                        }
                    }
                    Knob("Sensitivity", value: $fx.glowSensitivity, in: 0.5...6)
                    Knob("Strength", value: $fx.glowStrength, in: 0...2)
                    Knob("Reach ×", value: $fx.glowReach, in: 0.3...2)
                }

                Section("Voice ring · expert") {
                    Toggle("Mono tube", isOn: $fx.ringMono)
                    Toggle("Hue per expert", isOn: $fx.ringFollowExpertHue)
                    Knob("Sensitivity", value: $fx.ringSensitivity, in: 0.2...2)
                    Knob("Speed", value: $fx.ringSpeed, in: 0.2...2.5)
                    Knob("Dots", value: $fx.ringDots, in: 0.3...2)
                    Knob("Saturation", value: $fx.ringSaturation, in: 0...3)
                    Knob("Simulated voice", value: $fx.voiceIntensity, in: 0...1.5)
                }

                Section("Distortion waves") {
                    Toggle("Wave transitions", isOn: $fx.wavesEnabled)
                    Picker("Palette", selection: $fx.wavePalette) {
                        ForEach(WavePaletteChoice.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Knob("Travel, s", value: $fx.waveTravel, in: 0.8...4)
                    Knob("Amplitude", value: $fx.waveAmplitude, in: 0...80)
                    Knob("Blur", value: $fx.waveBlur, in: 0...40)
                    Knob("Sparks", value: $fx.waveParticles, in: 0...160)
                }

                Section("Metal CTA") {
                    Picker("Preset", selection: $fx.metalPreset) {
                        ForEach(MetalPreset.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Knob("Strength", value: $fx.metalStrength, in: 0...1.5)
                }

                Section("Jump to") {
                    HStack {
                        jump("Onboarding", .onboarding)
                        jump("Picker", .picker)
                        jump("List", .list)
                    }
                    HStack {
                        jump("Chat · Ava", .chat("ava"))
                        jump("Voice · Lumi", .voice("lumi"))
                        jump("Bot Lab", .botLab)
                    }
                }

                Section {
                    Button(copied ? "Copied ✓" : "Copy settings as Swift") {
                        UIPasteboard.general.string = fx.swiftSnippet()
                        copied = true
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Effects tuner")
            .navigationBarTitleDisplayMode(.inline)
        }
        .tint(Muse.lilac)
    }

    private func jump(_ title: String, _ r: Route) -> some View {
        Button(title) {
            app.showTuner = false
            app.go(r)
        }
        .buttonStyle(.bordered)
        .font(.caption)
    }
}

private struct Knob: View {
    var title: String
    @Binding var value: Double
    var range: ClosedRange<Double>

    init(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>) {
        self.title = title; self._value = value; self.range = range
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(.subheadline)
                Spacer()
                Text(String(format: "%.2f", value)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            Slider(value: $value, in: range)
        }
    }
}
