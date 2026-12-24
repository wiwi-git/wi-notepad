/// 규칙표에 따라 키워드·문자열·주석·숫자를 찾는 공통 분석기.
struct LexicalHighlighter {
    private let rules: LexicalRules
    /// 주석이나 문자열을 시작할 수 있는 글자인지. 대부분의 글자를 빨리 넘기기 위한 표.
    private let startsSymbol: [Bool]
    /// 첫 글자마다 키워드 길이를 비트로 적어 둔 표. 키워드일 수 없는 단어는 문자열로 만들지 않는다.
    private let keywordLengths: [UInt64]

    init(rules: LexicalRules) {
        self.rules = rules
        var table = [Bool](repeating: false, count: 128)
        let symbols = rules.lineComments + [rules.blockComment?.open ?? []] + rules.quotes.map(\.open)
            + rules.rawStringPrefixes
        for first in symbols.compactMap(\.first) { table[Int(first)] = true }
        startsSymbol = table
        var lengths = [UInt64](repeating: 0, count: 128)
        for keyword in rules.keywords {
            lengths[Int(keyword.utf16.first!)] |= 1 << UInt64(keyword.utf16.count)
        }
        keywordLengths = lengths
    }

    func highlight(_ text: [CodeUnit], in range: Range<Int>) -> [HighlightSpan] {
        var spans: [HighlightSpan] = []
        let end = range.upperBound
        var index = range.lowerBound
        /// 다음 줄부터 시작할 Bash heredoc을 닫는 단어
        var heredoc: (delimiter: [CodeUnit], stripsTabs: Bool)?
        /// 앞에 값이 있으면 `/` 는 나눗셈이고, 없으면 정규식의 시작이다.
        var followsValue = false

        while index < end {
            let unit = text[index]
            if let open = heredoc, unit.isLineBreak {
                heredoc = nil
                if let bodyEnd = heredocEnd(text, from: index, before: end, delimiter: open) {
                    spans.append(HighlightSpan(range: index..<bodyEnd, kind: .string))
                    index = bodyEnd
                    continue
                }
            }
            let mayStartSymbol = unit < 128 && startsSymbol[Int(unit)]
            if unit.isSpace {
                index += 1
            } else if mayStartSymbol, let commentEnd = commentEnd(text, at: index, in: range) {
                spans.append(HighlightSpan(range: index..<commentEnd, kind: .comment))
                index = commentEnd
            } else if mayStartSymbol,
                      let stringEnd = rawStringEnd(text, at: index, before: end)
                        ?? Self.quoteEnd(text, at: index, before: end, quotes: rules.quotes) {
                spans.append(HighlightSpan(range: index..<stringEnd, kind: .string))
                index = stringEnd
                followsValue = true
            } else if rules.hasRegexLiterals, unit == .ascii("/"), !followsValue,
                      let regexEnd = regexEnd(text, at: index, before: end) {
                spans.append(HighlightSpan(range: index..<regexEnd, kind: .string))
                index = regexEnd
                followsValue = true
            } else if rules.hasHeredocs, let open = heredocStart(text, at: index, before: end) {
                heredoc = (open.delimiter, open.stripsTabs)
                index = open.end
            } else if let numberEnd = Self.numberEnd(text, at: index, in: range, separator: rules.digitSeparator) {
                spans.append(HighlightSpan(range: index..<numberEnd, kind: .number))
                index = numberEnd
                followsValue = true
            } else if unit.isWord || rules.wordStarts.contains(unit) {
                let wordEnd = wordEnd(text, from: index + 1, before: end)
                let isKeyword = isKeyword(text, index..<wordEnd)
                if isKeyword {
                    spans.append(HighlightSpan(range: index..<wordEnd, kind: .keyword))
                }
                if rules.hasRegexLiterals {
                    followsValue = !isKeyword || Self.valueKeywords.contains(text.string(index..<wordEnd))
                }
                index = wordEnd
            } else if rules.escapesOutsideQuotes, unit == .ascii("\\") {
                index = min(index + 2, end)
            } else {
                // JSX의 </b> 도 정규식으로 보지 않는다.
                followsValue = [.ascii(")"), .ascii("]"), .ascii("}"), .ascii("<")].contains(unit)
                index += 1
            }
        }
        return spans
    }

