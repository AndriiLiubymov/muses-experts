import SwiftUI
import Observation

struct Message: Identifiable, Hashable {
    enum Role { case user, expert }
    let id = UUID()
    let role: Role
    var text: String
    var streaming = false
    var time = Date()
}

struct Conversation: Identifiable {
    let id: String          // expert id
    var messages: [Message]
    var unread: Int = 0
    var thinking = false
    var replyIndex = 0
    var lastActive: Date
    var resting = false
}

/// Fake conversations: scripted replies that "think", then stream in word by word.
@Observable
final class ChatStore {
    var conversations: [String: Conversation] = [:]

    init() {
        let now = Date()
        for (i, e) in Expert.all.enumerated() {
            var msgs = [Message(role: .expert, text: e.opener, time: now.addingTimeInterval(-Double(i + 1) * 3_100))]
            if e.id == "lumi" {
                msgs.append(Message(role: .user, text: "Help me write a good-morning text for Dan 💛"))
                msgs.append(Message(role: .expert, text: "“Morning, trouble. I'd say I miss you, but it's only been eight hours… okay fine, I miss you.” Want it shorter or flirtier?"))
            }
            if e.id == "ava" {
                msgs.append(Message(role: .user, text: "We argued again about him being on his phone at dinner."))
                msgs.append(Message(role: .expert, text: "That stings — it can feel like being alone together. What did you say in the moment, and what did you wish you'd said?"))
            }
            conversations[e.id] = Conversation(
                id: e.id, messages: msgs,
                unread: ["ava": 1, "lumi": 2, "june": 0, "nora": 0, "stella": 1][e.id] ?? 0,
                lastActive: now.addingTimeInterval(-Double(i) * 5_400),
                resting: e.id == "nora"
            )
        }
    }

    func conversation(_ id: String) -> Conversation { conversations[id]! }

    func markRead(_ id: String) { conversations[id]?.unread = 0; conversations[id]?.resting = false }

    @MainActor
    func send(_ text: String, to expert: Expert, typingSpeed: Double) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, conversations[expert.id]?.thinking == false else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            conversations[expert.id]?.messages.append(Message(role: .user, text: trimmed))
            conversations[expert.id]?.lastActive = Date()
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { conversations[expert.id]?.thinking = true }
            try? await Task.sleep(for: .milliseconds(Int(2200 / max(0.2, typingSpeed))))

            let idx = conversations[expert.id]?.replyIndex ?? 0
            let reply = expert.replies[idx % expert.replies.count]
            conversations[expert.id]?.replyIndex = idx + 1
            var msg = Message(role: .expert, text: "", streaming: true)
            let id = msg.id
            msg.text = ""
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                conversations[expert.id]?.thinking = false
                conversations[expert.id]?.messages.append(msg)
            }
            let words = reply.split(separator: " ", omittingEmptySubsequences: false)
            var built = ""
            for (i, w) in words.enumerated() {
                built += (i == 0 ? "" : " ") + w
                update(expert.id, id) { $0.text = built }
                try? await Task.sleep(for: .milliseconds(Int(Double.random(in: 38...85) / max(0.2, typingSpeed))))
            }
            try? await Task.sleep(for: .milliseconds(500))
            update(expert.id, id) { $0.streaming = false }
        }
    }

    private func update(_ cid: String, _ mid: UUID, _ f: (inout Message) -> Void) {
        guard let i = conversations[cid]?.messages.firstIndex(where: { $0.id == mid }) else { return }
        f(&conversations[cid]!.messages[i])
    }
}
