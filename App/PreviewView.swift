import AppKit
import NotepadCore
import WebKit

/// 마크다운·HTML 메모를 읽기 전용으로 보여 주는 화면. 스크립트를 실행하지 않고 인터넷에서 아무것도 받지 않는다.
final class PreviewView: WKWebView {
    private let renderPreview = RenderPreview()
    /// 차단 규칙이 준비되기 전에 부탁받은 문서
    private var pendingPage: String?
    private var blocksRequests = false

    init() {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        configuration.websiteDataStore = .nonPersistent()
        super.init(frame: .zero, configuration: configuration)
        navigationDelegate = self
        underPageBackgroundColor = .textBackgroundColor
        blockAllRequests()
    }

    /// 메모에 적힌 그림·글꼴·스타일 주소로 접속하지 않게 한다. 규칙을 걸지 못하면 아무것도 띄우지 않는다.
    private func blockAllRequests() {
        // 문서 안에 통째로 들어 있는 data: 만 허용한다.
        let rules = #"""
            [{"trigger": {"url-filter": ".*"}, "action": {"type": "block"}},
             {"trigger": {"url-filter": "^data:"}, "action": {"type": "ignore-previous-rules"}}]
            """#
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "block-all", encodedContentRuleList: rules
        ) { [weak self] list, error in
            guard let self else { return }
            guard let list else {
                NSLog("보기 모드의 차단 규칙을 만들지 못했습니다: %@", String(describing: error))
                return
            }
            configuration.userContentController.add(list)
            blocksRequests = true
            if let page = pendingPage { loadHTMLString(page, baseURL: nil) }
            pendingPage = nil
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:)는 쓰지 않는다") }

    func show(_ text: String, fileName: String?) {
        let page = renderPreview(text, fileName: fileName, stylesheet: PreviewStyle.stylesheet)
        if blocksRequests {
            loadHTMLString(page, baseURL: nil)
        } else {
            pendingPage = page
        }
    }

    // MARK: - 파일 끌어다 놓기 (편집 화면과 같게)

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        FileDrop.files(in: sender).isEmpty ? [] : .copy
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation { draggingEntered(sender) }
    override func prepareForDragOperation(_ sender: any NSDraggingInfo) -> Bool { draggingEntered(sender) != [] }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        FileDrop.open(FileDrop.files(in: sender), droppedOn: window)
        return true
    }
}

extension PreviewView: WKNavigationDelegate {
    /// 직접 넣은 문서만 띄우고, 누른 링크는 기본 브라우저로 연다.
    func webView(
        _ webView: WKWebView,
        decidePolicyFor action: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = action.request.url else { return decisionHandler(.cancel) }
        if url.scheme == "about" { return decisionHandler(.allow) }
        if action.navigationType == .linkActivated, ["http", "https", "mailto"].contains(url.scheme) {
            NSWorkspace.shared.open(url)
        }
        decisionHandler(.cancel)
    }
}

/// 마크다운 화면의 모습. 코드 색은 편집 화면과 같은 값을 쓴다.
enum PreviewStyle {
    static let stylesheet: String = {
        func variables(_ isDark: Bool) -> String {
            HighlightSpan.Kind.allCases
                .map { "--\($0.rawValue): \(CodeColors.css(CodeColors.hex(for: $0), isDark: isDark));" }
                .joined() + "--code: \(CodeColors.css(CodeColors.blockHex, isDark: isDark));"
        }
        let codeColors = HighlightSpan.Kind.allCases
            .map { ".\($0.rawValue) { color: var(--\($0.rawValue)) }" }.joined(separator: "\n")
        return """
            :root { color-scheme: light dark; --line: #d5d9e0; --quote: #5b6270; \(variables(false)) }
            @media (prefers-color-scheme: dark) { :root { --line: #43464e; --quote: #a9b0bd; \(variables(true)) } }
            body { font: 14px/1.65 -apple-system, sans-serif; max-width: 760px; margin: 0 auto; padding: 20px 28px 40px;
                   color: CanvasText; background: Canvas; overflow-wrap: break-word; word-break: keep-all }
            h1, h2, h3, h4, h5, h6 { line-height: 1.3; margin: 1.5em 0 .6em }
            h1, h2 { border-bottom: 1px solid var(--line); padding-bottom: .25em }
            body > :first-child { margin-top: 0 }
            li > p { margin: .2em 0 }
            code, pre { font-family: Menlo, monospace; font-size: .92em; background: var(--code); border-radius: 5px }
            code { padding: .15em .35em }
            pre { padding: 12px 14px; overflow-x: auto; line-height: 1.5 }
            pre code { padding: 0; font-size: 1em }
            blockquote { margin: 1em 0; padding: 0 1em; border-left: 3px solid var(--line); color: var(--quote) }
            table { border-collapse: collapse; margin: 1em 0 }
            th, td { border: 1px solid var(--line); padding: 5px 11px; text-align: left }
            th { background: var(--code) }
            img { max-width: 100% }
            hr { border: 0; border-top: 1px solid var(--line); margin: 1.8em 0 }
            \(codeColors)
            """
    }()
}
