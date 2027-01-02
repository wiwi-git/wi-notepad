import AVFoundation
import AppKit
import NotepadCore

/// 메모를 맥에 설치된 음성으로 소리 내어 읽는다. 한 번에 한 메모만 읽는다.
@MainActor
final class ReadAloudController: NSObject {
    static let shared = ReadAloudController(store: UserDefaultsSettings())
    /// 읽기를 시작하거나 멈출 때 알린다.
    static let didChange = Notification.Name("ReadAloudControllerDidChange")

    private struct Session {
        let lines: [String]
        /// 지금 읽는 줄
        var position = 0
        var utterances: [AVSpeechUtterance] = []
        /// 읽기를 시작한 창
        weak var owner: NSWindow?
    }

    private let synthesizer = AVSpeechSynthesizer()
    private let prepareReading = PrepareReading()
    private let changeReading: ChangeReading
    private var session: Session? {
        didSet {
            guard (oldValue == nil) != (session == nil) else { return }
            NotificationCenter.default.post(name: Self.didChange, object: self)
        }
    }

    init(store: any SettingsStore) {
        changeReading = ChangeReading(store: store)
        super.init()
        synthesizer.delegate = self
    }

    var isReading: Bool { session != nil }
    var settings: ReadingSettings { changeReading.current }

    /// 나중에 받은 음성도 보이도록 부를 때마다 맥에서 새로 찾는다.
    var installedVoices: [Voice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language == "ko-KR" }
            .map { Voice(id: $0.identifier, name: $0.name, quality: .init(rawValue: $0.quality.rawValue) ?? .standard) }
            .sorted { ($1.quality.rawValue, $0.name) < ($0.quality.rawValue, $1.name) }
    }

    func isReading(from window: NSWindow?) -> Bool {
        guard let owner = session?.owner else { return false }
        return owner === window
    }

    func read(_ text: String, from window: NSWindow?) {
        stop()
        let lines = prepareReading(text)
        guard !lines.isEmpty, !installedVoices.isEmpty else {
            NSSound.beep()
            return
        }
        session = Session(lines: lines, owner: window)
        speakFromPosition()
    }

    func stop() {
        session = nil
        synthesizer.stopSpeaking(at: .immediate)
    }

    func windowWillClose(_ window: NSWindow) {
        if session?.owner === window { stop() }
    }

    /// 읽는 중이면 지금 읽던 줄부터 바뀐 설정으로 다시 읽는다.
    func apply(_ change: ChangeReading.Change) {
        changeReading(change)
        guard isReading else { return }
        synthesizer.stopSpeaking(at: .immediate)
        speakFromPosition()
    }

    private func speakFromPosition() {
        guard let session else { return }
        let settings = settings
        let voice = settings.voice(from: installedVoices).flatMap { AVSpeechSynthesisVoice(identifier: $0.id) }
        let utterances = session.lines.map { line in
            let utterance = AVSpeechUtterance(string: line)
            utterance.voice = voice
            utterance.rate = settings.speed.rate
            return utterance
        }
        self.session?.utterances = utterances
        utterances[session.position...].forEach(synthesizer.speak)
    }
}

extension ReadAloudController: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in didStart(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in didFinish(id) }
    }

    // 멈춘 읽기의 알림이 늦게 올 수 있으므로 지금 읽는 줄인지 확인한다.
    private func didStart(_ id: ObjectIdentifier) {
        if let index = session?.utterances.firstIndex(where: { ObjectIdentifier($0) == id }) { session?.position = index }
    }

    private func didFinish(_ id: ObjectIdentifier) {
        if let last = session?.utterances.last, ObjectIdentifier(last) == id { session = nil }
    }
}

extension ReadingSettings.Speed {
    var title: String {
        switch self {
        case .slow: "느리게"
        case .normal: "보통"
        case .fast: "빠르게"
        case .veryFast: "아주 빠르게"
        }
    }

    /// 0~1 가운데 0.5가 보통 속도다.
    fileprivate var rate: Float {
        switch self {
        case .slow: 0.42
        case .normal: AVSpeechUtteranceDefaultSpeechRate
        case .fast: 0.55
        case .veryFast: 0.6
        }
    }
}
