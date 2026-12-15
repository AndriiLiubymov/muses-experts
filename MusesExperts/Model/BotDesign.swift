import SwiftUI
import BotAvatarsKit

/// Everything that makes an expert's bot look and move like *that* expert.
/// Edited live in Bot Lab; every screen draws bots through it.
struct BotDesign: Equatable {
    var shape: BotAvatarType
    var hex: UInt32
    var face: BotAvatarFace
    var ink: BotInk = .classic
    var look: BotLook
    var material: BotMaterial
    var motion: BotMotion

    init(shape: BotAvatarType, hex: UInt32, face: BotAvatarFace, look: BotLook, motion: BotMotion, ink: BotInk = .classic) {
        self.shape = shape; self.hex = hex; self.face = face; self.look = look
        self.material = look.material; self.motion = motion; self.ink = ink
    }

    func with(_ change: (inout BotDesign) -> Void) -> BotDesign {
        var d = self; change(&d); return d
    }
}

/// Material presets. Picking one resets the fine-tuning values.
enum BotLook: String, CaseIterable, Identifiable {
    case candy, pearl, velvet, ink
    var id: String { rawValue }

    var title: String {
        switch self {
        case .candy: return "Glossy candy"
        case .pearl: return "Soft pearl"
        case .velvet: return "Velvet"
        case .ink: return "Flat ink"
        }
    }

    var note: String {
        switch self {
        case .candy: return "Saturated, shiny toy"
        case .pearl: return "Pastel, airy, gentle"
        case .velvet: return "Matte, deep, calm"
        case .ink: return "Graphic, sticker-like"
        }
    }

    var material: BotMaterial {
        switch self {
        case .candy: return BotMaterial(shading: .plastic, saturation: 1.45, brightness: 1.0, shadow: 0.35, highlight: 1.35, depth: 0.7, light: 265, rim: 0.5, spread: 1.55)
        case .pearl: return BotMaterial(shading: .plastic, saturation: 0.8, brightness: 1.18, shadow: 0.22, highlight: 0.95, depth: 0.45, light: 250, rim: 0.95, spread: 1.9)
        case .velvet: return BotMaterial(shading: .plastic, saturation: 1.2, brightness: 0.95, shadow: 0.5, highlight: 0.6, depth: 0.8, light: 275, rim: 0.35, spread: 1.1)
        case .ink: return BotMaterial(shading: .flat, saturation: 1.25, brightness: 1.02, shadow: 0.2, highlight: 0.6, depth: 0.55, light: 265, rim: 0.3, spread: 1.55)
        }
    }
}

struct BotMaterial: Equatable {
    var shading: BotAvatarShading
    var saturation: Double
    var brightness: Double
    var shadow: Double
    var highlight: Double
    var depth: Double
    var light: Double
    var rim: Double
    var spread: Double
}

/// Personality in motion: how often and how they hop, how lively they are.
enum BotMotion: String, CaseIterable, Identifiable {
    case serene, warm, bubbly, sparkly
    var id: String { rawValue }

    var title: String {
        switch self {
        case .serene: return "Serene"
        case .warm: return "Warm"
        case .bubbly: return "Bubbly"
        case .sparkly: return "Sparkly"
        }
    }

    var note: String {
        switch self {
        case .serene: return "Slow, grounded, rarely hops"
        case .warm: return "Gentle nods, soft landings"
        case .bubbly: return "Jelly squash, frequent hops"
        case .sparkly: return "Quick, high flips"
        }
    }

    var speed: Double {
        switch self {
        case .serene: return 0.7
        case .warm: return 0.95
        case .bubbly: return 1.15
        case .sparkly: return 1.3
        }
    }

    var jump: BotAvatarJumpConfig {
        switch self {
        case .serene: return BotAvatarJumpConfig(height: 12, time: 0.8, stretch: 0.6, squash: 0.8, squashTime: 0.5, squashEase: .soft, spin: 0, lean: 3, every: 16)
        case .warm: return BotAvatarJumpConfig(height: 20, time: 0.72, stretch: 0.9, squash: 1.0, squashTime: 0.42, squashEase: .soft, spin: 0, lean: 6, every: 10)
        case .bubbly: return BotAvatarJumpConfig(height: 28, time: 0.62, stretch: 1.5, squash: 1.6, squashTime: 0.45, squashEase: .bouncy, spin: 0, lean: 8, every: 5)
        case .sparkly: return BotAvatarJumpConfig(height: 36, time: 0.66, stretch: 1.1, squash: 1.2, squashTime: 0.3, squashEase: .pulse, spin: 1, lean: 10, every: 6)
        }
    }
}

enum BotInk: String, CaseIterable, Identifiable {
    case classic, plum, white
    var id: String { rawValue }
    var color: BotColor? {
        switch self {
        case .classic: return nil
        case .plum: return BotColor("#2B1745")
        case .white: return BotColor("#FFFFFF")
        }
    }
    var swatch: Color {
        switch self {
        case .classic: return Color(hex: 0x111111)
        case .plum: return Color(hex: 0x2B1745)
        case .white: return .white
        }
    }
}

extension Expert {
    /// The design each expert ships with.
    var defaultDesign: BotDesign {
        switch id {
        case "ava": return BotDesign(shape: .heart, hex: hex, face: .eyes, look: .candy, motion: .warm)
        case "june": return BotDesign(shape: .home, hex: hex, face: .mouth, look: .pearl, motion: .warm)
        case "nora": return BotDesign(shape: .duo, hex: hex, face: .mouth, look: .candy, motion: .serene)
        case "lumi": return BotDesign(shape: .bubble, hex: hex, face: .mouth, look: .candy, motion: .bubbly)
        default: return BotDesign(shape: .sparkle, hex: hex, face: .eyes, look: .candy, motion: .sparkly)
        }
    }

    /// Shape directions offered in Bot Lab: the Muses-made one first, then library alternatives.
    var shapeOptions: [BotAvatarType] {
        switch id {
        case "ava": return [.heart, .flower, .clover, .circle]
        case "june": return [.home, .cloud, .duo, .pebble]
        case "nora": return [.duo, .egg, .pebble, .blob]
        case "lumi": return [.bubble, .drop, .heart, .puddle]
        default: return [.sparkle, .star, .alien, .hexagon]
        }
    }

    static let swatches: [UInt32] = [0xC4A9FF, 0xFF7FB0, 0xFFB08A, 0xFFD37A, 0x8FE3C0, 0x9FC3FF, 0xF4EEFF, 0xFF8A7A]
}
