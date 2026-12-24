/// 언어 하나의 키워드, 문자열, 주석 모양.
struct LexicalRules: Sendable {
    struct Quote: Sendable {
        enum Escape: Sendable {
            case none
            case backslash
            /// SQL의 '' 처럼 닫는 기호를 두 번 쓰는 방식
            case doubled
        }

        let open: [CodeUnit]
        let close: [CodeUnit]
        let escape: Escape
        let multiline: Bool
        /// Rust의 'a 처럼 글자 하나를 감쌀 때만 문자열로 본다.
        let singleCharacter: Bool

        init(
            _ open: String,
            _ close: String? = nil,
            escape: Escape = .backslash,
            multiline: Bool = false,
            singleCharacter: Bool = false
        ) {
            self.open = Array(open.utf16)
            self.close = Array((close ?? open).utf16)
            self.escape = escape
            self.multiline = multiline
            self.singleCharacter = singleCharacter
        }
    }

    var keywords: Set<String>
    var ignoresCase = false
    var lineComments: [[CodeUnit]] = []
    /// Bash의 $# 처럼 단어 중간의 #을 주석으로 보지 않는다.
    var lineCommentNeedsSpaceBefore = false
    var blockComment: (open: [CodeUnit], close: [CodeUnit])?
    var nestsBlockComments = false
    /// 앞에 있는 것부터 확인하므로 긴 기호를 먼저 적는다.
    var quotes: [Quote]
    /// 이름의 첫 글자로도 쓸 수 있는 기호
    var wordStarts: Set<CodeUnit> = []
    /// 이름 중간에 올 수 있는 기호
    var wordParts: Set<CodeUnit> = []
    /// C++의 1'000 처럼 숫자 사이에 올 수 있는 기호
    var digitSeparator: CodeUnit?
    /// Rust의 r#"..."# 처럼 # 개수를 맞춰 닫는 문자열의 앞글자
    var rawStringPrefixes: [[CodeUnit]] = []
    /// JavaScript의 /정규식/
    var hasRegexLiterals = false
    /// Bash의 <<EOF
    var hasHeredocs = false
    /// 문자열 밖에서도 백슬래시가 다음 글자의 뜻을 없앤다.
    var escapesOutsideQuotes = false

    init(_ keywords: String, quotes: [Quote]) {
        self.keywords = Set(keywords.split(whereSeparator: \.isWhitespace).map(String.init))
        self.quotes = quotes
    }

    func with(_ change: (inout LexicalRules) -> Void) -> LexicalRules {
        var copy = self
        change(&copy)
        return copy
    }

    /// `//` 와 `/* */` 주석을 쓰는 언어
    func withSlashComments(nested: Bool = false) -> LexicalRules {
        with {
            $0.lineComments = [Array("//".utf16)]
            $0.blockComment = (Array("/*".utf16), Array("*/".utf16))
            $0.nestsBlockComments = nested
        }
    }
}
