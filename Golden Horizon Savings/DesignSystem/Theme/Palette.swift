import SwiftUI

extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16 & 255) / 255,
                  green: Double(hex >> 8 & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }

    static func tone(_ dark: Int, _ light: Int) -> Color {
        Color(UIColor { trait in
            UIColor(Color(hex: trait.userInterfaceStyle == .dark ? dark : light))
        })
    }

    static let canvas = tone(0x051815, 0xF6F4EB)
    static let panel = tone(0x102B25, 0xFFFDF7)
    static let raised = tone(0x1C4138, 0xE2EDE4)
    static let ink = tone(0xFAF6E9, 0x0C2F29)
    static let muted = tone(0xA7C1B5, 0x4C6961)
    static let highlight = tone(0x9DE1C7, 0x08604E)
    static let mintTint = tone(0x79D4B2, 0x0E715C)
    static let loss = tone(0xFFAA95, 0xA23424)
    static let bronze = tone(0xF2CE8D, 0x88591F)
    static let border = tone(0x29443A, 0xDBE2D9)
    static let well = tone(0x0B211D, 0xEAECE3)
    static let controlTint = Color(hex: 0x167559)
    static let night = Color(hex: 0x08251F)
    static let champagne = Color(hex: 0xF3D499)
    static let ivory = Color(hex: 0xFFF9EA)
    static let sage = Color(hex: 0xC0D8CD)
    static let metal = LinearGradient(colors: [Color(hex: 0xD4A860), Color(hex: 0xFFF0C6), .champagne],
                                      startPoint: .bottomLeading, endPoint: .topTrailing)
}

extension Hue {
    var tint: Color {
        switch self {
        case .jade: return Color(hex: 0x74E1B7)
        case .lagoon: return Color(hex: 0x74D6DA)
        case .amber: return .champagne
        case .coral: return Color(hex: 0xFFAF99)
        case .sky: return Color(hex: 0x9CC8FF)
        case .olive: return Color(hex: 0xD5DE8A)
        }
    }

    var adaptive: Color {
        switch self {
        case .jade: return .tone(0x7FE2B8, 0x0F7052)
        case .lagoon: return .tone(0x7DDFE0, 0x096775)
        case .amber: return .bronze
        case .coral: return .tone(0xFFB29E, 0x9C402E)
        case .sky: return .tone(0xA9CBFF, 0x345F92)
        case .olive: return .tone(0xDAE49B, 0x536515)
        }
    }

    var deep: Color {
        switch self {
        case .jade: return Color(hex: 0x11634F)
        case .lagoon: return Color(hex: 0x0E5760)
        case .amber: return Color(hex: 0x725229)
        case .coral: return Color(hex: 0x783F37)
        case .sky: return Color(hex: 0x2D517A)
        case .olive: return Color(hex: 0x515C2C)
        }
    }
}

enum Layout {
    static let gutter: CGFloat = 20
    static let gap: CGFloat = 16
    static let radius: CGFloat = 20
    static let hero: CGFloat = 26
    static let control: CGFloat = 15
}
