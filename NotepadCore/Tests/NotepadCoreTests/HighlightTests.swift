import NotepadCore
import Testing

/// 코드 블록 안쪽에서 색칠된 글자를 종류별로 모은다.
private func highlighted(_ language: String, _ code: String) -> [HighlightSpan.Kind: [String]] {
    let text = "```\(language)\n\(code)\n```"
    let units = Array(text.utf16)
    var found: [HighlightSpan.Kind: [String]] = [:]
    var previousEnd = 0
    for span in HighlightCode()(text).spans {
        #expect(span.range.lowerBound >= previousEnd, "범위가 겹치거나 순서가 틀림")
        previousEnd = span.range.upperBound
        guard span.kind != .fence else { continue }
        found[span.kind, default: []].append(String(decoding: units[span.range], as: UTF16.self))
    }
    return found
}

@Suite("코드 블록 찾기")
struct CodeBlockTests {
    private func blocks(_ text: String) -> [(String?, String)] {
        let units = Array(text.utf16)
        return HighlightCode()(text).blocks.map { ($0.language, String(decoding: units[$0.contentRange], as: UTF16.self)) }
    }

    @Test func severalBlocks() {
        let found = blocks("글\n```java\nint a;\n```\n가운데\n```\nx\n```\n끝")
        #expect(found.map(\.0) == ["java", nil])
        #expect(found.map(\.1) == ["int a;\n", "x\n"])
    }

    @Test func unclosedBlockRunsToTheEnd() {
        let text = "a\n```sql\nselect 1\n끝"
        #expect(blocks(text).map(\.1) == ["select 1\n끝"])
        #expect(HighlightCode()(text).blocks[0].closingFence == nil)
        #expect(blocks("```").count == 1)
    }

    @Test func windowsLineEndings() {
        #expect(blocks("```java\r\nint a;\r\n```\r\n글").map(\.1) == ["int a;\r\n"])
    }

    @Test func linesThatAreNotFences() {
        #expect(blocks("글 ```java\n").isEmpty)
        #expect(blocks("``java\n").isEmpty)
        #expect(blocks("```한 줄 코드```\n글").isEmpty)
        #expect(blocks("```\n```java\n```").map(\.1) == ["```java\n"])
    }

    @Test func textOutsideBlocksIsNotColored() {
        #expect(HighlightCode()("return \"a\" 1").spans.isEmpty)
    }
}

@Suite("언어별 색칠")
struct LanguageTests {
    struct Sample: Sendable {
        let names: [String]
        let code: String
        var keywords: [String] = []
        var strings: [String] = []
        var comments: [String] = []
        var numbers: [String] = []
        var tags: [String] = []
        var properties: [String] = []
    }

