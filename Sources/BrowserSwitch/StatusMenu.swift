#if canImport(AppKit)
import AppKit
import BrowserSwitchCore

/// The menu bar icon and its menu: rules, default browser status, quit.
/// The menu is rebuilt every time it opens, so the rule file's state is always current.
@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private let ruleFile: RuleFile
    private let recentLinks: () -> [RecentLink]
    private let onSelectRecent: (URL) -> Void

    init(ruleFile: RuleFile, recentLinks: @escaping () -> [RecentLink], onSelectRecent: @escaping (URL) -> Void) {
        self.ruleFile = ruleFile
        self.recentLinks = recentLinks
        self.onSelectRecent = onSelectRecent
        super.init()

        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "arrow.triangle.branch", accessibilityDescription: "BrowserSwitch")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "BrowserSwitch"
        }
        menu.autoenablesItems = false
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuild()
    }

    private func rebuild() {
        menu.removeAllItems()
        menu.addItem(disabledItem("⌥-Klick auf einen Link: Profil wählen"))
        menu.addItem(recentLinksItem())
        menu.addItem(.separator())

        if ruleFile.load() == .invalid {
            let item = disabledItem("Regeldatei fehlerhaft")
            item.image = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: nil)
            menu.addItem(item)
        }
        let edit = NSMenuItem(title: "Regeln bearbeiten …", action: #selector(editRules), keyEquivalent: "")
        edit.target = self
        menu.addItem(edit)

        menu.addItem(.separator())
        if DefaultBrowser.isDefault {
            let item = disabledItem("Ist Standardbrowser")
            item.state = .on
            menu.addItem(item)
        } else {
            let item = NSMenuItem(title: "Als Standardbrowser festlegen …", action: #selector(makeDefault), keyEquivalent: "")
            item.target = self
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "BrowserSwitch beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    /// "Letzte Links" submenu: newest first, each entry opens the picker for its link.
    private func recentLinksItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Letzte Links", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        let links = recentLinks()
        if links.isEmpty {
            submenu.addItem(disabledItem("Noch keine Links geöffnet"))
        }
        for link in links {
            let entry = NSMenuItem(title: link.menuTitle(), action: #selector(selectRecent(_:)), keyEquivalent: "")
            entry.target = self
            entry.representedObject = link.url
            entry.toolTip = link.url.absoluteString
            let profile = link.profileName ?? "aktives Profil"
            entry.attributedTitle = Self.title(link.menuTitle(), detail: profile)
            submenu.addItem(entry)
        }
        if !links.isEmpty {
            submenu.addItem(.separator())
            submenu.addItem(disabledItem("Eintrag wählen: Profil wählen und Regel merken"))
        }
        item.submenu = submenu
        return item
    }

    @objc private func selectRecent(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        // Show the panel after the menu has closed, so it can take keyboard input.
        DispatchQueue.main.async { [onSelectRecent] in
            onSelectRecent(url)
        }
    }

    /// "host/path   Profil" with the profile in secondary color.
    private static func title(_ text: String, detail: String) -> NSAttributedString {
        let font = NSFont.menuFont(ofSize: 0)
        let result = NSMutableAttributedString(string: text, attributes: [.font: font])
        result.append(NSAttributedString(string: "   " + detail, attributes: [
            .font: font,
            .foregroundColor: NSColor.secondaryLabelColor,
        ]))
        return result
    }

    /// Opens `rules.json` in the default app for JSON files, or TextEdit if there is none.
    @objc private func editRules() {
        do {
            try ruleFile.createIfMissing()
        } catch {
            Log.event("cannot create rule file: \(error)")
            Alerts.ruleNotSaved(reason: error.localizedDescription)
            return
        }
        let workspace = NSWorkspace.shared
        if workspace.urlForApplication(toOpen: ruleFile.url) != nil {
            workspace.open(ruleFile.url)
        } else if let textEdit = workspace.urlForApplication(withBundleIdentifier: "com.apple.TextEdit") {
            workspace.open([ruleFile.url], withApplicationAt: textEdit, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    @objc private func makeDefault() {
        DefaultBrowser.makeDefault()
    }

    private func disabledItem(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
}
#endif
