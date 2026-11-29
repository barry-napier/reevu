import CoreText
import SwiftUI

enum ThemeName: String, CaseIterable, Identifiable {
    case paper, light, dark

    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var next: ThemeName {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }
}

/// The colors of one theme. Views read it with `@Environment(\.palette)`.
/// Never reach for a hex in a view; reach for a palette color.
struct Palette {
    var bg: Color
    var paper: Color
    var ink: Color
    var ink2: Color
    var ink3: Color
    var ink4: Color
    var rule: Color
    var ruleSoft: Color
    var highlight: Color
    var pencilRed: Color
    var scheme: ColorScheme

    static func of(_ theme: ThemeName) -> Palette {
        switch theme {
        case .paper:
            Palette(bg: .hex(0xF1EDE4), paper: .hex(0xFAF7EF), ink: .hex(0x1C1A15), ink2: .hex(0x4A463D),
                    ink3: .hex(0x8A8578), ink4: .hex(0xC8C3B5), rule: .hex(0xD9D3C2), ruleSoft: .hex(0xE6E1D2),
                    highlight: .hex(0xFFDD44, opacity: 0.55), pencilRed: .hex(0xC44A3A), scheme: .light)
        case .light:
            Palette(bg: .hex(0xF4F4F2), paper: .hex(0xFFFFFF), ink: .hex(0x111111), ink2: .hex(0x3A3A3A),
                    ink3: .hex(0x8A8A8A), ink4: .hex(0xC9C9C9), rule: .hex(0xE5E5E2), ruleSoft: .hex(0xF0F0ED),
                    highlight: .hex(0x000000, opacity: 0.06), pencilRed: .hex(0x111111), scheme: .light)
        case .dark:
            Palette(bg: .hex(0x0A0A0A), paper: .hex(0x141414), ink: .hex(0xF5F5F3), ink2: .hex(0xD0CFCB),
                    ink3: .hex(0x8A8A86), ink4: .hex(0x3A3A38), rule: .hex(0x262624), ruleSoft: .hex(0x1B1B19),
                    highlight: .hex(0xFFFFFF, opacity: 0.1), pencilRed: .hex(0xF5F5F3), scheme: .dark)
        }
    }
}

extension Color {
    static func hex(_ v: UInt32, opacity: Double = 1) -> Color {
        Color(red: Double((v >> 16) & 0xFF) / 255,
              green: Double((v >> 8) & 0xFF) / 255,
              blue: Double(v & 0xFF) / 255,
              opacity: opacity)
    }
}

extension EnvironmentValues {
    @Entry var palette: Palette = .of(.paper)
}

// MARK: - Type

enum Fonts {
    /// Manrope for everything, Caveat for the handwritten parts.
    static func register() {
        for name in ["Manrope", "Caveat"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else {
                print("Reevu: missing font \(name).ttf")
                continue
            }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

extension Font {
    static func manrope(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .custom("Manrope", size: size).weight(weight)
    }

    static func hand(_ size: CGFloat) -> Font {
        .custom("Caveat", size: size)
    }
}
