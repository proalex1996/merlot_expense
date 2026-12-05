//
//  merlot_tracking_appUITests.swift
//  merlot_tracking_appUITests
//
//  Created by Tinh on 1/12/26.
//

import XCTest

final class merlot_tracking_appUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testExample() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-logout"]
        app.launch()

        XCTAssertTrue(app.staticTexts["auth.title"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["auth.submit"].exists)
    }

    @MainActor
    func testExpenseFormValidationAndSave() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-mode", "--ui-test-expenses"]
        app.launch()

        let addExpense = app.buttons["expense.add"]
        XCTAssertTrue(addExpense.waitForExistence(timeout: 10))
        addExpense.tap()

        let saveButton = app.buttons["form.save"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        saveButton.tap()
        XCTAssertTrue(app.descendants(matching: .any)["expense.formError"].waitForExistence(timeout: 3))

        let titleField = app.textFields["expense.titleField"]
        let amountField = app.textFields["expense.amountField"]
        titleField.tap()
        titleField.typeText("Lunch")
        amountField.tap()
        amountField.typeText("125000")
        saveButton.tap()

        XCTAssertTrue(app.staticTexts["Lunch"].waitForExistence(timeout: 5))

        app.buttons["expense.entries"].tap()
        XCTAssertTrue(app.navigationBars["Entries"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()

        app.buttons["expense.manageCategories"].tap()
        XCTAssertTrue(app.navigationBars["Categories"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }

}
