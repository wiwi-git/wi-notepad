import AppKit

/// RTF 파일에서 서식을 뺀 글을 꺼낸다. 변환을 AppKit이 하므로 NotepadCore와 모듈을 나눈다.
public enum RichText {
    /// 확장자가 아니라 내용으로 판단한다. 이름만 .rtf인 일반 텍스트는 그대로 연다.
    public static func isRTF(_ data: Data) -> Bool {
        data.starts(with: Data(#"{\rtf"#.utf8))
    }

    public static func plainText(fromRTF data: Data) throws -> String {
        guard let content = try? NSAttributedString(
            data: data, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil
        ) else {
            throw NSError(domain: NSCocoaErrorDomain, code: NSFileReadCorruptFileError, userInfo: [
                NSLocalizedDescriptionKey: "RTF 파일을 읽을 수 없습니다.",
                NSLocalizedRecoverySuggestionErrorKey: "파일이 손상되었을 수 있습니다.",
            ])
        }
        return content.string
            // 문단 안 줄바꿈(\line)
            .replacingOccurrences(of: "\u{2028}", with: "\n")
            // 그림이 있던 자리
            .replacingOccurrences(of: "\u{FFFC}", with: "")
    }
}
