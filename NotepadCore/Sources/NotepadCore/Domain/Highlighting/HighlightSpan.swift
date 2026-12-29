/// 색칠할 구간 하나. 위치는 UTF-16 단위.
public struct HighlightSpan: Equatable, Sendable {
    public enum Kind: String, CaseIterable, Sendable {
        case fence
        case keyword
        case string
        case comment
        case number
        case tag
        /// HTML 속성, CSS 속성 이름, JSON 키
        case property
    }

    public let range: Range<Int>
    public let kind: Kind

    public init(range: Range<Int>, kind: Kind) {
        self.range = range
        self.kind = kind
    }
}
