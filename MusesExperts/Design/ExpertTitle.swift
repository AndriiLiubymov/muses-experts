import SwiftUI

/// The bot's title in the navigation bar, the same on every screen that
/// belongs to one expert: avatar, name, and a status line under it.
struct ExpertTitle<Status: View>: View {
    enum Indicator: Equatable {
        /// Available: a small green dot.
        case online
        /// Composing a reply: animated dots in the expert's colour.
        case thinking
        /// On a call: the expert's colour, pulsing.
        case live
    }

    var expert: Expert
    var indicator: Indicator = .online
    @ViewBuilder var status: () -> Status

    @State private var pulse = false

    var body: some View {
        HStack(spacing: 8) {
            // A still portrait: the status line carries the activity.
            ExpertBot(expert: expert, size: 28, interactive: false, paused: true)
                .frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 0) {
                Text(expert.name).font(Muse.display(17, weight: .medium)).foregroundStyle(.white)
                HStack(spacing: 4) {
                    dot
                    status()
                        .font(Muse.ui(12).monospacedDigit())
                        .foregroundStyle(Muse.text2)
                }
                .animation(.easeInOut(duration: 0.25), value: indicator)
            }
        }
    }

    private var dot: some View {
        Image(systemName: indicator == .thinking ? "ellipsis" : "circle.fill")
            .font(.system(size: indicator == .thinking ? 10 : 6, weight: .bold))
            .foregroundStyle(indicator == .online ? Color(hex: 0x6BE3A0) : expert.color)
            .symbolEffect(.variableColor.iterative, isActive: indicator == .thinking)
            .contentTransition(.symbolEffect(.replace))
            .opacity(indicator == .live && pulse ? 0.35 : 1)
            .animation(indicator == .live ? .easeInOut(duration: 0.8).repeatForever(autoreverses: true) : .default, value: pulse)
            .onAppear { pulse = true }
    }
}
