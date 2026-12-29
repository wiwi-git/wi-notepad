import AppKit
import NotepadCore

/// 입력한 글자를 바꾸지 않는, 서식 없는 글 입력 영역.
final class MemoTextView: NSTextView {
    /// 새로 넣는 줄바꿈에 쓸 방식
    var lineEnding = LineEnding.lf
    /// 코드 블록 배경을 그릴 구간
    var codeBlocks: [CodeBlock] = []

    // 글 데이터와 따로 색만 얹는 임시 속성은 NSLayoutManager(TextKit 1)에 있어 직접 구성한다.
    init(textStorage: NSTextStorage) {
        let layoutManager = NSLayoutManager()
        layoutManager.allowsNonContiguousLayout = true
        let container = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        layoutManager.addTextContainer(container)
        textStorage.addLayoutManager(layoutManager)
        super.init(frame: .zero, textContainer: container)

        isRichText = false
        importsGraphics = false
        allowsUndo = true
        usesFontPanel = true
        usesFindBar = true
        isIncrementalSearchingEnabled = true
        textContainerInset = NSSize(width: 6, height: 10)
        minSize = .zero
        maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        isVerticallyResizable = true
        turnOffAutomaticChanges()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:)는 쓰지 않는다") }

    private func turnOffAutomaticChanges() {
        isAutomaticQuoteSubstitutionEnabled = false
        isAutomaticDashSubstitutionEnabled = false
        isAutomaticTextReplacementEnabled = false
        isAutomaticSpellingCorrectionEnabled = false
        isAutomaticLinkDetectionEnabled = false
        isAutomaticDataDetectionEnabled = false
        isAutomaticTextCompletionEnabled = false
        isContinuousSpellCheckingEnabled = false
        isGrammarCheckingEnabled = false
        smartInsertDeleteEnabled = false
        inlinePredictionType = .no
        writingToolsBehavior = .none
    }

    func setWrapsLines(_ wraps: Bool, in scrollView: NSScrollView) {
        guard let textContainer else { return }
        let visibleSize = scrollView.contentSize
        scrollView.hasHorizontalScroller = !wraps
        isHorizontallyResizable = !wraps
        autoresizingMask = wraps ? [.width] : []
        minSize = NSSize(width: wraps ? 0 : visibleSize.width, height: visibleSize.height)
        textContainer.widthTracksTextView = wraps
        if wraps {
            setFrameSize(NSSize(width: visibleSize.width, height: frame.height))
            textContainer.size.width = visibleSize.width - textContainerInset.width * 2
        } else {
            textContainer.size.width = .greatestFiniteMagnitude
        }
        sizeToFit()
    }

    // MARK: - 줄바꿈

    override func insertNewline(_ sender: Any?) { insertLineEnding() }
    override func insertLineBreak(_ sender: Any?) { insertLineEnding() }
    override func insertParagraphSeparator(_ sender: Any?) { insertLineEnding() }
    override func insertNewlineIgnoringFieldEditor(_ sender: Any?) { insertLineEnding() }

    private func insertLineEnding() {
        insertText(lineEnding.rawValue, replacementRange: selectedRange())
    }

    /// 붙여넣기와 끌어다 놓기. 글자만 가져오고 줄바꿈을 이 메모에 맞춘다.
    override func readSelection(from pboard: NSPasteboard, type: NSPasteboard.PasteboardType) -> Bool {
        // 형식 이름은 옛 이름(NSStringPboardType) 등 여러 가지로 오므로, 파일만 아니면 글자로 읽는다.
        let isFile = type == .fileURL || type.rawValue == "NSFilenamesPboardType"
        guard !isFile, let text = pboard.string(forType: .string) else {
            return super.readSelection(from: pboard, type: type)
        }
        breakUndoCoalescing()
        insertText(lineEnding.applied(to: text), replacementRange: rangeForUserTextChange)
        breakUndoCoalescing()
        return true
    }

    // MARK: - 파일 끌어다 놓기

    // 기본 동작은 파일 경로를 글로 넣는 것이라, 파일일 때만 가로채 메모로 연다. 글자를 끄는 것은 그대로 둔다.
    override var acceptableDragTypes: [NSPasteboard.PasteboardType] {
        let types = super.acceptableDragTypes
        return types.contains(.fileURL) ? types : types + [.fileURL]
    }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        FileDrop.files(in: sender).isEmpty ? super.draggingEntered(sender) : .copy
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        FileDrop.files(in: sender).isEmpty ? super.draggingUpdated(sender) : .copy
    }

    override func prepareForDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        FileDrop.files(in: sender).isEmpty ? super.prepareForDragOperation(sender) : true
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        let files = FileDrop.files(in: sender)
        guard !files.isEmpty else { return super.performDragOperation(sender) }
        FileDrop.open(files, droppedOn: window)
        return true
    }

    override func concludeDragOperation(_ sender: (any NSDraggingInfo)?) {
        if let sender, !FileDrop.files(in: sender).isEmpty { return }
        super.concludeDragOperation(sender)
    }

    // MARK: - 글꼴

    /// 글꼴 창에서 고른 글꼴은 이 메모만이 아니라 모든 메모에 적용한다.
    override func changeFont(_ sender: Any?) {
        guard let manager = sender as? NSFontManager else { return }
        let font = manager.convert(AppearanceController.shared.font)
        AppearanceController.shared.apply(.font(name: font.fontName, size: font.pointSize))
    }

    // 글꼴 창의 밑줄·색 같은 효과는 메모에 서식을 넣으므로 받지 않는다.
    override func changeAttributes(_ sender: Any?) {}
    override func changeColor(_ sender: Any?) {}

    @objc func validModesForFontPanel(_ fontPanel: NSFontPanel) -> NSFontPanel.ModeMask {
        [.collection, .face, .size]
    }

    // MARK: - 코드 블록 배경

    override func drawBackground(in rect: NSRect) {
        super.drawBackground(in: rect)
        guard let layoutManager, let textContainer, !codeBlocks.isEmpty else { return }
        let origin = textContainerOrigin
        let visible = characterRange(in: rect)
        CodeColors.blockBackground.setFill()
        for block in codeBlocks where block.range.overlaps(visible) {
            let characters = NSRange(block.range.clamped(to: visible))
            let glyphs = layoutManager.glyphRange(forCharacterRange: characters, actualCharacterRange: nil)
            let lines = layoutManager.boundingRect(forGlyphRange: glyphs, in: textContainer)
            NSRect(x: rect.minX, y: lines.minY + origin.y, width: rect.width, height: lines.height).fill()
        }
    }

    /// 화면의 어떤 영역에 걸친 글 범위
    func characterRange(in rect: NSRect) -> Range<Int> {
        guard let layoutManager, let textContainer else { return 0..<0 }
        let origin = textContainerOrigin
        let area = rect.offsetBy(dx: -origin.x, dy: -origin.y)
        let glyphs = layoutManager.glyphRange(forBoundingRect: area, in: textContainer)
        return Range(layoutManager.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)) ?? 0..<0
    }
}
