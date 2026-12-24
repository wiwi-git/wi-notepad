/// 글꼴, 글자 크기, 자동 줄바꿈을 바꾸고 다음에도 쓰도록 저장한다.
public struct ChangeAppearance {
    public enum Change: Equatable, Sendable {
        case font(name: String, size: Double)
        case enlarge
        case shrink
        case resetSize
        case toggleWrapping
    }

    private let store: any SettingsStore

    public init(store: any SettingsStore) {
        self.store = store
    }

    public var current: Appearance { store.loadAppearance() ?? .default }

    @discardableResult
    public func callAsFunction(_ change: Change) -> Appearance {
        var appearance = current
        switch change {
        case .font(let name, let size):
            appearance.fontName = name
            appearance.fontSize = size
        case .enlarge: appearance.fontSize += 1
        case .shrink: appearance.fontSize -= 1
        case .resetSize: appearance.fontSize = Appearance.defaultFontSize
        case .toggleWrapping: appearance.wrapsLines.toggle()
        }
        store.saveAppearance(appearance)
        return appearance
    }
}
