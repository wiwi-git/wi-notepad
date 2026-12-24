/// 창 하나에 열려 있는, 서식 없는 글과 그 글을 파일로 저장하는 방식.
public struct Memo: Equatable, Sendable {
    public var text: String
    public var format: FileFormat

    public init(text: String = "", format: FileFormat = .newMemo) {
        self.text = text
        self.format = format
    }
}

public struct FileFormat: Equatable, Sendable {
    public var encoding: FileEncoding
    /// 새로 넣는 줄바꿈에 쓸 방식. 이미 있는 줄바꿈은 글에 그대로 들어 있다.
    public var lineEnding: LineEnding

    public static let newMemo = FileFormat(encoding: .utf8, lineEnding: .lf)

    public init(encoding: FileEncoding, lineEnding: LineEnding) {
        self.encoding = encoding
        self.lineEnding = lineEnding
    }
}
