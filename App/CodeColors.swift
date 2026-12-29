import AppKit
import NotepadCore

/// 라이트·다크 모드에 맞춰 바뀌는 코드 블록 색.
enum CodeColors {
    typealias Hex = (light: Int, dark: Int)

    static let blockHex: Hex = (light: 0xF3F4F7, dark: 0x292B31)
    static let blockBackground = dynamic(blockHex)

    static func hex(for kind: HighlightSpan.Kind) -> Hex {
        switch kind {
        case .fence: (light: 0x8A909C, dark: 0x7D838F)
        case .keyword: (light: 0x9B2393, dark: 0xFF7AB2)
        case .string: (light: 0xB3261E, dark: 0xFF8170)
        case .comment: (light: 0x4F6B57, dark: 0x8FA998)
        case .number: (light: 0x1C00CF, dark: 0xD9C97C)
        case .tag: (light: 0x0B5CAD, dark: 0x6BB8FF)
        case .property: (light: 0x7A4B00, dark: 0xE5B567)
        }
    }

    static func color(for kind: HighlightSpan.Kind) -> NSColor { colors[kind]! }

    /// 보기 모드의 CSS에 쓰는 색 표기
    static func css(_ hex: Hex, isDark: Bool) -> String {
        String(format: "#%06X", isDark ? hex.dark : hex.light)
    }

    private static let colors = Dictionary(
        uniqueKeysWithValues: HighlightSpan.Kind.allCases.map { ($0, dynamic(hex(for: $0))) }
    )

    private static func dynamic(_ hex: Hex) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let hex = isDark ? hex.dark : hex.light
            return NSColor(
                srgbRed: CGFloat(hex >> 16 & 0xFF) / 255,
                green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        }
    }
}
