//
//  merlot_tracking_appUITestsLaunchTests.swift
//  merlot_tracking_appUITests
//
//  Created by Tinh on 1/12/26.
//

import XCTest

final class merlot_tracking_appUITestsLaunchTests: XCTestCase {

    override class var runsForEachTargetApplicationUIConfiguration: Bool {
        true
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunch() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-logout"]
        app.launch()

        XCTAssertTrue(app.staticTexts["auth.title"].waitForExistence(timeout: 5))

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Launch Screen"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
