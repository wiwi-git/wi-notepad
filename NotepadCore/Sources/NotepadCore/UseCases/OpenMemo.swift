import Foundation

/// 파일의 바이트를 메모로 읽는다.
public struct OpenMemo: Sendable {
    public enum Failure: Error, Equatable {
        case notText
    }

    public init() {}

    public func callAsFunction(_ data: Data) throws -> Memo {
        for encoding in FileEncoding.detect(data) {
            guard let text = encoding.decode(data) else { continue }
            // NUL은 텍스트 파일에 쓰이지 않으므로 이진 파일로 본다.
            guard !text.utf16.contains(0) else { throw Failure.notText }
            return Memo(text: text, format: FileFormat(encoding: encoding, lineEnding: .dominant(in: text)))
        }
        throw Failure.notText
    }
}
