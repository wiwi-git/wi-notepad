import AppKit
import NotepadCore
import UniformTypeIdentifiers

/// 메모 하나와 파일 하나를 잇는다. 저장 확인, 최근 항목, 외부 변경 경고는 NSDocument가 맡는다.
@objc(MemoDocument)
final class MemoDocument: NSDocument {
    /// 화면과 함께 쓰는 글. 저장할 내용은 항상 여기서 읽는다.
    let textStorage = NSTextStorage()
    private(set) var format = FileFormat.newMemo

    private let openMemo = OpenMemo()
    private let saveMemo = SaveMemo()

    private var memo: Memo { Memo(text: textStorage.string, format: format) }

    // MARK: - 직접 저장할 때만 파일을 바꾼다

    override class var autosavesInPlace: Bool { false }
    override class var autosavesDrafts: Bool { false }

    /// 내용이 없는 새 메모는 저장할지 묻지 않고 닫는다.
    override var isDocumentEdited: Bool {
        if isUntouched { return false }
        return super.isDocumentEdited
    }

    /// 파일도 없고 내용도 없는 새 메모인지
    var isUntouched: Bool { fileURL == nil && textStorage.length == 0 }

    override func makeWindowControllers() {
        addWindowController(MemoWindowController(document: self))
    }

    // MARK: - 열기

    override func read(from data: Data, ofType typeName: String) throws {
        let memo: Memo
        do {
            memo = try openMemo(data)
        } catch {
            throw NSError(domain: NSCocoaErrorDomain, code: NSFileReadCorruptFileError, userInfo: [
                NSLocalizedDescriptionKey: "텍스트 파일이 아니어서 열 수 없습니다.",
                NSLocalizedFailureReasonErrorKey: "텍스트 파일이 아니거나 지원하지 않는 인코딩입니다.",
                NSLocalizedRecoverySuggestionErrorKey: "UTF-8, UTF-16, CP949로 저장된 텍스트 파일을 열 수 있습니다.",
            ])
        }
        fill(with: memo)
    }

    /// 글 전체를 바꾼다. 실행 취소로 되돌릴 수 없다.
    func fill(with memo: Memo) {
        format = memo.format
        textStorage.setAttributedString(
            NSAttributedString(string: memo.text, attributes: AppearanceController.shared.textAttributes)
        )
        undoManager?.removeAllActions()
        for case let controller as MemoWindowController in windowControllers { controller.memoDidReload() }
    }

    // MARK: - 저장

    override func data(ofType typeName: String) throws -> Data {
        // 이후의 입력이 저장 전 입력과 한 번에 취소되지 않게 한다.
        for case let controller as MemoWindowController in windowControllers { controller.textView.breakUndoCoalescing() }
        return try saveMemo(memo)
    }

    override func save(
        to url: URL,
        ofType typeName: String,
        for saveOperation: NSDocument.SaveOperationType,
        completionHandler: @escaping (Error?) -> Void
    ) {
        let originalFormat = format
        do {
            _ = try saveMemo(memo)
        } catch SaveMemo.Failure.unsupportedCharacters(let encoding) {
            guard confirmConversionToUTF8(from: encoding) else {
                completionHandler(CocoaError(.userCancelled))
                return
            }
            format.encoding = .utf8
        } catch {
            completionHandler(error)
            return
        }
        super.save(to: url, ofType: typeName, for: saveOperation) { error in
            if error != nil { self.format = originalFormat }
            completionHandler(error)
        }
    }

    private func confirmConversionToUTF8(from encoding: FileEncoding) -> Bool {
        let alert = NSAlert()
        alert.messageText = "\(encoding.displayName)로 저장할 수 없는 글자가 있습니다."
        alert.informativeText = "UTF-8로 바꿔 저장하면 모든 글자가 유지됩니다. 취소하면 파일은 그대로 남습니다."
        alert.addButton(withTitle: "UTF-8로 저장")
        alert.addButton(withTitle: "취소")
        return alert.runModal() == .alertFirstButtonReturn
    }

    // MARK: - 저장 창

    override func prepareSavePanel(_ savePanel: NSSavePanel) -> Bool {
        savePanel.isExtensionHidden = false
        savePanel.canSelectHiddenExtension = false
        savePanel.nameFieldStringValue = fileURL?.lastPathComponent ?? "\(displayName ?? "메모").txt"
        savePanel.allowedContentTypes = Self.allowedTypes(forName: savePanel.nameFieldStringValue)
        savePanel.delegate = self
        return true
    }

    /// 형식을 정하지 않으면 직접 쓴 확장자가 그대로 남고, .txt 로 정하면 맥이 이름 뒤에 붙인다.
    /// "회의 2026.12.24"의 24처럼 숫자뿐인 것은 확장자로 보지 않는다.
    private static func allowedTypes(forName name: String) -> [UTType] {
        let pathExtension = (name as NSString).pathExtension
        let hasExtension = name.hasPrefix(".") || pathExtension.contains { !$0.isNumber }
        return hasExtension ? [] : [.plainText]
    }

    override var shouldRunSavePanelWithAccessoryView: Bool { false }
    override var fileTypeFromLastRunSavePanel: String? { MemoDocumentController.memoType }
}

extension MemoDocument: NSOpenSavePanelDelegate {
    // 샌드박스에서는 여기서 돌려준 이름이 쓰이지 않으므로 형식만 바꾼다.
    func panel(_ sender: Any, userEnteredFilename filename: String, confirmed okFlag: Bool) -> String? {
        (sender as? NSSavePanel)?.allowedContentTypes = Self.allowedTypes(forName: filename)
        return filename
    }
}
