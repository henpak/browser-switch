import Foundation
import XCTest
@testable import BrowserSwitchCore

final class PickerStateTests: XCTestCase {
    private let privat = BraveProfile(directory: "Default", name: "Privat", color: .gray)
    private let arbeit = BraveProfile(directory: "Profile 1", name: "Arbeit", color: .gray)
    private let kunde = BraveProfile(directory: "Profile 2", name: "Kunde", color: .gray)
    private var three: [BraveProfile] { [privat, arbeit, kunde] }
    private let sharepoint = URL(string: "https://contoso.sharepoint.com/sites/HR?x=1")!

    // Spec profile-picker, "Standard"
    func testDefaultLevelIsHost() {
        let state = PickerState(url: sharepoint, profiles: three)
        XCTAssertEqual(state.level, .host)
        XCTAssertEqual(state.availableLevels, [.once, .link, .host, .domain])
        XCTAssertEqual(state.patternPreview, "contoso.sharepoint.com")
        XCTAssertEqual(state.host, "contoso.sharepoint.com")
    }

    func testDefaultLevelIsExistingRuleLevel() {
        let rule = Rule(level: .domain, pattern: "sharepoint.com", profileDirectory: "Profile 2", profileName: "Kunde")
        XCTAssertEqual(PickerState(url: sharepoint, profiles: three, existingRule: rule).level, .domain)
    }

    // Spec profile-picker, "Umschalten"
    func testTabCycles() {
        var state = PickerState(url: sharepoint, profiles: three)
        state.nextLevel()
        XCTAssertEqual(state.level, .domain)
        XCTAssertEqual(state.patternPreview, "sharepoint.com")
        state.nextLevel()
        XCTAssertEqual(state.level, .once)
        XCTAssertNil(state.patternPreview)
        state.previousLevel()
        state.previousLevel()
        XCTAssertEqual(state.level, .host)
        state.previousLevel()
        XCTAssertEqual(state.level, .link)
        XCTAssertEqual(state.patternPreview, "contoso.sharepoint.com/sites/HR")
    }

    func testSelectOnlyOfferedLevels() {
        var state = PickerState(url: sharepoint, profiles: three)
        state.select(.link)
        XCTAssertEqual(state.level, .link)
        var login = PickerState(url: URL(string: "https://login.live.com/")!, profiles: three)
        login.select(.host)
        XCTAssertEqual(login.level, .once)
    }

    func testNoDomainLevelForIP() {
        let state = PickerState(url: URL(string: "http://192.168.1.10/")!, profiles: three)
        XCTAssertEqual(state.availableLevels, [.once, .link, .host])
    }

    // Spec profile-picker, "Microsoft-Login"
    func testLoginHostOffersOnlyOnce() {
        var state = PickerState(url: URL(string: "https://login.microsoftonline.com/common/oauth2/authorize")!, profiles: three)
        XCTAssertEqual(state.availableLevels, [.once])
        XCTAssertEqual(state.level, .once)
        state.nextLevel()
        XCTAssertEqual(state.level, .once)
    }

    func testLoginHostWithExistingRuleStillOnce() {
        let rule = Rule(level: .host, pattern: "accounts.google.com", profileDirectory: "Default", profileName: "Privat")
        let state = PickerState(url: URL(string: "https://accounts.google.com/")!, profiles: three, existingRule: rule)
        XCTAssertEqual(state.level, .once)
    }

    func testFileOffersOnlyOnce() {
        let state = PickerState(url: URL(fileURLWithPath: "/tmp/a.html"), profiles: three)
        XCTAssertEqual(state.availableLevels, [.once])
        XCTAssertNil(state.host)
    }

    // Spec profile-picker, "Drei Profile" / "Mehr als neun Profile"
    func testDigits() {
        let state = PickerState(url: sharepoint, profiles: three)
        XCTAssertEqual(state.profile(forDigit: 2), arbeit)
        XCTAssertNil(state.profile(forDigit: 4))
        XCTAssertNil(state.profile(forDigit: 0))
        XCTAssertEqual(state.digit(for: kunde), 3)
    }

    func testMoreThanNineProfiles() {
        let eleven = (0..<11).map { BraveProfile(directory: "Profile \($0)", name: "P\($0)", color: .gray) }
        let state = PickerState(url: sharepoint, profiles: eleven)
        XCTAssertEqual(state.profile(forDigit: 9), eleven[8])
        XCTAssertNil(state.profile(forDigit: 10))
        XCTAssertEqual(state.digit(for: eleven[8]), 9)
        XCTAssertNil(state.digit(for: eleven[9]))
        XCTAssertNil(state.digit(for: eleven[10]))
    }

    // Spec profile-picker, "Host merken"
    func testChooseSavesHostRule() {
        let state = PickerState(url: sharepoint, profiles: three)
        XCTAssertEqual(
            state.choose(arbeit),
            .openAndSave(arbeit, Rule(level: .host, pattern: "contoso.sharepoint.com", profileDirectory: "Profile 1", profileName: "Arbeit"))
        )
    }

    // Spec profile-picker, "Nur einmal"
    func testChooseOnce() {
        var state = PickerState(url: sharepoint, profiles: three)
        state.nextLevel()
        state.nextLevel()
        XCTAssertEqual(state.choose(kunde), .openOnce(kunde))
    }
}
