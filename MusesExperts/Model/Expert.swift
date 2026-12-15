import SwiftUI
import BotAvatarsKit
import BorderBeamKit
import ThinkingOrbsKit
import DistortionWavesKit

/// One Muses expert bot. Each has its own bot body, colour and effect
/// palettes so the whole feature reads as a family with distinct members.
struct Expert: Identifiable, Hashable {
    let id: String
    let name: String
    let role: String
    let tagline: String
    let about: String
    let bot: BotAvatarType
    let face: BotAvatarFace
    let hex: UInt32
    let beam: BeamColorVariant
    /// Raw `VoiceGlowColorVariant` (kept as a string so this file doesn't pull
    /// in VoiceGlowKit, whose VoiceMood/VoiceMeter clash with VoiceRingKit's).
    let glow: String
    let ringHue: Double
    let thinking: OrbState
    let prompts: [String]
    let opener: String
    let replies: [String]
    let voiceLines: [String]
    let userVoiceLines: [String]

    var color: Color { Color(hex: hex) }
    var botColor: BotColor? { BotColor(String(format: "#%06X", hex)) }
    var waveColor: DistortionWaveColor { DistortionWaveColor(hex: hex) }

    static func == (a: Expert, b: Expert) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

extension Expert {
    static let all: [Expert] = [ava, june, nora, lumi, stella]
    static func by(_ id: String) -> Expert { all.first { $0.id == id } ?? ava }

    static let ava = Expert(
        id: "ava", name: "Ava", role: "Relationship Coach",
        tagline: "Clarity for the love you're in.",
        about: "Untangles conflicts, mixed signals and the talks you keep putting off.",
        bot: .flower, face: .eyes, hex: 0xC4A9FF, beam: .colorful, glow: "colorful", ringHue: 0,
        thinking: .weaving,
        prompts: ["We keep having the same fight", "How do I ask for more space?", "Is this normal or a red flag?"],
        opener: "Hi love, I'm Ava. Tell me what's been sitting heavy between you two — no need to make it sound neat.",
        replies: [
            "That loop usually isn't about the dishes or the texts — it's about feeling unseen. Try naming the feeling first: “When this happens, I feel alone in it.” Then ask what it feels like on their side.",
            "Asking for space works best when you attach a return time. Something like: “I need tonight to reset, and I'd love to talk tomorrow after dinner.” It signals care, not distance.",
            "One rough week isn't a red flag. A pattern of you shrinking to keep the peace is. Want to map out what's been happening over the last month together?"
        ],
        voiceLines: [
            "I hear you. It sounds like you've been carrying this alone for a while.",
            "Let's slow it down. What did you need from them in that moment?",
            "That makes so much sense. Try saying exactly that — calmly, tonight."
        ],
        userVoiceLines: [
            "We had the same argument again last night and I just went quiet.",
            "I guess I wanted him to notice I was exhausted.",
            "Okay. I think I can do that."
        ]
    )

    static let june = Expert(
        id: "june", name: "June", role: "Family Harmony",
        tagline: "Calmer talks with the people you live with.",
        about: "Holidays, in-laws, siblings, boundaries — scripts for every family table.",
        bot: .cloud, face: .mouth, hex: 0xFFB08A, beam: .sunset, glow: "sunset", ringHue: 28,
        thinking: .breathing,
        prompts: ["My mom criticises my choices", "Setting a boundary with in-laws", "Sibling drama before the holidays"],
        opener: "Hey, I'm June. Families are complicated — let's find a way through that keeps your peace intact.",
        replies: [
            "Criticism from a parent often lands on the eight-year-old inside us. You can acknowledge without agreeing: “I know you worry. I've thought this through and I'm choosing it.”",
            "A boundary is about what you'll do, not what they must do. “If the visit runs past six, we'll head home” is kinder — and far easier to keep — than a rule they have to follow.",
            "Before the holidays, pick one topic you're willing to talk about and one you'll gently steer away from. Want me to draft a friendly redirect line?"
        ],
        voiceLines: [
            "Families have long memories. Let's give this one a softer ending.",
            "What would a good visit look like for you — honestly?",
            "Lovely. Let's write the line you'll say if things get tense."
        ],
        userVoiceLines: [
            "My mother-in-law keeps dropping comments about how we raise the kids.",
            "Just dinner without me feeling judged.",
            "Yes please, something short."
        ]
    )

