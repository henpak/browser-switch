import Foundation
import XCTest
@testable import BrowserSwitchCore

final class RecentLinksTests: XCTestCase {
    private func link(_ n: Int, _ profile: String? = nil) -> RecentLink {
        RecentLink(url: URL(string: "https://example.com/\(n)")!, profileName: profile)
    }

    func testNewestFirst() {
        var recent = RecentLinks()
        recent.add(link(1, "Arbeit"))
        recent.add(link(2))
        XCTAssertEqual(recent.entries, [link(2), link(1, "Arbeit")])
    }

    func testDuplicateMovesToFront() {
        var recent = RecentLinks()
        recent.add(link(1, "Kunde"))
        recent.add(link(2))
        recent.add(link(1, "Arbeit"))
        XCTAssertEqual(recent.entries, [link(1, "Arbeit"), link(2)])
    }

    // Spec target-profile-menu, "Mehr als zehn Links"
    func testElevenBecomeTen() {
        var recent = RecentLinks()
        for n in 1...11 { recent.add(link(n)) }
        XCTAssertEqual(recent.entries.count, 10)
        XCTAssertEqual(recent.entries.first, link(11))
        XCTAssertFalse(recent.entries.contains(link(1)))
    }

    func testMenuTitle() {
        let url = URL(string: "https://contoso.sharepoint.com/sites/HR/?x=1#top")!
        XCTAssertEqual(RecentLink(url: url, profileName: nil).menuTitle(), "contoso.sharepoint.com/sites/HR")
        XCTAssertEqual(RecentLink(url: URL(string: "https://example.com/")!, profileName: nil).menuTitle(), "example.com")
        XCTAssertEqual(RecentLink(url: URL(fileURLWithPath: "/tmp/seite.html"), profileName: nil).menuTitle(), "seite.html")
    }

    func testMenuTitleIsShortenedInTheMiddle() {
        let long = URL(string: "https://example.com/" + String(repeating: "a", count: 100) + "/ende")!
        let title = RecentLink(url: long, profileName: nil).menuTitle(maxLength: 20)
        XCTAssertEqual(title.count, 20)
        XCTAssertTrue(title.hasPrefix("example.c"))
        XCTAssertTrue(title.contains("…"))
        XCTAssertTrue(title.hasSuffix("/ende"))
    }
}
