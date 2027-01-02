import NotepadCore
import Testing

final class MemorySettings: SettingsStore {
    var appearance: Appearance?
    func loadAppearance() -> Appearance? { appearance }
    func saveAppearance(_ appearance: Appearance) { self.appearance = appearance }

    var reading: ReadingSettings?
    func loadReading() -> ReadingSettings? { reading }
    func saveReading(_ settings: ReadingSettings) { reading = settings }
}

@Suite("커서 위치와 모습")
struct ViewingTests {
    @Test("줄과 칸을 센다", arguments: [
        ("", 0, 1, 1), ("abc", 2, 1, 3), ("a\nbc", 2, 2, 1), ("a\nbc", 4, 2, 3),
        ("a\r\nb", 3, 2, 1), ("a\rb", 2, 2, 1), ("a\n", 2, 2, 1), ("가나", 2, 1, 3),
        ("👨‍👩‍👧x", 8, 1, 2), ("abc", 99, 1, 4),
    ])
    func locatesCursor(text: String, offset: Int, line: Int, column: Int) {
        #expect(LocateCursor()(in: text, at: offset) == .init(line: line, column: column))
    }

    @Test("바꾼 모습이 저장된다")
    func changesAppearance() {
        let store = MemorySettings()
        let change = ChangeAppearance(store: store)
        #expect(change.current == .default)
        change(.font(name: "Courier", size: 20))
        change(.enlarge)
        change(.toggleWrapping)
        #expect(ChangeAppearance(store: store).current == Appearance(fontName: "Courier", fontSize: 21, wrapsLines: false))
        change(.shrink)
        #expect(change.current.fontSize == 20)
        change(.resetSize)
        #expect(change.current.fontSize == 14)
        #expect(change.current.fontName == "Courier")
    }

    @Test("글자 크기는 정해진 범위를 넘지 않는다")
    func clampsFontSize() {
        let change = ChangeAppearance(store: MemorySettings())
        #expect(change(.font(name: "Menlo-Regular", size: 500)).fontSize == Appearance.fontSizeRange.upperBound)
        #expect(change(.enlarge).fontSize == Appearance.fontSizeRange.upperBound)
        #expect(change(.font(name: "Menlo-Regular", size: 1)).fontSize == Appearance.fontSizeRange.lowerBound)
    }
}