    /// 키워드지만 값이라서 뒤의 `/` 가 나눗셈인 것
    private static let valueKeywords: Set<String> = ["this", "super", "null", "undefined", "true", "false"]

    /// 같은 줄에서 닫히지 않으면 정규식이 아니다.
    private func regexEnd(_ text: [CodeUnit], at start: Int, before end: Int) -> Int? {
        var index = start + 1
        var isInClass = false
        while index < end, !text[index].isLineBreak {
            switch text[index] {
            case .ascii("\\"): index += 1
            case .ascii("["): isInClass = true
            case .ascii("]"): isInClass = false
            case .ascii("/") where !isInClass:
                index += 1
                while index < end, text[index].isLetter { index += 1 }
                return index
            default: break
            }
            index += 1
        }
        return nil
    }

    private func rawStringEnd(_ text: [CodeUnit], at start: Int, before end: Int) -> Int? {
        for prefix in rules.rawStringPrefixes where text.matches(prefix, at: start, before: end) {
            var index = start + prefix.count
            while index < end, text[index] == .ascii("#") { index += 1 }
            guard index < end, text[index] == .ascii("\"") else { continue }
            let hashes = index - start - prefix.count
            let close = [.ascii("\"")] + [CodeUnit](repeating: .ascii("#"), count: hashes)
            index += 1
            while index < end {
                if text.matches(close, at: index, before: end) { return index + close.count }
                index += 1
            }
            return end
        }
        return nil
    }

    /// `<<EOF`, `<<-EOF`, `<<'EOF'`. `<<<` 와 `1 << 2` 는 아니다.
    private func heredocStart(
        _ text: [CodeUnit], at start: Int, before end: Int
    ) -> (delimiter: [CodeUnit], stripsTabs: Bool, end: Int)? {
        let less = CodeUnit.ascii("<")
        guard text.matches([less, less], at: start, before: end), start == 0 || text[start - 1] != less else { return nil }
        var index = start + 2
        let stripsTabs = index < end && text[index] == .ascii("-")
        if stripsTabs { index += 1 }
        while index < end, text[index] == 0x20 { index += 1 }
        let isQuoted = index < end && (text[index] == .ascii("'") || text[index] == .ascii("\""))
        if isQuoted { index += 1 }
        let nameStart = index
        while index < end, text[index].isWord { index += 1 }
        guard index > nameStart, !text[nameStart].isDigit else { return nil }
        let delimiter = Array(text[nameStart..<index])
        return (delimiter, stripsTabs, isQuoted ? min(index + 1, end) : index)
    }

    /// 닫는 단어만 있는 줄의 끝. 없으면 heredoc으로 보지 않는다.
    private func heredocEnd(
        _ text: [CodeUnit], from start: Int, before end: Int, delimiter: (delimiter: [CodeUnit], stripsTabs: Bool)
    ) -> Int? {
        var index = start
        while index < end {
            while index < end, text[index].isLineBreak { index += 1 }
            let lineEnd = text.endOfLine(from: index, before: end)
            if delimiter.stripsTabs { while index < lineEnd, text[index] == 0x09 { index += 1 } }
            if lineEnd - index == delimiter.delimiter.count, text.matches(delimiter.delimiter, at: index, before: lineEnd) {
                return lineEnd
            }
            index = lineEnd
        }
        return nil
    }

    private func isKeyword(_ text: [CodeUnit], _ range: Range<Int>) -> Bool {
        var first = text[range.lowerBound]
        if rules.ignoresCase, first.isLetter { first |= 0x20 }
        guard first < 128, range.count < 64, keywordLengths[Int(first)] & (1 << UInt64(range.count)) != 0 else {
            return false
        }
        let word = text.string(range)
        return rules.keywords.contains(rules.ignoresCase ? word.lowercased() : word)
    }

    private func wordEnd(_ text: [CodeUnit], from index: Int, before end: Int) -> Int {
        var index = index
        while index < end,
              text[index].isWord || rules.wordParts.contains(text[index]) || text[index] == .ascii("$") {
            index += 1
        }
        return index
    }

