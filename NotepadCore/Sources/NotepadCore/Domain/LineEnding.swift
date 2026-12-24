public enum LineEnding: String, CaseIterable, Sendable {
    case lf = "\n"
    case crlf = "\r\n"
    case cr = "\r"

    /// 글에서 가장 많이 쓰인 줄바꿈. 줄바꿈이 없으면 LF.
    static func dominant(in text: String) -> LineEnding {
        var counts: [LineEnding: Int] = [:]
        var previousWasCR = false
        for unit in text.utf16 {
            if unit == .lineFeed {
                counts[previousWasCR ? .crlf : .lf, default: 0] += 1
            } else if previousWasCR {
                counts[.cr, default: 0] += 1
            }
            previousWasCR = unit == .carriageReturn
        }
        if previousWasCR { counts[.cr, default: 0] += 1 }

        var best = LineEnding.lf
        for ending in allCases where counts[ending, default: 0] > counts[best, default: 0] {
            best = ending
        }
        return best
    }

    /// 넣으려는 글의 줄바꿈을 모두 이 방식으로 맞춘다.
    public func applied(to text: String) -> String {
        let unified = text
            .replacing("\r\n", with: "\n")
            .replacing("\r", with: "\n")
        return self == .lf ? unified : unified.replacing("\n", with: rawValue)
    }
}
