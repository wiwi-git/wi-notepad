import AppKit

let app = NSApplication.shared
// 가장 먼저 만든 문서 컨트롤러가 앱 전체에서 쓰인다.
let documentController = MemoDocumentController()
let appDelegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = appDelegate
app.run()
