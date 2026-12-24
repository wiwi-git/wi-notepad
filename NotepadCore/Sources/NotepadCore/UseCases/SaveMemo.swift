import Foundation

/// 메모를 원래 인코딩의 바이트로 바꾼다.
public struct SaveMemo: Sendable {
    public enum Failure: Error, Equatable {
        /// 이 인코딩으로 표현할 수 없는 글자가 있다.
        case unsupportedCharacters(FileEncoding)
    }

    public init() {}

    public func callAsFunction(_ memo: Memo) throws -> Data {
        guard let data = memo.format.encoding.encode(memo.text) else {
            throw Failure.unsupportedCharacters(memo.format.encoding)
        }
        return data
    }
}
