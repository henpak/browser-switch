import XCTest
@testable import BrowserSwitchCore

final class RegistrableDomainTests: XCTestCase {
    func testTwoLabelSuffix() {
        XCTAssertEqual(RegistrableDomain.of(host: "contoso.sharepoint.com"), "sharepoint.com")
        XCTAssertEqual(RegistrableDomain.of(host: "a.b.example.de"), "example.de")
    }

    func testHostIsAlreadyTheDomain() {
        XCTAssertEqual(RegistrableDomain.of(host: "example.com"), "example.com")
    }

    func testMultiLabelSuffix() {
        XCTAssertEqual(RegistrableDomain.of(host: "portal.kunde.co.uk"), "kunde.co.uk")
        XCTAssertEqual(RegistrableDomain.of(host: "kunde.co.uk"), "kunde.co.uk")
        XCTAssertEqual(RegistrableDomain.of(host: "www.firma.co.at"), "firma.co.at")
    }

    func testBareMultiLabelSuffixHasNoDomain() {
        XCTAssertNil(RegistrableDomain.of(host: "co.uk"))
    }

    func testCaseAndTrailingDot() {
        XCTAssertEqual(RegistrableDomain.of(host: "Contoso.SharePoint.COM."), "sharepoint.com")
    }

    func testNoDomain() {
        XCTAssertNil(RegistrableDomain.of(host: "localhost"))
        XCTAssertNil(RegistrableDomain.of(host: "intranet"))
        XCTAssertNil(RegistrableDomain.of(host: "192.168.1.10"))
        XCTAssertNil(RegistrableDomain.of(host: "::1"))
        XCTAssertNil(RegistrableDomain.of(host: "[::1]"))
        XCTAssertNil(RegistrableDomain.of(host: ""))
        XCTAssertNil(RegistrableDomain.of(host: "a..b"))
    }
}
