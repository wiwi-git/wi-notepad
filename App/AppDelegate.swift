import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let mainMenu = MainMenu()

    func applicationWillFinishLaunching(_ notification: Notification) {
        // 입력한 글자가 그대로 남도록, 텍스트 뷰 속성으로 끌 수 없는 자동 변환도 이 앱에서만 끈다.
        UserDefaults.standard.set(false, forKey: "NSAutomaticPeriodSubstitutionEnabled")
        UserDefaults.standard.set(false, forKey: "NSAutomaticCapitalizationEnabled")
        mainMenu.install()
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    /// 글꼴 창이 복원되면 맥이 이전 상태를 되살린 것으로 보고 새 메모를 띄우지 않으므로 복원에서 뺀다.
    @objc func showFontPanel(_ sender: Any?) {
        let manager = NSFontManager.shared
        manager.fontPanel(true)?.isRestorable = false
        manager.orderFrontFontPanel(sender)
    }

    @objc func enlargeText(_ sender: Any?) { AppearanceController.shared.apply(.enlarge) }
    @objc func shrinkText(_ sender: Any?) { AppearanceController.shared.apply(.shrink) }
    @objc func resetTextSize(_ sender: Any?) { AppearanceController.shared.apply(.resetSize) }
    @objc func toggleWrapping(_ sender: Any?) { AppearanceController.shared.apply(.toggleWrapping) }
    @objc func stopReading(_ sender: Any?) { ReadAloudController.shared.stop() }
}

extension AppDelegate: NSMenuItemValidation {
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(toggleWrapping(_:)) {
            menuItem.state = AppearanceController.shared.current.wrapsLines ? .on : .off
        }
        if menuItem.action == #selector(stopReading(_:)) { return ReadAloudController.shared.isReading }
        return true
    }
}
