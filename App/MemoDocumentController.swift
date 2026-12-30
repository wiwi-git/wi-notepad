import AppKit
import NotepadCore
import RichTextFile

/// 확장자와 상관없이 모든 파일을 텍스트로 열어 본다. 텍스트인지는 열 때 내용으로 판단한다.
final class MemoDocumentController: NSDocumentController {
    static let memoType = "public.plain-text"

    override var defaultType: String? { Self.memoType }

    override func typeForContents(of url: URL) throws -> String { Self.memoType }

    /// RTF는 글만 꺼내 새 메모로 연다. 원본 파일과 이으면 저장할 때 원본의 서식이 사라지기 때문이다.
    override func makeDocument(withContentsOf url: URL, ofType typeName: String) throws -> NSDocument {
        guard let data = try? Data(contentsOf: url), RichText.isRTF(data) else {
            return try super.makeDocument(withContentsOf: url, ofType: typeName)
        }
        let document = MemoDocument()
        document.fileType = Self.memoType
        document.fill(with: Memo(text: try RichText.plainText(fromRTF: data)))
        document.displayName = url.deletingPathExtension().lastPathComponent
        noteNewRecentDocumentURL(url)
        return document
    }

    override func beginOpenPanel(
        _ openPanel: NSOpenPanel,
        forTypes inTypes: [String]?,
        completionHandler: @escaping (Int) -> Void
    ) {
        super.beginOpenPanel(openPanel, forTypes: nil, completionHandler: completionHandler)
    }
}
