import AppKit
import RichTextFile
import Testing

@Suite("RTF에서 글 꺼내기")
struct RichTextTests {
    @Test("RTF 원문이 아니라 글만 나온다", arguments: [
        (#"{\rtf1\ansi {\b bold} and {\i italic}\par}"#, "bold and italic\n"),
        // 옛 한글 RTF: CP949 바이트를 \'xx로 적는다
        (#"{\rtf1\ansi\ansicpg949{\fonttbl{\f0\fcharset129 Batang;}}\f0 \'be\'c8\'b3\'e7}"#, "안녕"),
        (#"{\rtf1\ansi\uc0 \u50504\u45397}"#, "안녕"),
        // 문단 안 줄바꿈도 보통 줄바꿈이 된다
        (#"{\rtf1\ansi a\line b\par c}"#, "a\nb\nc"),
        (#"{\rtf1\ansi \{ \\ \}}"#, #"{ \ }"#),
        (#"{\rtf1\ansi}"#, ""),
    ])
    func extractsText(rtf: String, expected: String) throws {
        let data = Data(rtf.utf8)
        #expect(RichText.isRTF(data))
        #expect(try RichText.plainText(fromRTF: data) == expected)
    }

    @Test("맥에서 저장한 RTF의 한글과 이모지가 유지된다")
    func roundTrip() throws {
        let text = "안녕 굵게 😀\n둘째 줄"
        let styled = NSAttributedString(string: text, attributes: [.font: NSFont.boldSystemFont(ofSize: 20)])
        let data = try styled.data(
            from: NSRange(location: 0, length: styled.length),
            documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]
        )
        #expect(try RichText.plainText(fromRTF: data) == text)
    }

    @Test("그림 자리에 보이지 않는 글자를 남기지 않는다")
    func removesAttachmentCharacter() throws {
        let data = Data(#"{\rtf1\ansi\uc0 a\u65532 b}"#.utf8)
        #expect(try RichText.plainText(fromRTF: data) == "ab")
    }

    @Test("RTF가 아닌 파일은 이름과 상관없이 일반 텍스트로 둔다", arguments: [
        "", "안녕", #"{\rt"#, "{\"rtf\": 1}", #"글 {\rtf1 예시}"#,
    ])
    func ignoresPlainText(text: String) {
        #expect(!RichText.isRTF(Data(text.utf8)))
    }

    @Test("깨진 RTF는 빈 메모로 열지 않고 오류를 낸다")
    func rejectsBrokenFile() {
        #expect(throws: (any Error).self) {
            try RichText.plainText(fromRTF: Data(#"{\rtf1 broken""#.utf8))
        }
    }
}
