/// 백틱 세 개 줄로 시작해 백틱 세 개 줄로 끝나는 구간. 위치는 모두 UTF-16 단위.
public struct CodeBlock: Equatable, Sendable {
    public let language: String?
    /// 백틱 줄까지 포함한 전체 구간
    public let range: Range<Int>
    public let contentRange: Range<Int>
    public let openingFence: Range<Int>
    /// 아직 닫지 않았으면 nil
    public let closingFence: Range<Int>?

    static func find(in text: [CodeUnit]) -> [CodeBlock] {
        var blocks: [CodeBlock] = []
        var opening: (fence: Range<Int>, contentStart: Int, language: String?)?
        var lineStart = 0

        while lineStart < text.count {
            let lineEnd = text.endOfLine(from: lineStart, before: text.count)
            var next = lineEnd
            if next < text.count {
                next += text.matches([.carriageReturn, .lineFeed], at: next, before: text.count) ? 2 : 1
            }

            if let info = fenceInfo(text, lineStart..<lineEnd) {
                if let open = opening {
                    if info.isEmpty {
                        blocks.append(CodeBlock(
                            language: open.language,
                            range: open.fence.lowerBound..<lineEnd,
                            contentRange: open.contentStart..<lineStart,
                            openingFence: open.fence,
                            closingFence: lineStart..<lineEnd
                        ))
                        opening = nil
                    }
                } else if !info.contains("`") {
                    let language = info.split(whereSeparator: \.isWhitespace).first.map(String.init)
                    opening = (lineStart..<lineEnd, next, language)
                }
            }
            lineStart = next
        }

        if let open = opening {
            blocks.append(CodeBlock(
                language: open.language,
                range: open.fence.lowerBound..<text.count,
                contentRange: open.contentStart..<text.count,
                openingFence: open.fence,
                closingFence: nil
            ))
        }
        return blocks
    }

    /// 백틱 세 개로 시작하는 줄이면 그 뒤의 글을 돌려준다.
    private static func fenceInfo(_ text: [CodeUnit], _ line: Range<Int>) -> String? {
        guard text.matches([.backtick, .backtick, .backtick], at: line.lowerBound, before: line.upperBound) else {
            return nil
        }
        let info = text.string(line.lowerBound + 3..<line.upperBound)
        return info.allSatisfy(\.isWhitespace) ? "" : info
    }
}