    static let samples: [Sample] = [
        Sample(names: ["java"], code: #"return "if \" x" + 'c' + 1_000L; // class"#,
               keywords: ["return"], strings: [#""if \" x""#, "'c'"], comments: ["// class"], numbers: ["1_000L"]),
        Sample(names: ["java"], code: "/* int\n */ String s = \"\"\"\n int\n\"\"\"; double d = 1.5e-3;",
               keywords: ["double"], strings: ["\"\"\"\n int\n\"\"\""], comments: ["/* int\n */"], numbers: ["1.5e-3"]),
        Sample(names: ["kotlin", "kt", "kts"], code: "/* a /* b */ val */ val x = \"\"\"fun\"\"\" + 'c' + 0xFF",
               keywords: ["val"], strings: ["\"\"\"fun\"\"\"", "'c'"], comments: ["/* a /* b */ val */"], numbers: ["0xFF"]),
        Sample(names: ["javascript", "js", "jsx"], code: "const $if = `a\nlet` + 'b' + .5 // new",
               keywords: ["const"], strings: ["`a\nlet`", "'b'"], comments: ["// new"], numbers: [".5"]),
        Sample(names: ["typescript", "ts", "tsx"], code: "interface A { b: string } /* let */ let c = \"d\" + 1",
               keywords: ["interface", "string", "let"], strings: ["\"d\""], comments: ["/* let */"], numbers: ["1"]),
        Sample(names: ["sql"], code: "SELECT * from t WHERE a = 'it''s and' AND b > 10 -- order by",
               keywords: ["SELECT", "from", "WHERE", "AND"], strings: ["'it''s and'"], comments: ["-- order by"], numbers: ["10"]),
        Sample(names: ["python", "py"], code: "def f(): # if\n    '''return\n    x''' + f\"for\" + 3.14",
               keywords: ["def"], strings: ["'''return\n    x'''", "\"for\""], comments: ["# if"], numbers: ["3.14"]),
        Sample(names: ["bash", "sh", "zsh", "shell"], code: "if [ $# -gt 2 ]; then echo \"done\" 'fi' it\\'s; fi # exit",
               keywords: ["if", "then", "echo", "fi"], strings: ["\"done\"", "'fi'"], comments: ["# exit"], numbers: ["2"]),
        Sample(names: ["json"], code: #"{"a" : "b", "c": [-1.5e+3, true, null]}"#,
               keywords: ["true", "null"], strings: [#""b""#], numbers: ["1.5e+3"], properties: [#""a""#, #""c""#]),
        Sample(names: ["html"], code: "<!-- <b> --><a href=\"x>y\" hidden>if 1</a>",
               strings: ["\"x>y\""], comments: ["<!-- <b> -->"], tags: ["<a", ">", "</a", ">"], properties: ["href", "hidden"]),
        Sample(names: ["html"], code: "<script>let a = 1 < 2</script><style>p { color: red }</style>",
               keywords: ["let"], numbers: ["1", "2"],
               tags: ["<script", ">", "</script", ">", "<style", ">", "</style", ">"], properties: ["color"]),
        Sample(names: ["css"], code: "@media (x) { #fff a:hover { color: #fff; margin: -1.5px \"a;b\" !important } } /* top: 1 */",
               keywords: ["@media", "!important"], strings: ["\"a;b\""], comments: ["/* top: 1 */"],
               numbers: ["#fff", "1.5px"], properties: ["color", "margin"]),
        Sample(names: ["swift"], code: "let a = #\"if \"b\"\"# + \"\"\"\nvar\n\"\"\" // func\n0b11",
               keywords: ["let"], strings: ["#\"if \"b\"\"#", "\"\"\"\nvar\n\"\"\""], comments: ["// func"], numbers: ["0b11"]),
        Sample(names: ["rust", "rs"], code: "fn f<'a>(x: &'a str) { 'c'; '\\n'; r#\"let \"x\"\"#; 0..10 } // mut",
               keywords: ["fn", "str"], strings: ["'c'", "'\\n'", "r#\"let \"x\"\"#"], comments: ["// mut"], numbers: ["0", "10"]),
        Sample(names: ["go", "golang"], code: "func f() { x := `a\\` + \"var\" + 'r' + 7 } // if",
               keywords: ["func"], strings: ["`a\\`", "\"var\"", "'r'"], comments: ["// if"], numbers: ["7"]),
        Sample(names: ["c", "h"], code: "#include \"a.h\"\nint x = 0x1F; /* return */ char c = 'a';",
               keywords: ["#include", "int", "char"], strings: ["\"a.h\"", "'a'"], comments: ["/* return */"], numbers: ["0x1F"]),
        Sample(names: ["cpp", "c++", "cc", "hpp"], code: "auto s = R\"(new \"x\")\"; class A {}; 1'000 // int",
               keywords: ["auto", "class"], strings: ["R\"(new \"x\")\""], comments: ["// int"], numbers: ["1'000"]),
        Sample(names: ["csharp", "c#", "cs"], code: "var p = @\"C:\\\"; var q = $\"if {x}\"; 1.5m // new",
               keywords: ["var", "var"], strings: ["@\"C:\\\"", "$\"if {x}\""], comments: ["// new"], numbers: ["1.5m"]),
        // 문자열이 블록 끝까지 번지기 쉬운 모양들
        Sample(names: ["bash"], code: "cat <<'EOF' | if\nDon't stop\nEOF\necho $'it\\'s' $((1 << 2)) <<< x",
               keywords: ["if", "echo"], strings: ["\nDon't stop\nEOF", "$'it\\'s'"], numbers: ["1", "2"]),
        Sample(names: ["csharp"], code: "var a = $\"\"\"\n\"if\" {x}\n\"\"\"; int b",
               keywords: ["var", "int"], strings: ["$\"\"\"\n\"if\" {x}\n\"\"\""]),
        Sample(names: ["js", "ts"], code: "s.replace(/`[/*]\\//g, 1); a / b / 2; return /\"/ // new",
               keywords: ["return"], strings: ["/`[/*]\\//g", "/\"/"], comments: ["// new"], numbers: ["1", "2"]),
        Sample(names: ["jsx"], code: "<b>x</b><i>y</i>; let z", keywords: ["let"]),
        Sample(names: ["rust"], code: "br\"C:\\\" r###\"a\"##b\"### let",
               keywords: ["let"], strings: ["br\"C:\\\"", "r###\"a\"##b\"###"]),
        Sample(names: ["css"], code: "p { background: url(http://x.com/*a); color: red }",
               strings: ["http://x.com/*a"], properties: ["background", "color"]),
        Sample(names: ["", "모르는언어"], code: "return \"a\" 'b' don't 12 // x",
               strings: ["\"a\"", "'b'"], numbers: ["12"]),
    ]

    @Test("종류별로 구분하고, 문자열과 주석 안은 키워드로 보지 않는다", arguments: samples)
    func colors(sample: Sample) {
        for name in sample.names + sample.names.map({ $0.uppercased() }) {
            let found = highlighted(name, sample.code)
            #expect(found[.keyword] ?? [] == sample.keywords, "\(name)")
            #expect(found[.string] ?? [] == sample.strings, "\(name)")
            #expect(found[.comment] ?? [] == sample.comments, "\(name)")
            #expect(found[.number] ?? [] == sample.numbers, "\(name)")
            #expect(found[.tag] ?? [] == sample.tags, "\(name)")
            #expect(found[.property] ?? [] == sample.properties, "\(name)")
        }
    }

    @Test("닫지 않은 문자열은 그 줄에서 끝난다")
    func unclosedString() {
        let found = highlighted("java", "a = \"abc\\\nint b;")
        #expect(found[.string] == ["\"abc\\"])
        #expect(found[.keyword] == ["int"])
    }

    @Test("입력 중간의 어떤 글이든 범위 안에서 끝난다", arguments: samples)
    func everyPrefixIsSafe(sample: Sample) {
        for name in sample.names {
            let text = Array("```\(name)\n\(sample.code)".utf16)
            for length in 0...text.count {
                let prefix = String(decoding: text[..<length], as: UTF16.self)
                let limit = prefix.utf16.count
                #expect(HighlightCode()(prefix).spans.allSatisfy { !$0.range.isEmpty && $0.range.upperBound <= limit })
            }
        }
    }
}
