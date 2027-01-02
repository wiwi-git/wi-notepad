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
