/// 코드 블록에 적을 수 있는 언어. 대부분은 규칙표 하나로 색칠하고, 구조가 다른 언어만 따로 처리한다.
enum Language {
    case rules(LexicalRules)
    case json
    case css
    case html

    /// 없거나 모르는 이름이면 문자열과 숫자만 구분하는 규칙을 쓴다.
    static func named(_ name: String?) -> Language {
        name.flatMap { byName[$0.lowercased()] } ?? .rules(.unknown)
    }

    func highlight(_ text: [CodeUnit], in range: Range<Int>) -> [HighlightSpan] {
        switch self {
        case .rules(let rules): LexicalHighlighter(rules: rules).highlight(text, in: range)
        case .json: JSONHighlighter.highlight(text, in: range)
        case .css: CSSHighlighter.highlight(text, in: range)
        case .html: HTMLHighlighter.highlight(text, in: range)
        }
    }

    /// 새 언어는 규칙을 만들고 여기에 이름을 추가한다.
    private static let byName: [String: Language] = {
        let languages: [([String], Language)] = [
            (["java"], .rules(.java)),
            (["kotlin", "kt", "kts"], .rules(.kotlin)),
            (["javascript", "js", "jsx"], .rules(.javaScript)),
            (["typescript", "ts", "tsx"], .rules(.typeScript)),
            (["sql"], .rules(.sql)),
            (["python", "py"], .rules(.python)),
            (["bash", "sh", "zsh", "shell"], .rules(.bash)),
            (["json"], .json),
            (["html"], .html),
            (["css"], .css),
            (["swift"], .rules(.swift)),
            (["rust", "rs"], .rules(.rust)),
            (["go", "golang"], .rules(.go)),
            (["c", "h"], .rules(.c)),
            (["cpp", "c++", "cc", "hpp"], .rules(.cpp)),
            (["csharp", "c#", "cs"], .rules(.cSharp)),
        ]
        return Dictionary(uniqueKeysWithValues: languages.flatMap { names, language in names.map { ($0, language) } })
    }()
}
