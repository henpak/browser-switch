import Foundation
import XCTest
@testable import BrowserSwitchCore

final class LinkRouterTests: XCTestCase {
    private let privat = BraveProfile(directory: "Default", name: "Privat", color: .gray)
    private let arbeit = BraveProfile(directory: "Profile 1", name: "Arbeit", color: .gray)
    private let kunde = BraveProfile(directory: "Profile 2", name: "Kunde", color: .gray)
    private var snapshot: BraveProfileSnapshot {
        BraveProfileSnapshot(profiles: [privat, arbeit, kunde], lastUsedDirectory: "Profile 2")
    }

    private let sharepoint = URL(string: "https://contoso.sharepoint.com/sites/HR")!
    private let hostRule = Rule(level: .host, pattern: "contoso.sharepoint.com", profileDirectory: "Profile 1", profileName: "Arbeit")
    private let goneRule = Rule(level: .host, pattern: "contoso.sharepoint.com", profileDirectory: "Profile 9", profileName: "Test")

    private func decide(
        _ url: URL, rules: [Rule] = [], option: Bool = false,
        profiles: Result<BraveProfileSnapshot, BraveProfileSourceError>? = nil
    ) -> Route {
        let profiles = profiles ?? .success(snapshot)
        return LinkRouter.decide(url: url, rules: RuleSet(rules), optionHeld: option, loadProfiles: { profiles })
    }

    // Spec link-rules, "Keine Regel"
    func testNoRuleOpensActiveProfile() {
        XCTAssertEqual(decide(sharepoint), .openActive)
    }

    func testNoRuleDoesNotReadProfiles() {
        let route = LinkRouter.decide(url: sharepoint, rules: RuleSet(), optionHeld: false, loadProfiles: {
            XCTFail("profiles must not be read for unknown links")
            return .failure(.unreadable)
        })
        XCTAssertEqual(route, .openActive)
    }

    // Spec link-rules, "Lokale Datei"
    func testFileOpensActiveProfile() {
        XCTAssertEqual(decide(URL(fileURLWithPath: "/tmp/a.html"), rules: [hostRule]), .openActive)
    }

    func testFileWithOptionShowsOnceOnlyPicker() {
        let file = URL(fileURLWithPath: "/tmp/a.html")
        guard case .picker(let state) = decide(file, option: true) else { return XCTFail("expected picker") }
        XCTAssertEqual(state.availableLevels, [.once])
    }

    // Spec link-rules, "Regel vorhanden"
    func testRuleWithExistingProfileOpensIt() {
        XCTAssertEqual(decide(sharepoint, rules: [hostRule]), .open(arbeit))
    }

    // Spec profile-picker, "Unbekannter Link mit ⌥"
    func testOptionWithoutRuleShowsPicker() {
        XCTAssertEqual(decide(sharepoint, option: true), .picker(PickerState(url: sharepoint, profiles: [privat, arbeit, kunde])))
    }

    // Spec profile-picker, "Gemerkter Link mit ⌥"
    func testOptionWithRuleShowsPickerWithRule() {
        guard case .picker(let state) = decide(sharepoint, rules: [hostRule], option: true) else { return XCTFail("expected picker") }
        XCTAssertEqual(state.existingRule, hostRule)
        XCTAssertNil(state.missingProfileName)
        XCTAssertEqual(state.existingRuleProfileDirectory, "Profile 1")
    }

    // Spec profile-picker, "Profil gelöscht"
    func testRuleOnDeletedProfileShowsPickerWithHint() {
        guard case .picker(let state) = decide(sharepoint, rules: [goneRule]) else { return XCTFail("expected picker") }
        XCTAssertEqual(state.missingProfileName, "Test")
        XCTAssertEqual(state.level, .host)
        XCTAssertNil(state.existingRuleProfileDirectory)
    }

    func testRuleOnDeletedProfileWithOptionAlsoShowsHint() {
        guard case .picker(let state) = decide(sharepoint, rules: [goneRule], option: true) else { return XCTFail("expected picker") }
        XCTAssertEqual(state.missingProfileName, "Test")
    }

    // Spec profile-picker, "Profildaten unlesbar"
    func testUnreadableProfiles() {
        XCTAssertEqual(decide(sharepoint, option: true, profiles: .failure(.unreadable)), .profilesUnreadable)
        XCTAssertEqual(decide(sharepoint, rules: [hostRule], profiles: .failure(.unreadable)), .profilesUnreadable)
    }

    // Spec profile-picker, "Brave noch nie gestartet"
    func testBraveNeverStarted() {
        XCTAssertEqual(decide(sharepoint, option: true, profiles: .failure(.notFound)), .openActive)
        XCTAssertEqual(decide(sharepoint, rules: [hostRule], profiles: .failure(.notFound)), .openActive)
    }

    func testNoProfilesAtAll() {
        let empty = BraveProfileSnapshot(profiles: [], lastUsedDirectory: nil)
        XCTAssertEqual(decide(sharepoint, option: true, profiles: .success(empty)), .openActive)
    }
}
