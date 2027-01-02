import AppKit
import NotepadCore

/// 음성과 속도를 고르는 하위 메뉴. 열 때마다 설치된 음성을 다시 찾는다.
@MainActor
final class ReadingMenus: NSObject, NSMenuDelegate {
    let voiceMenu = NSMenu(title: "음성")
    let speedMenu = NSMenu(title: "속도")

    override init() {
        super.init()
        voiceMenu.delegate = self
        speedMenu.delegate = self
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let controller = ReadAloudController.shared
        let settings = controller.settings
        if menu === voiceMenu {
            let voices = controller.installedVoices
            let current = settings.voice(from: voices)
            menu.items = voices.map { voice in
                item(voice.name, #selector(chooseVoice(_:)), voice.id, isOn: voice == current)
            }
            if voices.isEmpty { menu.addItem(withTitle: "설치된 한국어 음성 없음", action: nil, keyEquivalent: "") }
            menu.addItem(.separator())
            menu.addItem(item("더 많은 음성 받기…", #selector(openVoiceSettings(_:)), nil, isOn: false))
        } else {
            menu.items = ReadingSettings.Speed.allCases.map { speed in
                item(speed.title, #selector(chooseSpeed(_:)), speed.rawValue, isOn: speed == settings.speed)
            }
        }
    }

    private func item(_ title: String, _ action: Selector, _ value: String?, isOn: Bool) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.representedObject = value
        item.state = isOn ? .on : .off
        return item
    }

    @objc private func chooseVoice(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        ReadAloudController.shared.apply(.voice(id: id))
    }

    @objc private func chooseSpeed(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? String, let speed = ReadingSettings.Speed(rawValue: value) else { return }
        ReadAloudController.shared.apply(.speed(speed))
    }

    @objc private func openVoiceSettings(_ sender: Any?) {
        let address = "x-apple.systempreferences:com.apple.Accessibility-Settings.extension?SpokenContent"
        if let url = URL(string: address) { NSWorkspace.shared.open(url) }
    }
}