    private func commentEnd(_ text: [CodeUnit], at index: Int, in range: Range<Int>) -> Int? {
        let end = range.upperBound
        if rules.lineComments.contains(where: { text.matches($0, at: index, before: end) }) {
            let isInsideWord = index > range.lowerBound && !text[index - 1].isSpace && text[index - 1] != .ascii(";")
            if !(rules.lineCommentNeedsSpaceBefore && isInsideWord) {
                return text.endOfLine(from: index, before: end)
            }
        }
        guard let block = rules.blockComment, text.matches(block.open, at: index, before: end) else { return nil }
        var depth = 1
        var index = index + block.open.count
        while index < end {
            if text.matches(block.close, at: index, before: end) {
                depth -= 1
                index += block.close.count
                if depth == 0 { return index }
            } else if rules.nestsBlockComments, text.matches(block.open, at: index, before: end) {
                depth += 1
                index += block.open.count
            } else {
                index += 1
            }
        }
        return end
    }

    /// 문자열이 시작되면 끝 위치를 돌려준다. 닫지 않은 한 줄 문자열은 줄 끝까지, 여러 줄 문자열은 구간 끝까지다.
    static func quoteEnd(
        _ text: [CodeUnit], at start: Int, before end: Int, quotes: [LexicalRules.Quote]
    ) -> Int? {
        for quote in quotes where text.matches(quote.open, at: start, before: end) {
            if quote.singleCharacter {
                guard let end = singleCharacterEnd(text, at: start, before: end, quote: quote) else { continue }
                return end
            }
            var index = start + quote.open.count
            while index < end {
                if text[index].isLineBreak, !quote.multiline { return index }
                if quote.escape == .backslash, text[index] == .ascii("\\") {
                    // 한 줄 문자열은 줄 끝의 백슬래시를 지나 다음 줄로 넘어가지 않는다.
                    index += index + 1 < end && text[index + 1].isLineBreak ? 1 : 2
                } else if text.matches(quote.close, at: index, before: end) {
                    index += quote.close.count
                    guard quote.escape == .doubled, text.matches(quote.close, at: index, before: end) else { return index }
                    index += quote.close.count
                } else {
                    index += 1
                }
            }
            return end
        }
        return nil
    }

    private static func singleCharacterEnd(
        _ text: [CodeUnit], at start: Int, before end: Int, quote: LexicalRules.Quote
    ) -> Int? {
        var index = start + quote.open.count
        guard index < end, !text[index].isLineBreak else { return nil }
        if text[index] == .ascii("\\") {
            // '\n' 또는 '\u{1F600}'
            index += 2
            while index < end, !text[index].isLineBreak {
                if text.matches(quote.close, at: index, before: end) { return index + quote.close.count }
                index += 1
            }
            return nil
        }
        index += UTF16.isLeadSurrogate(text[index]) ? 2 : 1
        return text.matches(quote.close, at: index, before: end) ? index + quote.close.count : nil
    }

    static func numberEnd(
        _ text: [CodeUnit], at start: Int, in range: Range<Int>, separator: CodeUnit? = nil
    ) -> Int? {
        let end = range.upperBound
        let dot = CodeUnit.ascii(".")
        func isDigit(_ index: Int) -> Bool { index < end && text[index].isDigit }

        // .5 는 숫자지만 1..10 의 두 번째 점은 아니다.
        let startsWithDot = text[start] == dot && isDigit(start + 1)
            && (start == range.lowerBound || (text[start - 1] != dot && !text[start - 1].isWord))
        guard text[start].isDigit || startsWithDot else { return nil }

        let isHex = text[start] == .ascii("0") && start + 1 < end && text[start + 1] | 0x20 == .ascii("x")
        var hasDot = startsWithDot
        var index = start + 1
        while index < end {
            let unit = text[index]
            if unit.isLetter || unit.isDigit || unit == .ascii("_") {
                index += 1
            } else if unit == dot, !hasDot, isDigit(index + 1) {
                hasDot = true
                index += 1
            } else if unit == separator, index + 1 < end, text[index + 1].isHexDigit {
                index += 1
            } else if unit == .ascii("+") || unit == .ascii("-"),
                      !isHex, text[index - 1] | 0x20 == .ascii("e"), isDigit(index + 1) {
                index += 1
            } else {
                break
            }
        }
        return index
    }
}
