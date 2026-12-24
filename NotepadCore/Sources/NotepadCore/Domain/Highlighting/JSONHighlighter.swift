enum JSONHighlighter {
    private static let quotes = [LexicalRules.Quote("\"")]

    static func highlight(_ text: [CodeUnit], in range: Range<Int>) -> [HighlightSpan] {
        let rules = LexicalRules("true false null", quotes: quotes)
        return LexicalHighlighter(rules: rules).highlight(text, in: range).map { span in
            guard span.kind == .string else { return span }
            let next = text.skippingSpaces(from: span.range.upperBound, before: range.upperBound)
            let isKey = next < range.upperBound && text[next] == .ascii(":")
            return isKey ? HighlightSpan(range: span.range, kind: .property) : span
        }
    }
}
