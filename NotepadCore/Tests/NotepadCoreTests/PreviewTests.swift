import Foundation
import NotepadCore
import Testing

@Suite("보기 모드")
struct PreviewTests {
    private func body(_ markdown: String) -> String {
        let page = RenderPreview()(markdown, fileName: "a.md", stylesheet: "")
        let start = page.range(of: "<body>")!.upperBound
        return String(page[start..<page.range(of: "</body>", options: .backwards)!.lowerBound])
            .replacing("\n", with: "")
    }

    @Test("마크다운을 태그로 바꾼다", arguments: [
        ("# 제목\n\n글 **굵게** *기울임* ~~취소~~ `a<b`",
         "<h1>제목</h1><p>글 <strong>굵게</strong> <em>기울임</em> <del>취소</del> <code>a&lt;b</code></p>"),
        ("- 하나\n  - 안쪽\n- 둘",
         "<ul><li value=\"1\"><p>하나</p><ul><li value=\"1\"><p>안쪽</p></li></ul></li><li value=\"2\"><p>둘</p></li></ul>"),
        ("3. 셋\n4. 넷", "<ol><li value=\"3\"><p>셋</p></li><li value=\"4\"><p>넷</p></li></ol>"),
        ("- [ ] 할 일\n- [x] 끝",
         "<ul><li value=\"1\"><p><input type=\"checkbox\" disabled> 할 일</p></li>"
            + "<li value=\"2\"><p><input type=\"checkbox\" disabled checked> 끝</p></li></ul>"),
        ("> 인용\n\n---\n\n끝", "<blockquote><p>인용</p></blockquote><hr><p>끝</p>"),
        ("[링크](https://a.com?x=1&y=2)", "<p><a href=\"https://a.com?x=1&amp;y=2\">링크</a></p>"),
        ("| a | b |\n|---|--:|\n| 1 | |\n| | 2 |",
         "<table><tr><th>a</th><th style=\"text-align:right\">b</th></tr>"
            + "<tr><td>1</td><td style=\"text-align:right\"></td></tr>"
            + "<tr><td></td><td style=\"text-align:right\">2</td></tr></table>"),
        ("```java\nint a = 1; // <b>\n```",
         "<pre><code><span class=\"keyword\">int</span> a = <span class=\"number\">1</span>; "
            + "<span class=\"comment\">// &lt;b&gt;</span></code></pre>"),
    ])
    func markdown(source: String, expected: String) {
        #expect(body(source) == expected)
    }

    @Test("HTML 메모는 그대로 보여 준다")
    func html() {
        let render = RenderPreview()
        #expect(render("<p>a</p>", fileName: "a.HTML", stylesheet: "x") == "<p>a</p>")
        #expect(render("\n<!DOCTYPE html><p>a", fileName: nil, stylesheet: "x") == "\n<!DOCTYPE html><p>a")
        #expect(render("<!DOCTYPE html>", fileName: "a.md", stylesheet: "x").contains("<body>"))
    }
}
