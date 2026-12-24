import Foundation

/// 윈도우 한글 인코딩. Foundation 변환에서 빠지거나 틀리는 글자를 보완한다.
enum CP949 {
    private static let foundation = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
        CFStringEncoding(CFStringEncodings.dosKorean.rawValue)
    ))
    /// Foundation이 모르는 두 글자
    private static let extras: [(character: Unicode.Scalar, bytes: Data)] = [
        ("€", Data([0xA2, 0xE6])), ("®", Data([0xA2, 0xE7])),
    ]
    /// 넘기면 Foundation이 오류를 내거나 조용히 빠뜨리는, 보이지 않는 한글 채움 문자
    private static let unsupported: Set<Unicode.Scalar> = ["\u{115F}", "\u{1160}"]

    static func encode(_ text: String) -> Data? {
        guard !text.unicodeScalars.contains(where: unsupported.contains) else { return nil }
        var data = Data()
        var plain = String.UnicodeScalarView()
        func flush() -> Bool {
            let segment = String(plain)
            plain.removeAll()
            guard let bytes = segment.data(using: foundation, allowLossyConversion: false),
                  // 빠진 글자가 있으면 저장하지 않는다.
                  String(data: bytes, encoding: foundation) == segment else { return false }
            data += bytes
            return true
        }
        for scalar in text.unicodeScalars {
            if let extra = extras.first(where: { $0.character == scalar }) {
                guard flush() else { return nil }
                data += extra.bytes
            } else {
                plain.append(scalar)
            }
        }
        return flush() ? data : nil
    }

    static func decode(_ data: Data) -> String? {
        let bytes = [UInt8](data)
        var text = ""
        var start = 0
        var index = 0
        func segment(to end: Int) -> String? { String(data: Data(bytes[start..<end]), encoding: foundation) }
        while index < bytes.count {
            let length = bytes[index] < 0x80 ? 1 : 2
            if length == 2, index + 1 < bytes.count,
               let extra = extras.first(where: { $0.bytes[0] == bytes[index] && $0.bytes[1] == bytes[index + 1] }) {
                guard let before = segment(to: index) else { return nil }
                text += before
                text.unicodeScalars.append(extra.character)
                start = index + 2
            }
            index += length
        }
        return segment(to: bytes.count).map { text + $0 }
    }
}
