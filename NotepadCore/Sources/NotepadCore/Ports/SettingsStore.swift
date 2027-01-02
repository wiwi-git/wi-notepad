/// 앱을 다시 켜도 남는 설정 저장소.
public protocol SettingsStore {
    /// 저장한 적이 없으면 nil
    func loadAppearance() -> Appearance?
    func saveAppearance(_ appearance: Appearance)
    /// 저장한 적이 없으면 nil
    func loadReading() -> ReadingSettings?
    func saveReading(_ settings: ReadingSettings)
}
