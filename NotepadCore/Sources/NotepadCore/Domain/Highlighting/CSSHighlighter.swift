enum CSSHighlighter {
    private static let quotes = [LexicalRules.Quote("\""), LexicalRules.Quote("'")]

    static func highlight(_ text: [CodeUnit], in range: Range<Int>) -> [HighlightSpan] {
        let end = range.upperBound
        var spans: [HighlightSpan] = []
        var index = range.lowerBound
        var depth = 0
        /// `{`, `}`, `;` 바로 뒤라서 속성 이름이 올 수 있는 자리
        var startsStatement = true
        /// 속성 이름과 `;` 사이
        var isValue = false

        while index < end {
            let unit = text[index]
            if unit.isSpace {
                index += 1
                continue
            }
            if text.matches(Array("/*".utf16), at: index, before: end) {
                var commentEnd = index + 2
                while commentEnd < end, !text.matches(Array("*/".utf16), at: commentEnd, before: end) { commentEnd += 1 }
                commentEnd = min(commentEnd + 2, end)
                spans.append(HighlightSpan(range: index..<commentEnd, kind: .comment))
                index = commentEnd
                continue
            }

            let wasStatementStart = startsStatement
            startsStatement = false
            if let stringEnd = LexicalHighlighter.quoteEnd(text, at: index, before: end, quotes: quotes) {
                spans.append(HighlightSpan(range: index..<stringEnd, kind: .string))
                index = stringEnd
            } else if unit == .ascii("{") || unit == .ascii("}") || unit == .ascii(";") {
                if unit == .ascii("{") { depth += 1 }
                if unit == .ascii("}") { depth = max(depth - 1, 0) }
                startsStatement = true
                isValue = false
                index += 1
            } else if unit == .ascii("@") || unit == .ascii("!") {
                let wordEnd = nameEnd(text, from: index + 1, before: end)
                spans.append(HighlightSpan(range: index..<wordEnd, kind: .keyword))
                index = wordEnd
            } else if unit == .ascii("#") {
                let wordEnd = nameEnd(text, from: index + 1, before: end)
                if isValue, wordEnd > index + 1, text[index + 1..<wordEnd].allSatisfy(\.isHexDigit) {
                    spans.append(HighlightSpan(range: index..<wordEnd, kind: .number))
                }
                index = wordEnd
            } else if let numberEnd = LexicalHighlighter.numberEnd(text, at: index, in: range) {
                spans.append(HighlightSpan(range: index..<numberEnd, kind: .number))
                index = numberEnd
            } else if isNamePart(unit) {
                let wordEnd = nameEnd(text, from: index + 1, before: end)
                // -1px 의 빼기 기호는 이름이 아니다.
                if unit == .ascii("-"), index + 1 < end, text[index + 1].isDigit || text[index + 1] == .ascii(".") {
                    index += 1
                    continue
                }
                if let urlEnd = unquotedURLEnd(text, name: index..<wordEnd, before: end) {
                    spans.append(HighlightSpan(range: wordEnd + 1..<urlEnd, kind: .string))
                    index = urlEnd
                    continue
                }
                if depth > 0, wasStatementStart, isDeclaration(text, afterName: wordEnd, before: end) {
                    spans.append(HighlightSpan(range: index..<wordEnd, kind: .property))
                    isValue = true
                }
                index = wordEnd
            } else {
                index += 1
            }
        }
        return spans
    }

    /// `a:hover {` 같은 선택자와 `color: red;` 를 구분한다.
    private static func isDeclaration(_ text: [CodeUnit], afterName index: Int, before end: Int) -> Bool {
        var index = text.skippingSpaces(from: index, before: end)
        guard index < end, text[index] == .ascii(":") else { return false }
        while index < end {
            if text[index] == .ascii("{") { return false }
            if text[index] == .ascii(";") || text[index] == .ascii("}") { return true }
            index += 1
        }
        return true
    }

    /// `url(http://...)` 안의 `//` 나 `/*` 를 주석으로 보지 않도록 닫는 괄호 앞까지 한 번에 읽는다.
    private static func unquotedURLEnd(_ text: [CodeUnit], name: Range<Int>, before end: Int) -> Int? {
        guard text.string(name).lowercased() == "url", name.upperBound < end, text[name.upperBound] == .ascii("(") else {
            return nil
        }
        let start = name.upperBound + 1
        let first = text.skippingSpaces(from: start, before: end)
        guard first < end, text[first] != .ascii("\""), text[first] != .ascii("'") else { return nil }
        var index = start
        while index < end, text[index] != .ascii(")"), !text[index].isLineBreak { index += 1 }
        return index > start ? index : nil
    }

    private static func isNamePart(_ unit: CodeUnit) -> Bool { unit.isWord || unit == .ascii("-") }

    private static func nameEnd(_ text: [CodeUnit], from index: Int, before end: Int) -> Int {
        var index = index
        while index < end, isNamePart(text[index]) { index += 1 }
        return index
    }
}
