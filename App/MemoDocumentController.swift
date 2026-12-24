import AppKit

/// 확장자와 상관없이 모든 파일을 텍스트로 열어 본다. 텍스트인지는 열 때 내용으로 판단한다.
final class MemoDocumentController: NSDocumentController {
    static let memoType = "public.plain-text"

    override var defaultType: String? { Self.memoType }

    override func typeForContents(of url: URL) throws -> String { Self.memoType }

    override func beginOpenPanel(
        _ openPanel: NSOpenPanel,
        forTypes inTypes: [String]?,
        completionHandler: @escaping (Int) -> Void
    ) {
        super.beginOpenPanel(openPanel, forTypes: nil, completionHandler: completionHandler)
    }
}
