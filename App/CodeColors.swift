import AppKit
import NotepadCore

/// 라이트·다크 모드에 맞춰 바뀌는 코드 블록 색.
enum CodeColors {
    static let blockBackground = dynamic(light: 0xF3F4F7, dark: 0x292B31)

    static func color(for kind: HighlightSpan.Kind) -> NSColor {
        switch kind {
        case .fence: fence
        case .keyword: keyword
        case .string: string
        case .comment: comment
        case .number: number
        case .tag: tag
        case .property: property
        }
    }

    private static let fence = dynamic(light: 0x8A909C, dark: 0x7D838F)
    private static let keyword = dynamic(light: 0x9B2393, dark: 0xFF7AB2)
    private static let string = dynamic(light: 0xB3261E, dark: 0xFF8170)
    private static let comment = dynamic(light: 0x4F6B57, dark: 0x8FA998)
    private static let number = dynamic(light: 0x1C00CF, dark: 0xD9C97C)
    private static let tag = dynamic(light: 0x0B5CAD, dark: 0x6BB8FF)
    private static let property = dynamic(light: 0x7A4B00, dark: 0xE5B567)

    private static func dynamic(light: Int, dark: Int) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(
                srgbRed: CGFloat(hex >> 16 & 0xFF) / 255,
                green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        }
    }
}
