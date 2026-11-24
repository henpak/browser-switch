import Foundation
import XCTest
@testable import BrowserSwitchCore

final class RuleTests: XCTestCase {
    private let example = URL(string: "https://contoso.sharepoint.com/sites/HR/Doc.aspx?x=1#top")!
    private let arbeit = BraveProfile(directory: "Profile 1", name: "Arbeit", color: .gray)

    // Spec link-rules, "Ebenen an einem Beispiel"
    func testPatternsOfSpecExample() {
        XCTAssertEqual(RulePattern.pattern(level: .link, url: example), "contoso.sharepoint.com/sites/HR/Doc.aspx")
        XCTAssertEqual(RulePattern.pattern(level: .host, url: example), "contoso.sharepoint.com")
        XCTAssertEqual(RulePattern.pattern(level: .domain, url: example), "sharepoint.com")
    }

    func testPortAndCaseOfHost() {
        let url = URL(string: "HTTPS://Contoso.SharePoint.com:8443/Sites/HR")!
        XCTAssertEqual(RulePattern.pattern(level: .host, url: url), "contoso.sharepoint.com")
        // Path case is kept.
        XCTAssertEqual(RulePattern.pattern(level: .link, url: url), "contoso.sharepoint.com/Sites/HR")
    }

    func testEmptyPathBecomesSlash() {
        XCTAssertEqual(RulePattern.pattern(level: .link, url: URL(string: "https://example.com")!), "example.com/")
        XCTAssertEqual(RulePattern.pattern(level: .link, url: URL(string: "https://example.com/?q=1")!), "example.com/")
    }

    func testPercentEncodingIsKept() {
        let url = URL(string: "https://example.com/a%20b/c")!
        XCTAssertEqual(RulePattern.pattern(level: .link, url: url), "example.com/a%20b/c")
    }

    func testNoPatternForFilesAndOtherSchemes() {
        XCTAssertNil(RulePattern.pattern(level: .host, url: URL(fileURLWithPath: "/tmp/a.html")))
        XCTAssertNil(RulePattern.pattern(level: .host, url: URL(string: "mailto:a@example.com")!))
    }

    func testNoDomainPatternForIP() {
        let url = URL(string: "http://192.168.1.10/admin")!
        XCTAssertNil(RulePattern.pattern(level: .domain, url: url))
        XCTAssertEqual(RulePattern.pattern(level: .host, url: url), "192.168.1.10")
    }

    func testRuleFromURL() {
        let rule = Rule(level: .host, url: example, profile: arbeit)
        XCTAssertEqual(rule, Rule(level: .host, pattern: "contoso.sharepoint.com", profileDirectory: "Profile 1", profileName: "Arbeit"))
    }

    // Spec link-rules, "Groß- und Kleinschreibung"
    func testHostRuleMatchesIgnoringCase() {
        let rule = Rule(level: .host, pattern: "contoso.sharepoint.com", profileDirectory: "Profile 1", profileName: "Arbeit")
        XCTAssertTrue(rule.matches(URL(string: "https://Contoso.SharePoint.com/x")!))
        XCTAssertFalse(rule.matches(URL(string: "https://fabrikam.sharepoint.com/x")!))
    }

    func testLinkRuleIgnoresQueryAndFragment() {
        let rule = Rule(level: .link, url: example, profile: arbeit)!
        XCTAssertTrue(rule.matches(URL(string: "https://contoso.sharepoint.com/sites/HR/Doc.aspx?other=2")!))
        XCTAssertFalse(rule.matches(URL(string: "https://contoso.sharepoint.com/sites/HR/Other.aspx")!))
    }

    func testDomainRuleMatchesSubdomainsButNotLookalikes() {
        let rule = Rule(level: .domain, pattern: "sharepoint.com", profileDirectory: "Profile 2", profileName: "Kunde")
        XCTAssertTrue(rule.matches(URL(string: "https://sharepoint.com/")!))
        XCTAssertTrue(rule.matches(URL(string: "https://a.b.sharepoint.com/")!))
        XCTAssertFalse(rule.matches(URL(string: "https://evilsharepoint.com/")!))
    }

    // Spec link-rules, "Mehrteilige Endung"
    func testDomainRuleForMultiLabelSuffix() {
        let rule = Rule(level: .domain, url: URL(string: "https://portal.kunde.co.uk/login")!, profile: arbeit)!
        XCTAssertEqual(rule.pattern, "kunde.co.uk")
        XCTAssertTrue(rule.matches(URL(string: "https://mail.kunde.co.uk/")!))
        XCTAssertFalse(rule.matches(URL(string: "https://andere.co.uk/")!))
    }

    func testCodableShape() throws {
        let rule = Rule(level: .host, pattern: "contoso.sharepoint.com", profileDirectory: "Profile 1", profileName: "Arbeit")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let json = String(decoding: try encoder.encode(rule), as: UTF8.self)
        XCTAssertEqual(json, #"{"level":"host","pattern":"contoso.sharepoint.com","profileDirectory":"Profile 1","profileName":"Arbeit"}"#)
    }
}
