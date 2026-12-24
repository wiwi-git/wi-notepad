/// 모든 메모에 함께 적용되는 보기 설정.
public struct Appearance: Equatable, Sendable {
    public static let defaultFontSize = 14.0
    public static let fontSizeRange = 8.0...96.0
    public static let `default` = Appearance(fontName: "Menlo-Regular", fontSize: defaultFontSize, wrapsLines: true)

    public var fontName: String
    public var fontSize: Double {
        didSet { fontSize = Self.clamped(fontSize) }
    }
    public var wrapsLines: Bool

    public init(fontName: String, fontSize: Double, wrapsLines: Bool) {
        self.fontName = fontName
        self.fontSize = Self.clamped(fontSize)
        self.wrapsLines = wrapsLines
    }

    private static func clamped(_ size: Double) -> Double {
        min(max(size, fontSizeRange.lowerBound), fontSizeRange.upperBound)
    }
}
