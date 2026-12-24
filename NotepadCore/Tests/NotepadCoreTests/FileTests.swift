import Foundation
import NotepadCore
import Testing

private let bom8 = Data([0xEF, 0xBB, 0xBF])
/// CP949로 쓴 "안녕"
private let cp949Hello = Data([0xBE, 0xC8, 0xB3, 0xE7])

@Suite("메모 열기와 저장")
struct FileTests {
    static let files: [(Data, String, FileEncoding)] = [
        (Data(), "", .utf8),
        (Data("안녕 hello 😀".utf8), "안녕 hello 😀", .utf8),
        (bom8 + Data("안녕".utf8), "안녕", .utf8WithBOM),
        (Data([0xFF, 0xFE, 0x48, 0xC5]), "안", .utf16LittleEndian),
        (Data([0xFE, 0xFF, 0xC5, 0x48]), "안", .utf16BigEndian),
        (cp949Hello, "안녕", .cp949),
        // 완성형에 없고 CP949 확장에만 있는 글자
        (Data([0x8C, 0x63]), "똠", .cp949),
        // Foundation 변환에 빠져 있는 글자
        (Data([0x31, 0xA2, 0xE6, 0xB0, 0xA1, 0xA2, 0xE7]), "1€가®", .cp949),
    ]

    @Test("인코딩을 알아보고, 그대로 저장하면 바이트가 같다", arguments: files)
    func roundTrip(data: Data, text: String, encoding: FileEncoding) throws {
        let memo = try OpenMemo()(data)
        #expect(memo.text == text)
        #expect(memo.format.encoding == encoding)
        #expect(try SaveMemo()(memo) == data)
    }

    @Test("줄바꿈이 섞여 있어도 유지하고, 가장 많은 방식을 새 줄바꿈에 쓴다", arguments: [
        ("a\nb\n", LineEnding.lf), ("a\r\nb\r\n", .crlf), ("a\rb\r", .cr),
        ("a\r\nb\r\nc\n", .crlf), ("a\nb\nc\r\n", .lf), ("a", .lf), ("a\r\nb\n", .lf),
    ])
    func lineEndings(text: String, expected: LineEnding) throws {
        let memo = try OpenMemo()(Data(text.utf8))
        #expect(memo.format.lineEnding == expected)
        #expect(try SaveMemo()(memo) == Data(text.utf8))
    }

    @Test("넣는 글의 줄바꿈을 파일에 맞춘다")
    func normalizesInsertedText() {
        #expect(LineEnding.crlf.applied(to: "a\nb\r\nc\rd") == "a\r\nb\r\nc\r\nd")
        #expect(LineEnding.lf.applied(to: "a\r\nb\rc") == "a\nb\nc")
        #expect(LineEnding.cr.applied(to: "a\r\nb\n\nc") == "a\rb\r\rc")
    }

    @Test("CP949로 저장할 수 없는 글자를 알려 준다")
    func unsupportedCharacters() throws {
        var memo = try OpenMemo()(cp949Hello)
        memo.text += "😀"
        #expect(throws: SaveMemo.Failure.unsupportedCharacters(.cp949)) { try SaveMemo()(memo) }
        memo.format.encoding = .utf8
        #expect(try SaveMemo()(memo) == Data("안녕😀".utf8))
    }

    @Test("CP949에서 조용히 사라지는 글자도 알려 준다", arguments: ["\u{115F}가", "가\u{1160}", "\u{200B}가"])
    func silentlyDroppedCharacters(text: String) {
        let memo = Memo(text: text, format: FileFormat(encoding: .cp949, lineEnding: .lf))
        #expect(throws: SaveMemo.Failure.unsupportedCharacters(.cp949)) { try SaveMemo()(memo) }
    }

    @Test("텍스트가 아닌 파일은 열지 않는다", arguments: [
        Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00]),
        Data([0x61, 0x00, 0x62]),
        Data([0xFF, 0xFF, 0xFF]),
        Data([0xFF, 0xFE, 0x61]),
        Data([0xFF, 0xFE, 0x00, 0xD8]),
    ])
    func rejectsBinary(data: Data) {
        #expect(throws: OpenMemo.Failure.notText) { try OpenMemo()(data) }
    }

    @Test("새 메모는 UTF-8과 LF로 저장된다")
    func newMemo() throws {
        #expect(try SaveMemo()(Memo(text: "가\n")) == Data("가\n".utf8))
    }
}
