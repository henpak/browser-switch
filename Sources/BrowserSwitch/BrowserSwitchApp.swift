#if canImport(AppKit)
import AppKit
import BrowserSwitchCore

@main
enum BrowserSwitchApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        // Menu bar only: no Dock icon, no main window (also set via LSUIElement in Info.plist,
        // this line makes `swift run` behave the same).
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) {
            app.run()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let profileSource = BraveProfileSource(
        localStateURL: BraveProfileSource.defaultLocalStateURL(home: FileManager.default.homeDirectoryForCurrentUser)
    )
    private let ruleFile = RuleFile(url: RuleFile.defaultURL(home: FileManager.default.homeDirectoryForCurrentUser))
    private let launcher = BraveLauncher()
    private let picker = PickerController()
    private var statusMenu: StatusMenu?
    /// Links handed to Brave, for "Letzte Links". Memory only.
    private var recentLinks = RecentLinks()

    func applicationDidFinishLaunching(_ notification: Notification) {
        removeLegacyTargetProfile()
        statusMenu = StatusMenu(
            ruleFile: ruleFile,
            recentLinks: { [weak self] in self?.recentLinks.entries ?? [] },
            onSelectRecent: { [weak self] url in
                Log.event("picker from recent links")
                self?.route(url, optionHeld: true)
            }
        )
    }

    /// macOS delivers links (http/https) and files (HTML) opened with BrowserSwitch here.
    func application(_ application: NSApplication, open urls: [URL]) {
        // ⌥ held while clicking the link is still down when macOS delivers it.
        let optionHeld = NSEvent.modifierFlags.contains(.option)
        Log.event("open event option=\(optionHeld) count=\(urls.count)")
        for url in urls {
            guard LaunchArguments.isSupported(url) else {
                Log.event("ignored unsupported URL scheme: \(url.scheme ?? "-")")
                continue
            }
            route(url, optionHeld: optionHeld)
        }
    }

    private func route(_ url: URL, optionHeld: Bool) {
        guard launcher.isBraveInstalled else {
            Alerts.braveMissing(url: url)
            return
        }

        let ruleState = ruleFile.load()
        switch ruleState {
        case .invalid:
            Log.event("rule file invalid, ignoring rules")
        case .ok(_, let skipped) where skipped > 0:
            Log.event("rule file: skipped \(skipped) invalid entries")
        default:
            break
        }

        let route = LinkRouter.decide(url: url, rules: ruleState.rules, optionHeld: optionHeld) { [profileSource] in
            profileSource.load()
        }
        switch route {
        case .openActive:
            openInActiveProfile(url)
        case .open(let profile):
            open(url, in: profile)
        case .profilesUnreadable:
            if Alerts.profilesUnreadable(url: url) {
                openInActiveProfile(url)
            }
        case .picker(let state):
            Log.event("show picker" + (state.missingProfileName != nil ? " (rule profile missing)" : ""))
            picker.show(state) { [weak self] result in
                self?.handle(result, url: url)
            }
        }
    }

    private func handle(_ result: PickerResult, url: URL) {
        switch result {
        case .openOnce(let profile):
            open(url, in: profile)
        case .openAndSave(let profile, let rule):
            open(url, in: profile)
            save(rule)
        }
    }

    private func open(_ url: URL, in profile: BraveProfile) {
        launcher.open(url, in: profile)
        recentLinks.add(RecentLink(url: url, profileName: profile.name))
    }

    private func openInActiveProfile(_ url: URL) {
        launcher.openWithoutProfile(url)
        recentLinks.add(RecentLink(url: url, profileName: nil))
    }

    private func save(_ rule: Rule) {
        let state = ruleFile.load()
        guard state != .invalid else {
            Log.event("rule not saved: rule file invalid")
            Alerts.ruleNotSaved(reason: "Die Regeldatei ist fehlerhaft und wird nicht überschrieben. Öffne sie über „Regeln bearbeiten …“ im Menü.")
            return
        }
        var rules = state.rules
        rules.upsert(rule)
        do {
            try ruleFile.save(rules)
            Log.event("rule saved: level=\(rule.level.rawValue) profile=\(rule.profileDirectory)")
        } catch {
            Log.event("rule not saved: \(error)")
            Alerts.ruleNotSaved(reason: error.localizedDescription)
        }
    }

    /// The target profile of the feasibility test is gone; drop its stored values.
    private func removeLegacyTargetProfile() {
        UserDefaults.standard.removeObject(forKey: "targetProfileDirectory")
        UserDefaults.standard.removeObject(forKey: "targetProfileName")
    }
}

#else

@main
enum BrowserSwitchApp {
    static func main() {
        print("BrowserSwitch runs on macOS only.")
    }
}

#endif
