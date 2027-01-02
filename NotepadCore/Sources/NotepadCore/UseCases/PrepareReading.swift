/// 글을 소리 내어 읽을 줄 단위로 나눈다. 빈 줄과 기호뿐인 줄(``` 나 ---)은 건너뛴다.
public struct PrepareReading {
    public init() {}

    public func callAsFunction(_ text: String) -> [String] {
        text.split(whereSeparator: \.isNewline)
            .filter { $0.contains { $0.isLetter || $0.isNumber } }
            .map(String.init)
    }
}
