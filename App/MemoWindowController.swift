import AppKit
import NotepadCore

/// 메모 창 하나: 글 입력 영역(또는 보기 모드 화면)과 아래쪽 줄·칸 표시.
final class MemoWindowController: NSWindowController {
    let textView: MemoTextView
    private let scrollView = NSScrollView()
    private let positionLabel = NSTextField(labelWithString: "")
    private let previewButton = NSButton(title: "보기 모드", target: nil, action: #selector(togglePreview(_:)))
    /// 보기 모드일 때만 있다.
    private(set) var preview: PreviewView?
    private let highlighter: CodeHighlighter
    private let locateCursor = LocateCursor()

    private var memoDocument: MemoDocument? { document as? MemoDocument }

    init(document: MemoDocument) {
        textView = MemoTextView(textStorage: document.textStorage)
        highlighter = CodeHighlighter(textView: textView)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 720, height: 520),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: true
        )
        window.isRestorable = false
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 280, height: 160)
        window.center()
        super.init(window: window)

        window.delegate = self
        textView.delegate = self
        textView.lineEnding = document.format.lineEnding
        layOutContent(in: window)
        applyAppearance()
        highlighter.textDidChange()
        updatePosition()
        window.initialFirstResponder = textView

        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(applyAppearance), name: AppearanceController.didChange, object: nil)
        scrollView.contentView.postsBoundsChangedNotifications = true
        scrollView.contentView.postsFrameChangedNotifications = true
        for name in [NSView.boundsDidChangeNotification, NSView.frameDidChangeNotification] {
            center.addObserver(self, selector: #selector(visibleAreaDidChange), name: name, object: scrollView.contentView)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:)는 쓰지 않는다") }

    /// 파일을 다시 읽어 글 전체가 바뀌었을 때 부른다.
    func memoDidReload() {
        if let memoDocument { textView.lineEnding = memoDocument.format.lineEnding }
        textView.setSelectedRange(NSRange(location: 0, length: 0))
        highlighter.textDidChange()
        refreshPreview()
        updatePosition()
    }

    override func setDocumentEdited(_ dirtyFlag: Bool) {
        super.setDocumentEdited(memoDocument?.isDocumentEdited ?? dirtyFlag)
    }

    private func layOutContent(in window: NSWindow) {
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true

        positionLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        positionLabel.textColor = .secondaryLabelColor
        positionLabel.setAccessibilityIdentifier("cursorPosition")

        previewButton.target = self
        previewButton.isBordered = false
        previewButton.font = .systemFont(ofSize: 11)
        previewButton.contentTintColor = .secondaryLabelColor
        previewButton.toolTip = "마크다운·HTML 보기 (⇧⌘V)"

        let separator = NSBox()
        separator.boxType = .separator
        let content = FileDropView()
        for view in [scrollView, separator, previewButton, positionLabel] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: content.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            separator.topAnchor.constraint(equalTo: scrollView.bottomAnchor),
            separator.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            previewButton.centerYAnchor.constraint(equalTo: positionLabel.centerYAnchor),
            previewButton.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 14),
            positionLabel.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: 4),
            positionLabel.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -5),
            positionLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -14),
        ])
        window.contentView = content
        // 크기가 정해져야 줄바꿈 너비를 계산할 수 있다.
        content.layoutSubtreeIfNeeded()
    }

    @objc private func applyAppearance() {
        let appearance = AppearanceController.shared
        textView.font = appearance.font
        textView.typingAttributes = appearance.textAttributes
        textView.setWrapsLines(appearance.current.wrapsLines, in: scrollView)
        highlighter.refreshVisibleArea()
        updatePreviewZoom()
    }

    @objc private func visibleAreaDidChange() {
        highlighter.refreshVisibleArea()
    }

    // MARK: - 보기 모드

    @objc func togglePreview(_ sender: Any?) {
        if let preview {
            preview.removeFromSuperview()
            self.preview = nil
            window?.makeFirstResponder(textView)
        } else {
            let preview = PreviewView()
            preview.translatesAutoresizingMaskIntoConstraints = false
            scrollView.superview?.addSubview(preview)
            NSLayoutConstraint.activate([
                preview.topAnchor.constraint(equalTo: scrollView.topAnchor),
                preview.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
                preview.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
                preview.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            ])
            self.preview = preview
            refreshPreview()
            updatePreviewZoom()
            window?.makeFirstResponder(preview)
        }
        scrollView.isHidden = preview != nil
        positionLabel.isHidden = preview != nil
        previewButton.title = preview == nil ? "보기 모드" : "편집으로 돌아가기"
    }

    private func refreshPreview() {
        preview?.show(textView.string, fileName: memoDocument?.fileURL?.lastPathComponent)
    }

    /// 글자 크기 조절이 보기 모드에도 같은 비율로 적용된다.
    private func updatePreviewZoom() {
        preview?.pageZoom = AppearanceController.shared.current.fontSize / Appearance.defaultFontSize
    }

    private func updatePosition() {
        let position = locateCursor(in: textView.string, at: textView.selectedRange().location)
        positionLabel.stringValue = "줄 \(position.line), 칸 \(position.column)"
    }
}

extension MemoWindowController: NSTextViewDelegate {
    func textDidChange(_ notification: Notification) {
        highlighter.textDidChange()
        updatePosition()
        // 보기 모드에서도 실행 취소로 글이 바뀔 수 있다.
        refreshPreview()
        // 새 메모를 쓰다가 모두 지우면 저장 안 한 변경 표시도 없앤다.
        if let memoDocument { setDocumentEdited(memoDocument.isDocumentEdited) }
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        updatePosition()
    }

    func undoManager(for view: NSTextView) -> UndoManager? {
        memoDocument?.undoManager
    }
}

extension MemoWindowController: NSWindowDelegate {
    func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? {
        memoDocument?.undoManager
    }
}

extension MemoWindowController: NSMenuItemValidation {
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(togglePreview(_:)) { menuItem.state = preview == nil ? .off : .on }
        return true
    }
}