    static let nora = Expert(
        id: "nora", name: "Nora", role: "Parenting Guide",
        tagline: "Gentle answers for big little moments.",
        about: "Tantrums, sleep, screen time and the guilt that comes with all of it.",
        bot: .pebble, face: .eyes, hex: 0x8FE3C0, beam: .ocean, glow: "forest", ringHue: 140,
        thinking: .connecting,
        prompts: ["Bedtime is a battle every night", "My toddler hits when upset", "Mom guilt about working"],
        opener: "Hi, I'm Nora. Whatever happened today, you're clearly a parent who cares. What's going on?",
        replies: [
            "Bedtime battles often ease when the child gets two small choices: “Bath first or pajamas first?” Control in tiny doses means fewer power struggles at lights-out.",
            "Hitting is communication without words yet. Hold the boundary calmly — “I won't let you hit” — then name the feeling: “You're so mad the tower fell.” Repetition is the magic here.",
            "Working doesn't take love away from your kids; it models a whole person. Ten undistracted minutes a day often matters more than hours of half-attention."
        ],
        voiceLines: [
            "That sounds exhausting. You're doing more right than you think.",
            "What usually happens right before the meltdown starts?",
            "Let's try a two-choice routine tonight and see how it feels."
        ],
        userVoiceLines: [
            "My three-year-old screams every single night at bedtime.",
            "Usually when I turn off the tablet.",
            "Okay, I'll try that tonight."
        ]
    )

    static let lumi = Expert(
        id: "lumi", name: "Lumi", role: "Love Letters",
        tagline: "Find the words that make them feel it.",
        about: "Flirty texts, anniversary notes and apologies that actually land.",
        bot: .drop, face: .mouth, hex: 0xFF7FB0, beam: .sunset, glow: "candy", ringHue: -30,
        thinking: .composing,
        prompts: ["Write a flirty good-morning text", "Anniversary note, 3 years", "Help me apologise sweetly"],
        opener: "Hi gorgeous, I'm Lumi. Tell me who it's for and how you want them to feel — I'll help you find the words.",
        replies: [
            "Try this: “Woke up and my first thought was you. Second thought: coffee. You're winning, but it's close ☕️💛” — playful, warm, and it invites a reply.",
            "“Three years of your laugh in the kitchen, your cold feet, and the way you still reach for my hand in crowds. I'd choose all of it again — and I'm choosing it today.”",
            "A sweet apology owns it without over-explaining: “I was short with you and you didn't deserve that. I love you — can I make it up to you tonight?”"
        ],
        voiceLines: [
            "Ooh, I love this. Tell me one tiny detail only you would know about them.",
            "That's the line. Short, warm, and unmistakably you.",
            "Want me to make a cheekier version too?"
        ],
        userVoiceLines: [
            "It's our anniversary and I want something that isn't cheesy.",
            "He always steals the blanket but warms my feet first.",
            "Yes, a little cheekier!"
        ]
    )

    static let stella = Expert(
        id: "stella", name: "Stella", role: "Love Finder",
        tagline: "Date with intention, not exhaustion.",
        about: "Profiles, first messages, first dates and knowing what you actually want.",
        bot: .star, face: .eyes, hex: 0xFFD37A, beam: .colorful, glow: "gold", ringHue: 48,
        thinking: .searching,
        prompts: ["Fix my dating profile bio", "First message that isn't “hey”", "How do I know they're serious?"],
        opener: "Hi, I'm Stella. Let's make dating feel less like a second job. What are you looking for right now?",
        replies: [
            "Swap adjectives for scenes. Instead of “adventurous and funny”, try “Will drag you to a 7am hike, then argue about the best croissant in town.” Specific is magnetic.",
            "Open with their profile, not your intro: “Okay, the dog in photo three — rescue or are you just that lucky?” Easy to answer, impossible to ignore.",
            "Serious people make plans, not just conversation. Notice if they propose a time and place within a week — consistency beats chemistry in the early days."
        ],
        voiceLines: [
            "Love that energy. Let's find someone who matches it.",
            "What's one dealbreaker you've ignored before?",
            "Good. That goes right into your filters — and your bio."
        ],
        userVoiceLines: [
            "I'm tired of conversations that go nowhere after two days.",
            "People who never make actual plans.",
            "Okay, let's rewrite my bio then."
        ]
    )
}
