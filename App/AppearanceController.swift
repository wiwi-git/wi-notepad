import AppKit
import NotepadCore

/// 보기 설정을 바꾸고 열린 모든 창에 알린다.
final class AppearanceController {
    static let shared = AppearanceController(store: UserDefaultsSettings())
    static let didChange = Notification.Name("AppearanceControllerDidChange")

    private let changeAppearance: ChangeAppearance
    private(set) var current: Appearance

    init(store: any SettingsStore) {
        changeAppearance = ChangeAppearance(store: store)
        current = changeAppearance.current
    }

    /// 저장된 글꼴이 맥에서 지워졌으면 시스템 고정폭 글꼴을 쓴다.
    var font: NSFont {
        NSFont(name: current.fontName, size: current.fontSize)
            ?? .monospacedSystemFont(ofSize: current.fontSize, weight: .regular)
    }

    var textAttributes: [NSAttributedString.Key: Any] {
        [.font: font, .foregroundColor: NSColor.textColor]
    }

    func apply(_ change: ChangeAppearance.Change) {
        current = changeAppearance(change)
        NotificationCenter.default.post(name: Self.didChange, object: self)
    }
}

struct UserDefaultsSettings: SettingsStore {
    private enum Key {
        static let fontName = "fontName"
        static let fontSize = "fontSize"
        static let wrapsLines = "wrapsLines"
        static let voiceID = "readingVoice"
        static let speed = "readingSpeed"
    }

    private let defaults = UserDefaults.standard

    func loadAppearance() -> Appearance? {
        guard let fontName = defaults.string(forKey: Key.fontName) else { return nil }
        return Appearance(
            fontName: fontName,
            fontSize: defaults.double(forKey: Key.fontSize),
            wrapsLines: defaults.bool(forKey: Key.wrapsLines)
        )
    }

    func saveAppearance(_ appearance: Appearance) {
        defaults.set(appearance.fontName, forKey: Key.fontName)
        defaults.set(appearance.fontSize, forKey: Key.fontSize)
        defaults.set(appearance.wrapsLines, forKey: Key.wrapsLines)
    }

    func loadReading() -> ReadingSettings? {
        guard let speed = defaults.string(forKey: Key.speed).flatMap(ReadingSettings.Speed.init) else { return nil }
        return ReadingSettings(voiceID: defaults.string(forKey: Key.voiceID), speed: speed)
    }

    func saveReading(_ settings: ReadingSettings) {
        defaults.set(settings.voiceID, forKey: Key.voiceID)
        defaults.set(settings.speed.rawValue, forKey: Key.speed)
    }
}
