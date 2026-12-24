/// 커서가 몇 번째 줄, 몇 번째 칸에 있는지 찾는다.
public struct LocateCursor: Sendable {
    public struct Position: Equatable, Sendable {
        public let line: Int
        public let column: Int

        public init(line: Int, column: Int) {
            self.line = line
            self.column = column
        }
    }

    public init() {}

    /// - Parameter offset: UTF-16 단위 위치
    public func callAsFunction(in text: String, at offset: Int) -> Position {
        let units = text.codeUnits
        let end = min(max(offset, 0), units.count)
        var line = 1
        var lineStart = 0
        var index = 0
        while index < end {
            if units[index].isLineBreak {
                if units.matches([.carriageReturn, .lineFeed], at: index, before: end) { index += 1 }
                line += 1
                lineStart = index + 1
            }
            index += 1
        }
        return Position(line: line, column: units.string(lineStart..<end).count + 1)
    }
}
