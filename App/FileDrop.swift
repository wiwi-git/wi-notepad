import AppKit

/// 창에 끌어다 놓은 파일을 메모로 연다.
enum FileDrop {
    /// 끌고 있는 것 중 열어 볼 파일. 폴더와 글자만 끄는 경우는 빈 배열이다.
    static func files(in sender: any NSDraggingInfo) -> [URL] {
        let urls = sender.draggingPasteboard.readObjects(
            forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]
        ) as? [URL] ?? []
        return urls.filter { !$0.hasDirectoryPath }
    }

    static func open(_ urls: [URL], droppedOn window: NSWindow?) {
        let target = window?.windowController?.document as? MemoDocument
        for url in urls {
            NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { document, _, error in
                if let error {
                    NSApp.presentError(error)
                } else if let target, target !== document, target.isUntouched {
                    // 아무것도 쓰지 않은 새 메모에 놓았으면 빈 창을 남기지 않는다.
                    target.close()
                }
            }
        }
    }
}

/// 글 입력 영역 밖(아래쪽 줄·칸 표시 등)에 놓은 파일을 받는 창 바탕.
final class FileDropView: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        registerForDraggedTypes([.fileURL])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:)는 쓰지 않는다") }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        FileDrop.files(in: sender).isEmpty ? [] : .copy
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        let files = FileDrop.files(in: sender)
        FileDrop.open(files, droppedOn: window)
        return !files.isEmpty
    }
}
