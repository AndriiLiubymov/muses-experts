import SwiftUI

extension Expert {
    /// What the expert is good at, for the mini profile.
    var skills: [String] {
        switch id {
        case "ava": return ["Recurring fights", "Mixed signals", "Hard talks", "Red flags"]
        case "june": return ["In-laws", "Boundaries", "Holiday tension", "Siblings"]
        case "nora": return ["Bedtime", "Tantrums", "Screen time", "Parent guilt"]
        case "lumi": return ["Flirty texts", "Anniversary notes", "Sweet apologies", "Love letters"]
        case "stella": return ["Profile bios", "First messages", "First dates", "Reading intent"]
        default: return []
        }
    }
}

extension View {
    /// The expert's mini profile as a sheet, with the screen under it softly
    /// blurred and a touch lighter. Used by the chat and the call.
    func expertProfile(_ expert: Expert, isPresented: Binding<Bool>) -> some View {
        // A plain blur, so its radius can be set: system materials only come
        // in fixed strengths.
        self
            .blur(radius: isPresented.wrappedValue ? 6 : 0)
            .overlay {
                Color.white.opacity(isPresented.wrappedValue ? 0.04 : 0)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
            .animation(.easeInOut(duration: 0.3), value: isPresented.wrappedValue)
            .sheet(isPresented: isPresented) { ExpertProfileView(expert: expert) }
    }
}

/// The mini profile that opens from the bot's name in the navigation bar.
struct ExpertProfileView: View {
    var expert: Expert
    @State private var shown = false
    @State private var poke = 0
    @State private var height: CGFloat = 640

    var body: some View {
        VStack(spacing: 0) {
            hero
            VStack(alignment: .leading, spacing: 22) {
                Text(expert.about)
                    .font(Muse.ui(17))
                    .foregroundStyle(Muse.text2)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .appear(shown, delay: 0.16)

                section("Good at", delay: 0.22) {
                    FlowRow(spacing: 8) {
                        ForEach(expert.skills, id: \.self) { s in
                            Text(s)
                                .font(Muse.ui(13, weight: .medium))
                                .foregroundStyle(expert.color)
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(Capsule().fill(expert.color.opacity(0.14)))
                        }
                    }
                }
                .padding(.top, 8)

            }
            .padding(.horizontal, 24)
        }
        .padding(.top, 8)
        .padding(.bottom, 36)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Muse.bg1)
        .task {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) { shown = true }
            // A little hello once the sheet has settled.
            try? await Task.sleep(for: .milliseconds(450))
            poke += 1
        }
    }

    private var hero: some View {
        VStack(spacing: 6) {
            ZStack {
                ExpertBot(expert: expert, size: 140, poke: poke)
                    .frame(width: 160, height: 160)
                    .scaleEffect(shown ? 1 : 0.5)
                    .opacity(shown ? 1 : 0)
            }
            .frame(height: 180)
            .padding(.top, 20)

            Text(expert.name)
                .font(Muse.display(30, weight: .medium))
                .foregroundStyle(.white)
                .appear(shown, delay: 0.06)
            Text(expert.role.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(expert.color)
                .padding(.horizontal, 9).padding(.vertical, 4)
                .background(Capsule().fill(expert.color.opacity(0.16)))
                .appear(shown, delay: 0.08)
            Text(expert.tagline)
                .font(Muse.display(22).italic())
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.85))
                .padding(.top, 8)
                .padding(.bottom, 10)
                .appear(shown, delay: 0.12)
        }
    }

    private func section<C: View>(_ title: String, delay: Double, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .textCase(.uppercase)
                .font(Muse.ui(14, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(Muse.text3)
            content()
        }
        .appear(shown, delay: delay)
    }

}

private extension View {
    /// Rises in a beat after the bot.
    func appear(_ shown: Bool, delay: Double) -> some View {
        opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 14)
            .animation(.spring(response: 0.5, dampingFraction: 0.85).delay(delay), value: shown)
    }
}

/// Chips that wrap onto the next line.
private struct FlowRow: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let h = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0, height: h)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for i in row.items {
                let s = subviews[i].sizeThatFits(.unspecified)
                subviews[i].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
                x += s.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var items: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = [Row()]
        for (i, v) in subviews.enumerated() {
            let s = v.sizeThatFits(.unspecified)
            if !rows[rows.count - 1].items.isEmpty, rows[rows.count - 1].width + spacing + s.width > width {
                rows.append(Row())
            }
            var r = rows[rows.count - 1]
            r.width += (r.items.isEmpty ? 0 : spacing) + s.width
            r.height = max(r.height, s.height)
            r.items.append(i)
            rows[rows.count - 1] = r
        }
        return rows
    }
}
