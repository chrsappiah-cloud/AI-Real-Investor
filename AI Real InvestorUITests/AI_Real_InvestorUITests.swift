import XCTest

final class AI_Real_InvestorUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunchShowsInvestorWorkspace() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["AI Real Investor"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Portfolio value"].exists)
        XCTAssertTrue(app.staticTexts["Deal Pipeline"].exists)
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
