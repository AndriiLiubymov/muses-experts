import SwiftUI

// Muses visual language, taken from the base product UI in Figma:
// near-black plum backgrounds, a lavender accent, a high-contrast serif for
// display type with an italic lavender accent word, SF for everything else,
// translucent "glass" pills with hairline strokes.

enum Muse {
    static let bg0 = Color(hex: 0x09070E)
    static let bg1 = Color(hex: 0x130E1C)
    static let bg2 = Color(hex: 0x22163A)
    static let surface = Color.white.opacity(0.06)
    static let surfaceHi = Color.white.opacity(0.10)
    static let stroke = Color.white.opacity(0.10)
    static let lilac = Color(hex: 0xC4A9FF)
    static let lilacDeep = Color(hex: 0x8F6CF5)
    static let plum = Color(hex: 0x4A2B78)
    static let text2 = Color.white.opacity(0.64)
    static let text3 = Color.white.opacity(0.56)

    /// Side margin of the navigation bar, as UIKit sets it: 20 pt on the wide
    /// phones (430+ pt, the Max sizes), 16 pt on the rest. Flat look-alikes and
    /// free-standing bar buttons use it so nothing shifts when the real bar appears.
    /// The window's safe-area insets (status bar, home indicator).
    static var windowInsets: UIEdgeInsets {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows).first?.safeAreaInsets ?? .zero
    }

    static var barMargin: CGFloat {
        let w = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 402
        return w >= 430 ? 20 : 16
    }
    static let danger = Color(hex: 0xFF5A6E)

    static func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
    static func ui(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    static let overline = Font.system(size: 12, weight: .semibold).width(.expanded)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

/// "Meet your *Muses* experts": serif display with an italic lavender accent.
struct SerifTitle: View {
    /// Optional accent before the lead ("*Ava* is already in. Grow your *circle*").
    var opening: String = ""
    var lead: String
    var accent: String
    var trail: String = ""
    var size: CGFloat = 34
    var accentColor: Color = Muse.lilac
    var alignment: TextAlignment = .leading

    var body: some View {
        // Main words in SF Pro; the accent word keeps the Muses serif italic.
        (Text(opening).font(Muse.display(size * 1.04)).italic().foregroundColor(accentColor)
         + Text(lead).font(.system(size: size, weight: .semibold))
         + Text(accent).font(Muse.display(size * 1.04)).italic().foregroundColor(accentColor)
         + Text(trail).font(.system(size: size, weight: .semibold)))
            .foregroundColor(.white)
            .multilineTextAlignment(alignment)
            .lineSpacing(-2)
            .tracking(-0.4)
    }
}

/// Opaque screen background (the distortion wave needs opaque sides).
struct MuseBackground: View {
    var tint: Color = Muse.lilacDeep
    var glow: Double = 0.32

    var body: some View {
        ZStack {
            LinearGradient(colors: [Muse.bg2, Muse.bg1, Muse.bg0], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [tint.opacity(glow), .clear], center: .init(x: 0.5, y: -0.05), startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Muse.plum.opacity(0.35), .clear], center: .init(x: 1.1, y: 0.75), startRadius: 0, endRadius: 360)
        }
        .ignoresSafeArea()
    }
}

/// Translucent pill / card fill without a Material (materials can't pass
/// through the wave shader).
struct GlassFill: ViewModifier {
    var radius: CGFloat
    var fill: Color = Muse.surface
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Muse.stroke, lineWidth: 0.7))
    }
}

extension View {
    func glass(_ radius: CGFloat = 20, fill: Color = Muse.surface) -> some View { modifier(GlassFill(radius: radius, fill: fill)) }

    /// Reports the view's global frame into the app model, keyed, so a wave
    /// can start from it.
    func waveSource(_ key: String, in app: AppModel) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { app.frames[key] = $0 }
    }
}

struct CircleIconButton: View {
    var system: String
    var size: CGFloat = 40
    var fill: Color = Muse.surface
    var tint: Color = .white
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(Circle().fill(fill))
                .overlay(Circle().strokeBorder(Muse.stroke, lineWidth: 0.7))
        }
        .buttonStyle(PressScale())
    }
}

struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct Chip: View {
    var text: String
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 6) {
            if let icon { Image(systemName: icon).font(.system(size: 11, weight: .semibold)) }
            Text(text).font(Muse.ui(13, weight: .medium))
        }
        .foregroundStyle(Muse.text2)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .glass(14)
    }
}
