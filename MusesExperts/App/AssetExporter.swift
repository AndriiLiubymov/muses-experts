import SwiftUI
import UIKit
import BotAvatarsKit
import ThinkingOrbsKit
import BorderBeamKit
import MetalFxKit

// Design hand-off: `-export` renders every raster element (bots, rings,
// glows, beams, orbs, the Metal CTA) alone on a clear background, live in the
// window so animations and shaders run, and snapshots each into a PNG with a
// real alpha channel: Documents/export/<name>.png at 3x.

struct ExportItem {
    var name: String
    var size: CGSize
    var settle: Double = 1.2
    var view: AnyView
}

@MainActor
enum AssetExporter {
    static var enabled: Bool { ProcessInfo.processInfo.arguments.contains("-export") }

    static func items(fx: EffectsConfig) -> [ExportItem] {
        var out: [ExportItem] = []
        let states: [(String, BotAvatarState)] = [("idle", .default), ("working", .working), ("sleeping", .sleeping)]
        // Bots: 150 pt body in a 210 pt box (room for the rise and the shadow).
        for e in Expert.all {
            for (label, st) in states {
                out.append(ExportItem(name: "bot_\(e.id)_\(label)", size: CGSize(width: 210, height: 210), settle: 0.6, view: AnyView(
                    ExpertBot(expert: e, size: 150, state: st, interactive: false, paused: true)
                        .frame(width: 210, height: 210)
                )))
            }
        }
        // The splash's burst: little Muses and lines from real conversations.
        // Saved into Assets.xcassets/Splash, so the splash has nothing to bake at launch.
        let minis: [(BotAvatarType, UInt32, BotAvatarFace)] = [
            (.heart, 0xFF7FB0, .mouth), (.flower, 0xC4A9FF, .eyes), (.sparkle, 0xFFD37A, .eyes), (.bubble, 0x9FC3FF, .mouth),
            (.cloud, 0xFFB08A, .mouth), (.duo, 0x8FE3C0, .eyes), (.star, 0xFFD37A, .mouth), (.drop, 0xFF8A7A, .eyes),
            (.egg, 0xF4EEFF, .mouth), (.clover, 0x8FE3C0, .mouth),
        ]
        for (shape, hex, face) in minis {
            let look = BotDesign(shape: shape, hex: hex, face: face, look: .candy, motion: .warm)
            out.append(ExportItem(name: "splash_\(shape.rawValue)", size: CGSize(width: 140, height: 140), settle: 0.8, view: AnyView(
                ExpertBot(expert: .ava, size: 100, interactive: false, paused: true, preview: look).frame(width: 140, height: 140)
            )))
        }
        let notes: [(String, String, UInt32, UInt32, Color)] = [
            ("miss", "i miss you", 0x8F6CF5, 0x6B4BD6, .white), ("talk", "we need to talk", 0xF4EEFF, 0xD9CCFF, Color(hex: 0x2B1745)),
            ("night", "good night ♥\u{FE0E}", 0xFF8FBB, 0xE85C95, .white), ("sorry", "sorry, love", 0xF4EEFF, 0xD9CCFF, Color(hex: 0x2B1745)),
            ("date", "date night?", 0xFFDF9C, 0xF5B94E, Color(hex: 0x3A2408)),
        ]
        for (key, text, a, b, ink) in notes {
            out.append(ExportItem(name: "splash_note_\(key)", size: CGSize(width: 180, height: 60), settle: 0.3, view: AnyView(
                Text(text).font(Muse.ui(18, weight: .semibold)).foregroundStyle(ink)
                    .padding(.horizontal, 16).frame(height: 42)
                    .background(UnevenRoundedRectangle(topLeadingRadius: 21, bottomLeadingRadius: 21, bottomTrailingRadius: 7, topTrailingRadius: 21, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: a), Color(hex: b)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .frame(width: 180, height: 60)
            )))
        }
        // The splash's shader scene at rest, halfway and just before the pop,
        // without the wordmark and the status bar (both are layers in Figma).
        for (n, p) in [("start", CGFloat(0)), ("rise", 0.55), ("top", 1)] {
            out.append(ExportItem(name: "splash_scene_\(n)", size: CGSize(width: 402, height: 874), settle: 0.8, view: AnyView(SplashStill(p: p))))
        }
        // Voice rings: onboarding (341, speaking) and the call (310, each phase).
        for e in Expert.all {
            out.append(ExportItem(name: "ring_\(e.id)_speaking_341", size: CGSize(width: 341, height: 341), settle: 1.6, view: AnyView(
                ExpertRing(expert: e, phase: .speaking, size: 341).frame(width: 341, height: 341)
            )))
            for (label, ph) in [("speaking", RingPhase.speaking), ("listening", .listening), ("thinking", .thinking), ("idle", .idle)] {
                out.append(ExportItem(name: "ring_\(e.id)_\(label)_310", size: CGSize(width: 310, height: 310), settle: 1.6, view: AnyView(
                    ExpertRing(expert: e, phase: ph, size: 310).frame(width: 310, height: 310)
                )))
            }
        }
        // Thinking orbs.
        for e in Expert.all {
            out.append(ExportItem(name: "orb20_\(e.id)", size: CGSize(width: 20, height: 20), settle: 0.8, view: AnyView(
                ThinkingOrb(state: fx.orb(for: e), size: .px20, theme: .dark, speed: fx.orbSpeed).frame(width: 20, height: 20)
            )))
            out.append(ExportItem(name: "orb36_\(e.id)", size: CGSize(width: 36, height: 36), settle: 0.8, view: AnyView(
                ThinkingOrb(state: fx.orb(for: e), size: .px64, theme: .dark, speed: fx.orbSpeed, displaySize: 36).frame(width: 36, height: 36)
            )))
        }
        // Glow around the onboarding transcript box (354 x 128) with margin.
        for e in Expert.all {
            out.append(ExportItem(name: "glowpill_\(e.id)", size: CGSize(width: 434, height: 208), settle: 1.6, view: AnyView(
                UserVoiceGlow(expert: e, type: .pill, active: true, cornerRadius: 28, seed: 7) {
                    Color.clear.frame(width: 354, height: 128)
                }
                .frame(width: 434, height: 208)
            )))
        }
        // Full-screen listening glow of the call screen.
        for e in Expert.all {
            out.append(ExportItem(name: "glowcall_\(e.id)", size: CGSize(width: 402, height: 874), settle: 1.6, view: AnyView(
                UserVoiceGlow(expert: e, type: .mobile, active: true, cornerRadius: 62, seed: 11) {
                    Color.clear.frame(width: 402, height: 874)
                }
                .frame(width: 402, height: 874)
            )))
        }
        // Border beams, on an outline only (the shape itself is drawn in Figma).
        for (n, w, h, r, size, e) in Self.beams {
            out.append(ExportItem(name: n, size: CGSize(width: w + 40, height: h + 40), settle: 1.4, view: AnyView(
                RoundedRectangle(cornerRadius: r, style: .continuous).fill(Color.clear)
                    .frame(width: w, height: h)
                    .borderBeam(size, colorVariant: fx.beam(for: e), theme: .dark, duration: fx.beamDuration, active: true,
                                borderRadius: r, hueRange: fx.beamHueRange, strength: fx.beamStrength)
                    .frame(width: w + 40, height: h + 40)
            )))
        }
        // The Metal CTA (354 x 60) with its fill; the label is text in Figma.
        out.append(ExportItem(name: "cta_metal", size: CGSize(width: 394, height: 100), settle: 1.6, view: AnyView(
            MetalFx(variant: .button, preset: fx.metalPreset, strength: fx.metalStrength, cornerRadius: 30, fill: Color(hex: 0x1B1328)) {
                Color.clear.frame(maxWidth: .infinity).frame(height: 60)
            }
            .frame(width: 354, height: 60)
            .frame(width: 394, height: 100)
        )))
        return out
    }

    /// name, width, height, radius, beam size, expert colours.
    static var beams: [(String, CGFloat, CGFloat, CGFloat, BeamSize, Expert)] {
        var b: [(String, CGFloat, CGFloat, CGFloat, BeamSize, Expert)] = []
        for e in Expert.all { b.append(("beam_card_\(e.id)", 362, 127, 26, .md, e)) }
        b.append(("beam_reply_lumi", 258, 147, 20, .md, .lumi))
        for e in Expert.all { b.append(("beam_composer_\(e.id)", 290, 48, 24, .sm, e)) }
        for e in Expert.all { b.append(("beam_streaming_\(e.id)", 300, 96, 20, .line, e)) }
        return b
    }

    static func run(fx: EffectsConfig) async {
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else { return }
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("export")
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let only = ProcessInfo.processInfo.arguments.firstIndex(of: "-exportOnly").flatMap {
            ProcessInfo.processInfo.arguments.indices.contains($0 + 1) ? ProcessInfo.processInfo.arguments[$0 + 1] : nil
        }
        for item in items(fx: fx) where only == nil || item.name.hasPrefix(only!) {
            let host = UIHostingController(rootView: item.view.environment(fx).preferredColorScheme(.dark))
            host.view.backgroundColor = .clear
            host.view.frame = CGRect(origin: .zero, size: item.size)
            host.safeAreaRegions = []
            window.addSubview(host.view)
            try? await Task.sleep(for: .seconds(item.settle))
            let format = UIGraphicsImageRendererFormat()
            format.scale = 3
            format.opaque = false
            let img = UIGraphicsImageRenderer(size: item.size, format: format).image { _ in
                host.view.drawHierarchy(in: CGRect(origin: .zero, size: item.size), afterScreenUpdates: true)
            }
            try? img.pngData()?.write(to: dir.appendingPathComponent(item.name + ".png"))
            host.view.removeFromSuperview()
        }
        // SF Symbols at the sizes and weights the screens use, white on clear
        // (Figma uses each as a mask over a recolourable fill).
        let icons: [(String, CGFloat, UIImage.SymbolWeight)] = [
            ("waveform", 17, .semibold), ("waveform", 10, .bold), ("waveform", 16, .bold),
            ("hand.thumbsup.fill", 14, .semibold), ("checkmark.circle.fill", 24, .regular), ("circle", 24, .regular),
            ("mic.fill", 19.2, .semibold), ("arrow.up", 19.2, .semibold), ("chevron.left", 17, .semibold),
            ("chevron.down", 17, .semibold), ("plus", 17, .semibold), ("plus.circle.dashed", 54, .ultraLight),
            ("mic.fill", 24.8, .semibold), ("mic.slash.fill", 24.8, .semibold), ("phone.down.fill", 31.2, .semibold),
            ("keyboard", 24.8, .semibold), ("ellipsis", 10, .bold), ("circle.fill", 6, .bold), ("waveform", 17, .regular),
            ("cellularbars", 17, .semibold), ("wifi", 17, .semibold), ("battery.100percent", 17, .regular),
        ]
        if only == nil || only == "icon" {
            for (n, pt, w) in icons {
                guard let img = UIImage(systemName: n, withConfiguration: UIImage.SymbolConfiguration(pointSize: pt, weight: w))?
                    .withTintColor(.white, renderingMode: .alwaysOriginal) else { continue }
                let format = UIGraphicsImageRendererFormat(); format.scale = 3; format.opaque = false
                let png = UIGraphicsImageRenderer(size: img.size, format: format).image { _ in img.draw(at: .zero) }.pngData()
                let wn = ["semibold": w == .semibold, "bold": w == .bold, "regular": w == .regular, "ultralight": w == .ultraLight].first { $0.value }!.key
                let ptn = pt == pt.rounded() ? String(Int(pt)) : String(format: "%.1f", pt)
                try? png?.write(to: dir.appendingPathComponent("icon_\(n)_\(ptn)_\(wn).png"))
            }
        }
        try? "done".write(to: dir.appendingPathComponent("_done"), atomically: true, encoding: .utf8)
        print("[export] wrote to \(dir.path)")
    }
}

/// One frozen moment of the splash, with the geometry of `SplashSim`.
private struct SplashStill: View {
    var p: CGFloat
    private let size = CGSize(width: 402, height: 874), landing = CGPoint(x: 201, y: 281)
    private func mix(_ a: CGFloat, _ b: CGFloat, _ k: CGFloat) -> CGFloat { a + (b - a) * k }
    var body: some View {
        let k = 1 - pow(1 - p, 1.5)
        let c = CGPoint(x: 201, y: mix(size.height, landing.y, p)), r = mix(size.width * 0.62, 116, k)
        ZStack {
            Rectangle().fill(.black)
                .colorEffect(ShaderLibrary.splashSky(.float2(size), .float(2.2), .float(p), .float(1)))
            ExpertBot(expert: .ava, size: 300, interactive: false, paused: true)
                .scaleEffect(mix(size.width * 0.68, 150, k) / 300)
                .rotationEffect(.degrees(-14 * Double(1 - p)))
                .position(x: 201, y: mix(size.height - 46, landing.y, p))
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .compositingGroup()
        .layerEffect(ShaderLibrary.splashGlass(.float2(size), .float2(c), .float(r), .float2(CGVector.zero), .float(1), .float(2.2), .float(0), .float(0)),
                     maxSampleOffset: CGSize(width: 230, height: 230))
    }
}
