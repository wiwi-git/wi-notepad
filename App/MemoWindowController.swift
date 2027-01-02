import AppKit
import NotepadCore

/// 메모 창 하나: 글 입력 영역(또는 보기 모드 화면)과 아래쪽 줄·칸 표시.
final class MemoWindowController: NSWindowController {
    let textView: MemoTextView
    private let scrollView = NSScrollView()
    private let positionLabel = NSTextField(labelWithString: "")
    private let previewButton = NSButton()
    private let readButton = NSButton()
    /// 보기 모드일 때만 있다.
    private(set) var preview: PreviewView?
    private let highlighter: CodeHighlighter
    private let locateCursor = LocateCursor()
    private let prepareReading = PrepareReading()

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
        center.addObserver(self, selector: #selector(updateReadButton), name: ReadAloudController.didChange, object: nil)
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
        updateReadButton()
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

        previewButton.action = #selector(togglePreview(_:))
        readButton.action = #selector(toggleReading(_:))
        for button in [previewButton, readButton] {
            button.target = self
            button.isBordered = false
            button.imagePosition = .imageOnly
            button.contentTintColor = .secondaryLabelColor
            button.widthAnchor.constraint(equalToConstant: 24).isActive = true
        }
        updatePreviewButton()
        updateReadButton()

        let separator = NSBox()
        separator.boxType = .separator
        let content = FileDropView()
        for view in [scrollView, separator, previewButton, readButton, positionLabel] {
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
            previewButton.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 10),
            readButton.centerYAnchor.constraint(equalTo: positionLabel.centerYAnchor),
            readButton.leadingAnchor.constraint(equalTo: previewButton.trailingAnchor, constant: 6),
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
        updatePreviewButton()
    }

    private func updatePreviewButton() {
        if preview == nil {
            previewButton.show(symbol: "eye", label: "보기 모드", shortcut: "⇧⌘V")
        } else {
            previewButton.show(symbol: "pencil", label: "편집으로 돌아가기", shortcut: "⇧⌘V")
        }
    }

    private func refreshPreview() {
        preview?.show(textView.string, fileName: memoDocument?.fileURL?.lastPathComponent)
    }

    /// 글자 크기 조절이 보기 모드에도 같은 비율로 적용된다.
    private func updatePreviewZoom() {
        preview?.pageZoom = AppearanceController.shared.current.fontSize / Appearance.defaultFontSize
    }

    // MARK: - 읽어 주기

    /// 보기 모드에서는 편집 화면의 선택이 보이지 않으므로 메모 전체를 읽는다.
    private var selectedText: String? {
        let range = textView.selectedRange()
        guard preview == nil, range.length > 0 else { return nil }
        return (textView.string as NSString).substring(with: range)
    }

    /// 커서부터 읽을 위치. 커서 뒤에 읽을 글이 없거나 커서가 보이지 않는 보기 모드면 처음부터 읽는다.
    private var readingStart: Int {
        let cursor = textView.selectedRange().location
        guard preview == nil, !prepareReading(textView.string, from: cursor).isEmpty else { return 0 }
        return cursor
    }

    /// 선택한 부분을 읽고, 선택이 없으면 커서부터 끝까지 읽는다.
    @objc func readAloud(_ sender: Any?) {
        if let selectedText {
            ReadAloudController.shared.read(prepareReading(selectedText), from: window)
        } else {
            readAloud(from: readingStart)
        }
    }

    @objc func readAloudFromStart(_ sender: Any?) {
        readAloud(from: 0)
    }

    /// 오른쪽 클릭 메뉴에서 부른다. 누른 글자의 위치는 메뉴 항목의 tag에 있다.
    @objc private func readAloudFromClick(_ sender: NSMenuItem) {
        readAloud(from: sender.tag)
    }

    private func readAloud(from offset: Int) {
        ReadAloudController.shared.read(prepareReading(textView.string, from: offset), from: window)
    }

    /// 이 창의 메모를 읽는 중이면 멈추고, 아니면 읽기 시작한다.
    @objc private func toggleReading(_ sender: Any?) {
        if ReadAloudController.shared.isReading(from: window) {
            ReadAloudController.shared.stop()
        } else {
            readAloud(sender)
        }
    }

    @objc private func updateReadButton() {
        let isReading = ReadAloudController.shared.isReading(from: window)
        if isReading {
            readButton.show(symbol: "stop.fill", label: "읽기 정지", shortcut: "⌘.")
        } else {
            readButton.show(symbol: "play.fill", label: "읽어 주기", shortcut: "⇧⌘R")
        }
        readButton.isEnabled = isReading || !textView.string.isEmpty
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
        updateReadButton()
        // 보기 모드에서도 실행 취소로 글이 바뀔 수 있다.
        refreshPreview()
        // 새 메모를 쓰다가 모두 지우면 저장 안 한 변경 표시도 없앤다.
        if let memoDocument { setDocumentEdited(memoDocument.isDocumentEdited) }
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        updatePosition()
    }

    func textView(_ view: NSTextView, menu: NSMenu, for event: NSEvent, at charIndex: Int) -> NSMenu? {
        let item = NSMenuItem(title: "여기부터 읽어 주기", action: #selector(readAloudFromClick(_:)), keyEquivalent: "")
        item.target = self
        item.tag = charIndex
        menu.insertItem(item, at: 0)
        menu.insertItem(.separator(), at: 1)
        return menu
    }

    func undoManager(for view: NSTextView) -> UndoManager? {
        memoDocument?.undoManager
    }
}

extension MemoWindowController: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        if let window { ReadAloudController.shared.windowWillClose(window) }
    }

    func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? {
        memoDocument?.undoManager
    }
}

extension MemoWindowController: NSMenuItemValidation {
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(togglePreview(_:)) { menuItem.state = preview == nil ? .off : .on }
        if menuItem.action == #selector(readAloud(_:)) {
            if selectedText != nil {
                menuItem.title = "선택 부분 읽어 주기"
            } else {
                menuItem.title = readingStart == 0 ? "메모 읽어 주기" : "커서부터 읽어 주기"
            }
            return !textView.string.isEmpty
        }
        if menuItem.action == #selector(readAloudFromStart(_:)) { return !textView.string.isEmpty }
        if menuItem.action == #selector(readAloudFromClick(_:)) {
            return !prepareReading(textView.string, from: menuItem.tag).isEmpty
        }
        return true
    }
}

private extension NSButton {
    func show(symbol: String, label: String, shortcut: String) {
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .regular))
        toolTip = "\(label) (\(shortcut))"
        setAccessibilityLabel(label)
    }
}
