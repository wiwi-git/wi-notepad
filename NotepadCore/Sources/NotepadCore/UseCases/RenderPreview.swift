import Foundation

/// 보기 모드에 띄울 웹 문서를 만든다. HTML 메모는 그대로, 나머지는 마크다운으로 해석한다.
public struct RenderPreview: Sendable {
    public init() {}

    /// - Parameters:
    ///   - fileName: 새 메모면 nil
    ///   - stylesheet: 마크다운 화면에 쓸 CSS. HTML 메모에는 넣지 않는다.
    public func callAsFunction(_ text: String, fileName: String?, stylesheet: String) -> String {
        if Self.isHTML(text, fileName: fileName) { return text }
        return """
            <!DOCTYPE html>
            <html><head><meta charset="utf-8"><style>\(stylesheet)</style></head>
            <body>\(MarkdownRenderer.render(text))</body></html>
            """
    }

    private static func isHTML(_ text: String, fileName: String?) -> Bool {
        switch (fileName as NSString?)?.pathExtension.lowercased() {
        case "html", "htm", "xhtml": return true
        case "md", "markdown": return false
        default:
            let start = text.prefix(200).drop(while: \.isWhitespace).lowercased()
            return start.hasPrefix("<!doctype html") || start.hasPrefix("<html")
        }
    }
}
