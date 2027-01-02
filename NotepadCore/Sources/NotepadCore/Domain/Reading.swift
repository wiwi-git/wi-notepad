/// 맥에 설치된 음성 하나.
public struct Voice: Equatable, Sendable {
    public enum Quality: Int, Sendable {
        case standard = 1, enhanced, premium
    }

    public let id: String
    public let name: String
    public let quality: Quality

    public init(id: String, name: String, quality: Quality) {
        self.id = id
        self.name = name
        self.quality = quality
    }
}

/// 읽어 주기에 쓰는 음성과 속도.
public struct ReadingSettings: Equatable, Sendable {
    public enum Speed: String, CaseIterable, Sendable {
        case slow, normal, fast, veryFast
    }

    public static let `default` = ReadingSettings(voiceID: nil, speed: .normal)

    /// 고른 적이 없으면 nil
    public var voiceID: String?
    public var speed: Speed

    public init(voiceID: String?, speed: Speed) {
        self.voiceID = voiceID
        self.speed = speed
    }

    /// 고른 음성이 없거나 맥에서 지워졌으면 품질이 가장 좋은 음성을 쓰고, 품질이 같으면 유나를 쓴다.
    public func voice(from installed: [Voice]) -> Voice? {
        if let chosen = installed.first(where: { $0.id == voiceID }) { return chosen }
        guard let best = installed.map(\.quality.rawValue).max() else { return nil }
        let candidates = installed.filter { $0.quality.rawValue == best }
        return candidates.first { $0.id.hasSuffix(".Yuna") } ?? candidates.first
    }
}
