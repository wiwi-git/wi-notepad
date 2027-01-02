import NotepadCore
import Testing

@Suite("읽어 주기")
struct ReadingTests {
    private let yuna = Voice(id: "com.apple.voice.compact.ko-KR.Yuna", name: "Yuna", quality: .standard)
    private let premium = Voice(id: "com.apple.voice.premium.ko-KR.Yuna", name: "Yuna (Premium)", quality: .premium)
    private let eddy = Voice(id: "com.apple.eloquence.ko-KR.Eddy", name: "Eddy", quality: .standard)

    @Test("줄 단위로 나누고 읽을 글자가 없는 줄은 건너뛴다", arguments: [
        ("", []), (" \n---\n```", []), ("가\n\n나", ["가", "나"]),
        ("a\r\nb\rc", ["a", "b", "c"]), ("# 제목\n1", ["# 제목", "1"]),
    ] as [(String, [String])])
    func splitsText(text: String, expected: [String]) {
        #expect(PrepareReading()(text) == expected)
    }

    @Test("정한 위치부터 읽고, 낱말 가운데면 낱말 처음부터 읽는다", arguments: [
        (0, ["가나 다라", "마바"]), (1, ["가나 다라", "마바"]), (2, [" 다라", "마바"]),
        (3, ["다라", "마바"]), (4, ["다라", "마바"]), (5, ["마바"]), (7, ["마바"]),
        (8, []), (99, []), (-1, ["가나 다라", "마바"]),
    ] as [(Int, [String])])
    func startsFromOffset(offset: Int, expected: [String]) {
        #expect(PrepareReading()("가나 다라\n마바", from: offset) == expected)
    }

    @Test("글자 하나가 여러 단위여도 글자를 쪼개지 않는다")
    func keepsCharactersWhole() {
        // "👨‍👩‍👧"는 UTF-16으로 8단위, \r\n은 2단위다.
        #expect(PrepareReading()("a 👨‍👩‍👧x b", from: 5) == ["👨‍👩‍👧x b"])
        #expect(PrepareReading()("a\r\nb", from: 3) == ["b"])
    }

    @Test("고르지 않았으면 품질이 가장 좋은 음성, 같으면 유나를 쓴다")
    func picksDefaultVoice() {
        #expect(ReadingSettings.default.voice(from: [eddy, yuna, premium]) == premium)
        #expect(ReadingSettings.default.voice(from: [eddy, yuna]) == yuna)
        #expect(ReadingSettings.default.voice(from: [eddy]) == eddy)
        #expect(ReadingSettings.default.voice(from: []) == nil)
    }

    @Test("고른 음성을 쓰고, 지워졌으면 기본 음성으로 돌아간다")
    func usesChosenVoice() {
        let settings = ReadingSettings(voiceID: eddy.id, speed: .normal)
        #expect(settings.voice(from: [yuna, eddy, premium]) == eddy)
        #expect(settings.voice(from: [yuna, premium]) == premium)
    }

    @Test("바꾼 음성과 속도가 저장된다")
    func savesChanges() {
        let store = MemorySettings()
        let change = ChangeReading(store: store)
        #expect(change.current == .default)
        change(.voice(id: eddy.id))
        change(.speed(.fast))
        #expect(ChangeReading(store: store).current == ReadingSettings(voiceID: eddy.id, speed: .fast))
    }
}
