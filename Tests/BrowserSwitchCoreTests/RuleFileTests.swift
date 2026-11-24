import Foundation
import XCTest
@testable import BrowserSwitchCore

final class RuleFileTests: XCTestCase {
    private var dir: URL!
    private var file: RuleFile!

    private let arbeit = Rule(level: .host, pattern: "contoso.sharepoint.com", profileDirectory: "Profile 1", profileName: "Arbeit")
    private let link = Rule(level: .link, pattern: "example.com/a/b", profileDirectory: "Default", profileName: "Privat")

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        // The directory itself does not exist yet: save/createIfMissing must create it.
        file = RuleFile(url: dir.appendingPathComponent("BrowserSwitch/rules.json"))
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: dir)
    }

    private func writeRaw(_ text: String) throws {
        try FileManager.default.createDirectory(at: file.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file.url)
    }

    private func readRaw() throws -> String {
        String(decoding: try Data(contentsOf: file.url), as: UTF8.self)
    }

    func testDefaultPath() {
        let url = RuleFile.defaultURL(home: URL(fileURLWithPath: "/Users/alice"))
        XCTAssertEqual(url.path, "/Users/alice/Library/Application Support/BrowserSwitch/rules.json")
    }

    func testMissing() {
        XCTAssertEqual(file.load(), .missing)
        XCTAssertEqual(file.load().rules, RuleSet())
    }

    // Spec link-rules, "Neustart"
    func testRoundTrip() throws {
        try file.save(RuleSet([arbeit, link]))
        XCTAssertEqual(file.load(), .ok(RuleSet([arbeit, link]), skippedEntries: 0))
    }

    func testReadableFormat() throws {
        try file.save(RuleSet([link]))
        XCTAssertEqual(try readRaw(), """
        {
          "rules" : [
            {
              "level" : "link",
              "pattern" : "example.com/a/b",
              "profileDirectory" : "Default",
              "profileName" : "Privat"
            }
          ],
          "version" : 1
        }

        """)
    }

    // Spec link-rules, "Kaputtes JSON"
    func testInvalidJSONIsNeverOverwritten() throws {
        try writeRaw("{ broken")
        XCTAssertEqual(file.load(), .invalid)
        XCTAssertEqual(file.load().rules, RuleSet())
        XCTAssertThrowsError(try file.save(RuleSet([arbeit]))) { error in
            XCTAssertEqual(error as? RuleFileError, .refusingToOverwriteInvalidFile)
        }
        try file.createIfMissing()
        XCTAssertEqual(try readRaw(), "{ broken")
    }

    func testUnknownVersionIsInvalid() throws {
        try writeRaw(#"{"version": 2, "rules": []}"#)
        XCTAssertEqual(file.load(), .invalid)
    }

    func testMissingRulesArrayIsInvalid() throws {
        try writeRaw(#"{"version": 1}"#)
        XCTAssertEqual(file.load(), .invalid)
    }

    func testSkipsSingleInvalidEntries() throws {
        try writeRaw("""
        {"version": 1, "rules": [
          {"level": "host", "pattern": "contoso.sharepoint.com", "profileDirectory": "Profile 1", "profileName": "Arbeit"},
          {"level": "subdomain", "pattern": "x.de", "profileDirectory": "Default", "profileName": "Privat"},
          {"level": "host", "pattern": "y.de", "profileName": "Privat"},
          {"level": "host", "pattern": "", "profileDirectory": "Default", "profileName": "Privat"},
          {"level": "link", "pattern": "no-path", "profileDirectory": "Default", "profileName": "Privat"}
        ]}
        """)
        XCTAssertEqual(file.load(), .ok(RuleSet([arbeit]), skippedEntries: 4))
    }

    func testNormalizesHandWrittenPatterns() throws {
        try writeRaw("""
        {"version": 1, "rules": [
          {"level": "host", "pattern": " Contoso.SharePoint.com. ", "profileDirectory": "Profile 1", "profileName": "Arbeit"},
          {"level": "link", "pattern": "Example.COM/a/B", "profileDirectory": "Default", "profileName": "Privat"}
        ]}
        """)
        XCTAssertEqual(file.load().rules.rules.map(\.pattern), ["contoso.sharepoint.com", "example.com/a/B"])
    }

    // Spec link-rules, "Von Hand geändert"
    func testHandEditIsSeenOnNextLoad() throws {
        try file.save(RuleSet([arbeit, link]))
        try file.save(RuleSet([link]))
        XCTAssertEqual(file.load().rules, RuleSet([link]))
    }

    func testCreateIfMissing() throws {
        try file.createIfMissing()
        XCTAssertEqual(file.load(), .ok(RuleSet(), skippedEntries: 0))
        try file.save(RuleSet([arbeit]))
        try file.createIfMissing()
        XCTAssertEqual(file.load().rules, RuleSet([arbeit]))
    }
}
