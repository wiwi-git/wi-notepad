/// 글을 소리 내어 읽을 줄 단위로 나눈다. 빈 줄과 기호뿐인 줄(``` 나 ---)은 건너뛴다.
public struct PrepareReading {
    public init() {}

    public func callAsFunction(_ text: String) -> [String] {
        text.split(whereSeparator: \.isNewline)
            .filter { $0.contains { $0.isLetter || $0.isNumber } }
            .map(String.init)
    }

    /// 정한 위치부터 끝까지 읽는다. 낱말 가운데면 그 낱말의 처음부터 읽는다.
    /// - Parameter offset: UTF-16 단위 위치
    public func callAsFunction(_ text: String, from offset: Int) -> [String] {
        var start = String.Index(utf16Offset: min(max(offset, 0), text.utf16.count), in: text)
        // 여러 단위로 된 글자의 가운데면 그 글자의 처음으로 맞춘다.
        if start < text.endIndex { start = text.index(before: text.index(after: start)) }
        if start < text.endIndex, !text[start].isWhitespace {
            while start > text.startIndex, !text[text.index(before: start)].isWhitespace {
                start = text.index(before: start)
            }
        }
        return self(String(text[start...]))
    }
}
