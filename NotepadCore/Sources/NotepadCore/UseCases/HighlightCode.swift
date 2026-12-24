/// 메모에서 코드 블록을 찾고, 색칠할 범위를 앞에서부터 순서대로 돌려준다.
public struct HighlightCode: Sendable {
    public struct Result: Equatable, Sendable {
        public let blocks: [CodeBlock]
        public let spans: [HighlightSpan]

        public static let empty = Result(blocks: [], spans: [])
    }

    public init() {}

    public func callAsFunction(_ text: String) -> Result {
        let units = text.codeUnits
        let blocks = CodeBlock.find(in: units)
        var spans: [HighlightSpan] = []
        for block in blocks {
            spans.append(HighlightSpan(range: block.openingFence, kind: .fence))
            spans += Language.named(block.language).highlight(units, in: block.contentRange)
            if let fence = block.closingFence {
                spans.append(HighlightSpan(range: fence, kind: .fence))
            }
        }
        return Result(blocks: blocks, spans: spans)
    }
}
