import XCTest
@testable import BoykotDedektifi

final class AppConfigTests: XCTestCase {
    func testHTTPSURLIsAccepted() {
        XCTAssertNotNil(
            AppConfig.validatedDataURL("https://raw.githubusercontent.com/user/repo/main/data/brands.json")
        )
    }

    func testWhitespaceIsTrimmed() {
        XCTAssertEqual(
            AppConfig.validatedDataURL("  https://example.com/brands.json \n")?.absoluteString,
            "https://example.com/brands.json"
        )
    }

    func testPlainHTTPIsRejected() {
        XCTAssertNil(AppConfig.validatedDataURL("http://example.com/brands.json"))
    }

    func testLocalhostHTTPIsAllowedForDevelopment() {
        XCTAssertNotNil(AppConfig.validatedDataURL("http://localhost:8000/brands.json"))
        XCTAssertNotNil(AppConfig.validatedDataURL("http://127.0.0.1:8000/brands.json"))
    }

    func testUnsupportedSchemesAreRejected() {
        XCTAssertNil(AppConfig.validatedDataURL("ftp://example.com/brands.json"))
        XCTAssertNil(AppConfig.validatedDataURL("file:///tmp/brands.json"))
        XCTAssertNil(AppConfig.validatedDataURL(""))
        XCTAssertNil(AppConfig.validatedDataURL("example.com/brands.json"))
        XCTAssertNil(AppConfig.validatedDataURL("https://"))
    }

    func testTemplatePlaceholdersAreRejected() {
        XCTAssertNil(
            AppConfig.validatedDataURL("https://raw.githubusercontent.com/OWNER/REPO/main/data/brands.json")
        )
        XCTAssertNil(AppConfig.validatedDataURL("https://example.com/$(BOYKOT_DATA_URL)"))
    }

    func testHTTPSHostIsRequired() {
        XCTAssertNotNil(AppConfig.validatedDataURL("https://example.com"))
        XCTAssertNil(AppConfig.validatedDataURL("https:///brands.json"))
    }
}
