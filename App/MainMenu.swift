import AppKit

/// 코드로 만드는 한국어 메뉴.
@MainActor
final class MainMenu {
    private let readingMenus = ReadingMenus()

    func install() {
        let main = NSMenu()
        for menu in [appMenu(), fileMenu(), editMenu(), viewMenu(), readingMenu(), windowMenu()] {
            let item = NSMenuItem(title: menu.title, action: nil, keyEquivalent: "")
            item.submenu = menu
            main.addItem(item)
        }
        NSApp.mainMenu = main
    }

    private func appMenu() -> NSMenu {
        let services = NSMenu(title: "서비스")
        NSApp.servicesMenu = services
        return menu("wi notepad", [
            item("wi notepad에 관하여", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
            .separator(),
            submenu(services),
            .separator(),
            item("wi notepad 가리기", #selector(NSApplication.hide(_:)), "h"),
            item("기타 가리기", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            item("모두 보기", #selector(NSApplication.unhideAllApplications(_:))),
            .separator(),
            item("wi notepad 종료", #selector(NSApplication.terminate(_:)), "q"),
        ])
    }

    private func fileMenu() -> NSMenu {
        // 최근 항목 메뉴는 맥이 "열기…" 아래에 자동으로 넣는다.
        menu("파일", [
            item("새 메모", #selector(NSDocumentController.newDocument(_:)), "n"),
            item("열기…", #selector(NSDocumentController.openDocument(_:)), "o"),
            .separator(),
            item("닫기", #selector(NSWindow.performClose(_:)), "w"),
            item("저장", #selector(NSDocument.save(_:)), "s"),
            item("다른 이름으로 저장…", #selector(NSDocument.saveAs(_:)), "s", [.command, .shift]),
            item("마지막 저장본으로 되돌리기", #selector(NSDocument.revertToSaved(_:))),
        ])
    }

    private func editMenu() -> NSMenu {
        menu("편집", [
            item("실행 취소", Selector(("undo:")), "z"),
            item("다시 실행", Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item("오려두기", #selector(NSText.cut(_:)), "x"),
            item("복사하기", #selector(NSText.copy(_:)), "c"),
            item("붙여넣기", #selector(NSText.paste(_:)), "v"),
            item("삭제", #selector(NSText.delete(_:))),
            item("전체 선택", #selector(NSText.selectAll(_:)), "a"),
            .separator(),
            find("찾기…", .showFindInterface, "f"),
            find("찾기 및 바꾸기…", .showReplaceInterface, "f", [.command, .option]),
            find("다음 찾기", .nextMatch, "g"),
            find("이전 찾기", .previousMatch, "g", [.command, .shift]),
            find("선택 부분을 찾기에 사용", .setSearchString, "e"),
        ])
    }

    private func viewMenu() -> NSMenu {
        // 자판에서 ⌘+ 는 ⇧ 없이 ⌘= 로도 눌리므로 보이지 않는 항목을 하나 더 둔다.
        let enlargeWithoutShift = item("글자 크게", #selector(AppDelegate.enlargeText(_:)), "=")
        enlargeWithoutShift.isHidden = true
        enlargeWithoutShift.allowsKeyEquivalentWhenHidden = true
        return menu("보기", [
            item("보기 모드", #selector(MemoWindowController.togglePreview(_:)), "v", [.command, .shift]),
            .separator(),
            item("글꼴…", #selector(AppDelegate.showFontPanel(_:)), "t"),
            .separator(),
            item("글자 크게", #selector(AppDelegate.enlargeText(_:)), "+"),
            enlargeWithoutShift,
            item("글자 작게", #selector(AppDelegate.shrinkText(_:)), "-"),
            item("기본 크기", #selector(AppDelegate.resetTextSize(_:)), "0"),
            .separator(),
            item("자동 줄바꿈", #selector(AppDelegate.toggleWrapping(_:))),
        ])
    }

    private func readingMenu() -> NSMenu {
        menu("읽어 주기", [
            item("메모 읽어 주기", #selector(MemoWindowController.readAloud(_:)), "r", [.command, .shift]),
            item("커서부터 읽어 주기", #selector(MemoWindowController.readAloudFromCursor(_:)), "r", [.command, .option]),
            item("읽기 정지", #selector(AppDelegate.stopReading(_:)), "."),
            .separator(),
            submenu(readingMenus.voiceMenu),
            submenu(readingMenus.speedMenu),
        ])
    }

    private func windowMenu() -> NSMenu {
        let menu = menu("윈도우", [
            item("최소화", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("확대/축소", #selector(NSWindow.performZoom(_:))),
            .separator(),
            item("모두 앞으로 가져오기", #selector(NSApplication.arrangeInFront(_:))),
        ])
        NSApp.windowsMenu = menu
        return menu
    }

    // MARK: - 만들기 도우미

    private func menu(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
        let menu = NSMenu(title: title)
        menu.items = items
        return menu
    }

    private func submenu(_ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: menu.title, action: nil, keyEquivalent: "")
        item.submenu = menu
        return item
    }

    private func item(
        _ title: String,
        _ action: Selector,
        _ key: String = "",
        _ modifiers: NSEvent.ModifierFlags = .command
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        return item
    }

    private func find(
        _ title: String,
        _ action: NSTextFinder.Action,
        _ key: String,
        _ modifiers: NSEvent.ModifierFlags = .command
    ) -> NSMenuItem {
        let item = item(title, #selector(NSResponder.performTextFinderAction(_:)), key, modifiers)
        item.tag = action.rawValue
        return item
    }
}
