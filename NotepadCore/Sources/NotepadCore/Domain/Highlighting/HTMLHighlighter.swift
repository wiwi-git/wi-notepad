enum HTMLHighlighter {
    private static let quotes = [
        LexicalRules.Quote("\"", escape: .none, multiline: true),
        LexicalRules.Quote("'", escape: .none, multiline: true),
    ]

    static func highlight(_ text: [CodeUnit], in range: Range<Int>) -> [HighlightSpan] {
        let end = range.upperBound
        var spans: [HighlightSpan] = []
        var index = range.lowerBound

        while index < end {
            guard text[index] == .ascii("<") else {
                index += 1
                continue
            }
            if text.matches(Array("<!--".utf16), at: index, before: end) {
                let commentEnd = find("-->", in: text, from: index + 4, before: end).map { $0 + 3 } ?? end
                spans.append(HighlightSpan(range: index..<commentEnd, kind: .comment))
                index = commentEnd
                continue
            }

            var nameStart = index + 1
            if nameStart < end, text[nameStart] == .ascii("/") || text[nameStart] == .ascii("!") { nameStart += 1 }
            guard nameStart < end, text[nameStart].isLetter else {
                index += 1
                continue
            }
            let nameEnd = nameEnd(text, from: nameStart, before: end)
            spans.append(HighlightSpan(range: index..<nameEnd, kind: .tag))
            let isOpening = nameStart == index + 1
            let name = text.string(nameStart..<nameEnd).lowercased()
            index = highlightAttributes(text, from: nameEnd, before: end, into: &spans)

            // 스크립트와 스타일 안쪽은 그 언어로 색칠한다.
            if isOpening, let embedded = embeddedLanguages[name] {
                let contentEnd = find("</\(name)", in: text, from: index, before: end) ?? end
                spans += embedded.highlight(text, in: index..<contentEnd)
                index = contentEnd
            }
        }
        return spans
    }

    private static let embeddedLanguages: [String: Language] = ["script": .rules(.javaScript), "style": .css]

    /// 태그 이름 뒤부터 `>` 까지 처리하고 그다음 위치를 돌려준다.
    private static func highlightAttributes(
        _ text: [CodeUnit], from start: Int, before end: Int, into spans: inout [HighlightSpan]
    ) -> Int {
        var index = start
        var expectsValue = false
        while index < end {
            let unit = text[index]
            if unit == .ascii(">") {
                spans.append(HighlightSpan(range: index..<index + 1, kind: .tag))
                return index + 1
            }
            if unit == .ascii("<") { return index }
            if let stringEnd = LexicalHighlighter.quoteEnd(text, at: index, before: end, quotes: quotes) {
                spans.append(HighlightSpan(range: index..<stringEnd, kind: .string))
                index = stringEnd
                expectsValue = false
            } else if unit == .ascii("=") {
                expectsValue = true
                index += 1
            } else if unit.isSpace || unit == .ascii("/") {
                index += 1
            } else {
                let wordEnd = max(nameEnd(text, from: index, before: end), index + 1)
                spans.append(HighlightSpan(range: index..<wordEnd, kind: expectsValue ? .string : .property))
                index = wordEnd
                expectsValue = false
            }
        }
        return end
    }

    private static func nameEnd(_ text: [CodeUnit], from index: Int, before end: Int) -> Int {
        let stops: Set<CodeUnit> = [.ascii(">"), .ascii("<"), .ascii("="), .ascii("/"), .ascii("\""), .ascii("'")]
        var index = index
        while index < end, !text[index].isSpace, !stops.contains(text[index]) { index += 1 }
        return index
    }

    private static func find(_ needle: String, in text: [CodeUnit], from start: Int, before end: Int) -> Int? {
        let needle = Array(needle.utf16)
        var index = start
        while index + needle.count <= end {
            let isMatch = needle.indices.allSatisfy { offset in
                let unit = text[index + offset]
                return (unit.isLetter ? unit | 0x20 : unit) == needle[offset]
            }
            if isMatch { return index }
            index += 1
        }
        return nil
    }
}
