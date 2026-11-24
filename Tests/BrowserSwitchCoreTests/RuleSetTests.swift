import Foundation
import XCTest
@testable import BrowserSwitchCore

final class RuleSetTests: XCTestCase {
    private func rule(_ level: RuleLevel, _ pattern: String, _ directory: String) -> Rule {
        Rule(level: level, pattern: pattern, profileDirectory: directory, profileName: directory)
    }

    // Spec link-rules, "Host schlägt Domain"
    func testHostBeatsDomain() {
        let set = RuleSet([rule(.domain, "sharepoint.com", "Kunde"), rule(.host, "contoso.sharepoint.com", "Arbeit")])
        XCTAssertEqual(set.bestMatch(for: URL(string: "https://contoso.sharepoint.com/x")!)?.profileDirectory, "Arbeit")
    }

    func testLinkBeatsHost() {
        let set = RuleSet([rule(.host, "contoso.sharepoint.com", "Arbeit"), rule(.link, "contoso.sharepoint.com/sites/HR", "Privat")])
        XCTAssertEqual(set.bestMatch(for: URL(string: "https://contoso.sharepoint.com/sites/HR?a=1")!)?.profileDirectory, "Privat")
        XCTAssertEqual(set.bestMatch(for: URL(string: "https://contoso.sharepoint.com/sites/IT")!)?.profileDirectory, "Arbeit")
    }

    // Spec link-rules, "Anderer Host derselben Domain"
    func testOtherHostOfSameDomainHasNoRule() {
        let set = RuleSet([rule(.host, "contoso.sharepoint.com", "Arbeit")])
        XCTAssertNil(set.bestMatch(for: URL(string: "https://fabrikam.sharepoint.com/")!))
    }

    func testDomainMatchesSubdomain() {
        let set = RuleSet([rule(.domain, "kunde.de", "Kunde")])
        XCTAssertEqual(set.bestMatch(for: URL(string: "https://portal.kunde.de/login")!)?.profileDirectory, "Kunde")
    }

    func testNoRulesForFiles() {
        let set = RuleSet([rule(.host, "tmp", "Arbeit")])
        XCTAssertNil(set.bestMatch(for: URL(fileURLWithPath: "/tmp/a.html")))
    }

    func testFirstDuplicateWins() {
        let set = RuleSet([rule(.host, "a.de", "Eins"), rule(.host, "a.de", "Zwei")])
        XCTAssertEqual(set.bestMatch(for: URL(string: "https://a.de/")!)?.profileDirectory, "Eins")
    }

    // Spec profile-picker, "Regel ersetzen"
    func testUpsertReplacesSameLevelAndPattern() {
        var set = RuleSet([rule(.host, "contoso.sharepoint.com", "Kunde")])
        set.upsert(rule(.host, "contoso.sharepoint.com", "Arbeit"))
        XCTAssertEqual(set.rules, [rule(.host, "contoso.sharepoint.com", "Arbeit")])
    }

    func testUpsertRemovesDuplicates() {
        var set = RuleSet([rule(.host, "a.de", "Eins"), rule(.domain, "a.de", "X"), rule(.host, "a.de", "Zwei")])
        set.upsert(rule(.host, "a.de", "Drei"))
        XCTAssertEqual(set.rules, [rule(.host, "a.de", "Drei"), rule(.domain, "a.de", "X")])
    }

    func testUpsertKeepsOtherLevels() {
        var set = RuleSet([rule(.domain, "sharepoint.com", "Kunde")])
        set.upsert(rule(.host, "contoso.sharepoint.com", "Arbeit"))
        XCTAssertEqual(set.rules, [rule(.domain, "sharepoint.com", "Kunde"), rule(.host, "contoso.sharepoint.com", "Arbeit")])
    }
}
