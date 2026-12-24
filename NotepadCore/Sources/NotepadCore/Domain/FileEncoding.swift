import Foundation

public enum FileEncoding: CaseIterable, Sendable {
    case utf8
    case utf8WithBOM
    case utf16LittleEndian
    case utf16BigEndian
    case cp949

    public var displayName: String {
        switch self {
        case .utf8: "UTF-8"
        case .utf8WithBOM: "UTF-8(BOM)"
        case .utf16LittleEndian: "UTF-16 LE"
        case .utf16BigEndian: "UTF-16 BE"
        case .cp949: "CP949"
        }
    }

    var byteOrderMark: Data {
        switch self {
        case .utf8, .cp949: Data()
        case .utf8WithBOM: Data([0xEF, 0xBB, 0xBF])
        case .utf16LittleEndian: Data([0xFF, 0xFE])
        case .utf16BigEndian: Data([0xFE, 0xFF])
        }
    }

    /// 표현할 수 없는 글자가 하나라도 있으면 nil.
    func encode(_ text: String) -> Data? {
        let body: Data? = switch self {
        case .utf8, .utf8WithBOM: Data(text.utf8)
        case .utf16LittleEndian: text.data(using: .utf16LittleEndian)
        case .utf16BigEndian: text.data(using: .utf16BigEndian)
        case .cp949: CP949.encode(text)
        }
        return body.map { byteOrderMark + $0 }
    }

    /// 다시 저장했을 때 원본과 바이트가 같아지는 경우에만 글을 돌려준다.
    func decode(_ data: Data) -> String? {
        guard data.starts(with: byteOrderMark) else { return nil }
        // BOM 뒤의 바이트만 넘겨야 Foundation이 BOM을 따로 해석하지 않는다.
        let body = Data(data.dropFirst(byteOrderMark.count))
        let text: String? = switch self {
        case .utf8, .utf8WithBOM: String(data: body, encoding: .utf8)
        case .utf16LittleEndian: String(data: body, encoding: .utf16LittleEndian)
        case .utf16BigEndian: String(data: body, encoding: .utf16BigEndian)
        case .cp949: CP949.decode(body)
        }
        guard let text, encode(text) == data else { return nil }
        return text
    }

    static func detect(_ data: Data) -> [FileEncoding] {
        let marked: [FileEncoding] = [.utf8WithBOM, .utf16LittleEndian, .utf16BigEndian]
        if let encoding = marked.first(where: { data.starts(with: $0.byteOrderMark) }) {
            return [encoding]
        }
        return [.utf8, .cp949]
    }
}
