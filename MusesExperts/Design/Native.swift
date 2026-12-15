import SwiftUI

/// What an SF Symbol does when its button is tapped.
enum TapSymbolEffect {
    case bounce, bounceUp, rotate, wiggle, breathe, none
}

extension View {
    /// Plays the tap effect on an SF Symbol each time `trigger` changes.
    @ViewBuilder
    func tapSymbolEffect(_ effect: TapSymbolEffect, trigger: Int) -> some View {
        switch effect {
        case .bounce: symbolEffect(.bounce.down, options: .speed(1.4), value: trigger)
        case .bounceUp: symbolEffect(.bounce.up, options: .speed(1.4), value: trigger)
        case .rotate: symbolEffect(.rotate.byLayer, options: .speed(1.6), value: trigger)
        case .wiggle: symbolEffect(.wiggle.byLayer, options: .speed(1.4), value: trigger)
        case .breathe: symbolEffect(.breathe.pulse.byLayer, options: .speed(1.6), value: trigger)
        case .none: self
        }
    }
}

/// A free-standing round control in native Liquid Glass, with an animated
/// SF Symbol and a light haptic. While a distortion wave runs (its shader
/// can't draw glass) it falls back to a flat look-alike.
struct GlassIconButton: View {
    var system: String
    var size: CGFloat = 44
    var tint: Color? = nil
    var symbolColor: Color = .white
    var effect: TapSymbolEffect = .bounce
    var action: () -> Void

    @Environment(\.inWave) private var inWave
    @State private var taps = 0

    var body: some View {
        Button {
            taps += 1
            action()
        } label: {
            Image(systemName: system)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(symbolColor)
                .contentTransition(.symbolEffect(.replace))
                .tapSymbolEffect(effect, trigger: taps)
                .frame(width: size, height: size)
                .modifier(GlassCircle(tint: tint, flat: inWave))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
    }
}

private struct GlassCircle: ViewModifier {
    var tint: Color?
    var flat: Bool
    func body(content: Content) -> some View {
        if flat {
            content
                .background(Circle().fill(tint ?? Muse.surfaceHi))
                .overlay(Circle().strokeBorder(Muse.stroke, lineWidth: 0.7))
        } else if let tint {
            content.glassEffect(.regular.tint(tint).interactive(), in: .circle)
        } else {
            content.glassEffect(.regular.interactive(), in: .circle)
        }
    }
}

// MARK: - Native navigation bar

/// One button in the navigation bar.
struct NavAction: Identifiable {
    let id: String
    var system: String? = nil
    var title: String? = nil
    var tint: Color? = nil
    var prominent = false
    var effect: TapSymbolEffect = .bounce
    /// Key for `waveSource`, when a wave starts from this button.
    var waveKey: String? = nil
    var action: () -> Void
}

/// A screen with a real system navigation bar (Liquid Glass buttons, scroll
/// edge effect). While a distortion wave runs, the bar is drawn as a flat
/// look-alike, because the wave's shader can't draw UIKit-backed views.
struct NativeScreen<Content: View, Principal: View>: View {
    var leading: [NavAction] = []
    var trailing: [NavAction] = []
    /// Root screens: the large title sits in the button row, on the left (x 20).
    var largeTitle: AnyView? = nil
    @ViewBuilder var principal: () -> Principal
    @ViewBuilder var content: () -> Content

    @Environment(\.inWave) private var inWave
    @Environment(AppModel.self) private var app

    static var barHeight: CGFloat { 54 }

    var body: some View {
        if inWave {
            // safeAreaInset, like a real bar: backgrounds still run underneath.
            content()
                .safeAreaInset(edge: .top, spacing: 0) {
                    HStack(spacing: 10) {
                        if let largeTitle { largeTitle.padding(.leading, 4) }
                        ForEach(leading) { FlatNavButton(action: $0) }
                        Spacer(minLength: 0)
                        ForEach(trailing) { FlatNavButton(action: $0) }
                    }
                    .overlay { principal() }
                    .padding(.horizontal, Muse.barMargin)
                    // The system bar centres its 44 pt items in its top 44 pt,
                    // the remaining 10 pt are a gap above the content.
                    .frame(height: 44)
                    .frame(height: Self.barHeight, alignment: .top)
                }
        } else {
            NavigationStack {
                content()
                    .toolbar {
                        if let largeTitle {
                            ToolbarItem(placement: .topBarLeading) { largeTitle.fixedSize().padding(.leading, 4) }
                                .sharedBackgroundVisibility(.hidden)
                        }
                        ToolbarItemGroup(placement: .topBarLeading) {
                            ForEach(leading) { NativeNavButton(action: $0, app: app) }
                        }
                        ToolbarItem(placement: .principal) { principal() }
                        ToolbarItemGroup(placement: .topBarTrailing) {
                            ForEach(trailing) { NativeNavButton(action: $0, app: app) }
                        }
                    }
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
                    .containerBackground(.clear, for: .navigation)
            }
        }
    }
}

extension NativeScreen where Principal == EmptyView {
    init(leading: [NavAction] = [], trailing: [NavAction] = [], largeTitle: AnyView? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.init(leading: leading, trailing: trailing, largeTitle: largeTitle, principal: { EmptyView() }, content: content)
    }
}

private struct NativeNavButton: View {
    var action: NavAction
    var app: AppModel
    @State private var taps = 0

    var body: some View {
        let button = Button {
            taps += 1
            action.action()
        } label: {
            label
        }
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        .tint(action.tint)

        if action.prominent {
            button.buttonStyle(.glassProminent)
        } else {
            button
        }
    }

    @ViewBuilder private var label: some View {
        if let system = action.system {
            Image(systemName: system)
                .tapSymbolEffect(action.effect, trigger: taps)
                .modifier(OptionalWaveSource(key: action.waveKey, app: app))
        } else if let title = action.title {
            Text(title).contentTransition(.numericText())
        }
    }
}

private struct FlatNavButton: View {
    var action: NavAction
    var body: some View {
        Group {
            if let system = action.system {
                // Same glyph size and weight as a system bar button (measured: 17 pt wide "+").
                Image(systemName: system)
                    .font(.system(size: 22, weight: .medium))
                    .frame(width: 44, height: 44)
            } else if let title = action.title {
                Text(title).font(.system(size: 17, weight: .medium))
                    .padding(.horizontal, 16).frame(height: 44)
            }
        }
        .foregroundStyle(action.prominent ? Muse.bg0 : (action.tint ?? .white))
        .background(Capsule().fill(action.prominent ? (action.tint ?? Muse.lilac) : Muse.surfaceHi))
        .overlay(Capsule().strokeBorder(Muse.stroke, lineWidth: 0.7))
    }
}

private struct OptionalWaveSource: ViewModifier {
    var key: String?
    var app: AppModel
    func body(content: Content) -> some View {
        if let key { content.waveSource(key, in: app) } else { content }
    }
}
