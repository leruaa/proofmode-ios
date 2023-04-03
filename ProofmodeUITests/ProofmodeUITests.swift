//
//  ProofmodeUITests.swift
//  ProofmodeUITests
//
//  Created by N-Pex on 2023-02-07.
//

import XCTest

final class ProofmodeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
    }

    func testOnboarding() throws {
        let app = XCUIApplication()
        let timeout = TimeInterval(5)
        
        app.uninstall()
        
        XCUIApplication().launchArguments += ["-AppleLanguages", "(en)"]
        XCUIApplication().launchArguments += ["-AppleLocale", "en_US"]
        
        app.launch()
        
        addUIInterruptionMonitor(withDescription: "Photos Access Alert") { (alert) -> Bool in
            if alert.label == "“Proofmode” Would Like to Access Your Photos" {
                alert.buttons["Allow Access to All Photos"].tap()
                return true
            }
            return false
        }
                
        let getStartedButton = app.buttons["Get Started"]
        if getStartedButton.waitForExistence(timeout: timeout) {
            getStartedButton.tap()
        } else {
            XCTFail("Did not find 'get started' button")
        }
        
        let nextButton = app.buttons["next"]
        XCTAssertTrue(nextButton.exists)
        nextButton.tap()
        nextButton.tap()
        nextButton.tap()
        nextButton.tap()
        
        let continueButton = app.buttons["Continue"]
        XCTAssertTrue(continueButton.exists)
        continueButton.tap()
        
        let title = app.staticTexts["Activities"]
        XCTAssertTrue(title.exists, "Expected main app status!")
    }
    
    func testCameraWithNoPhotoLibPermission() throws {
        let app = XCUIApplication()
        let timeout = TimeInterval(5)
       
        app.resetAuthorizationStatus(for: .photos)
        app.launch()

        // Wait for photo lib alert and press 'Don´t Allow´
        // Apple bug: Can't use "label == 'Don´t Allow'" in the predicate below, they probably
        // mess up because of the apostrophe used...
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let predicate = NSPredicate(format: "label CONTAINS 'Don'")
        let doontAllowButton = springboard.buttons.matching(predicate).firstMatch
        if doontAllowButton.waitForExistence(timeout: timeout) {
            doontAllowButton.tap()
        } else {
            XCTFail("Did not find the 'Don´t Allow' option in the photo library access dialog")
        }
        
        
    }
}

// From https://www.jessesquires.com/blog/2021/10/25/delete-app-during-ui-tests/
extension XCUIApplication {
    func uninstall(name: String? = nil) {
        self.terminate()

        let timeout = TimeInterval(5)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

        let appName: String
        if let name = name {
            appName = name
        } else {
            let uiTestRunnerName = Bundle.main.infoDictionary?["CFBundleName"] as! String
            appName = uiTestRunnerName.replacingOccurrences(of: "UITests-Runner", with: "")
        }

        /// use `firstMatch` because icon may appear in iPad dock
        let appIcon = springboard.icons[appName].firstMatch
        if appIcon.waitForExistence(timeout: timeout) {
            appIcon.press(forDuration: 2)
        } else {
            return //Not installed
            //XCTFail("Failed to find app icon named \(appName)")
        }

        let removeAppButton = springboard.buttons["Remove App"]
        if removeAppButton.waitForExistence(timeout: timeout) {
            removeAppButton.tap()
        } else {
            XCTFail("Failed to find 'Remove App'")
        }

        let deleteAppButton = springboard.alerts.buttons["Delete App"]
        if deleteAppButton.waitForExistence(timeout: timeout) {
            deleteAppButton.tap()
        } else {
            XCTFail("Failed to find 'Delete App'")
        }

        let finalDeleteButton = springboard.alerts.buttons["Delete"]
        if finalDeleteButton.waitForExistence(timeout: timeout) {
            finalDeleteButton.tap()
        } else {
            XCTFail("Failed to find 'Delete'")
        }
    }
}
