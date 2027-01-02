/// 읽어 주는 음성과 속도를 바꾸고 다음에도 쓰도록 저장한다.
public struct ChangeReading {
    public enum Change: Equatable, Sendable {
        case voice(id: String)
        case speed(ReadingSettings.Speed)
    }

    private let store: any SettingsStore

    public init(store: any SettingsStore) {
        self.store = store
    }

    public var current: ReadingSettings { store.loadReading() ?? .default }

    @discardableResult
    public func callAsFunction(_ change: Change) -> ReadingSettings {
        var settings = current
        switch change {
        case .voice(let id): settings.voiceID = id
        case .speed(let speed): settings.speed = speed
        }
        store.saveReading(settings)
        return settings
    }
}
