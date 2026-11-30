//
//  UITestLaunch.swift
//  EVforME?UITests
//

import XCTest

extension XCUIApplication {
    /// Ensures UI tests never trigger StoreKit `requestReview` (and keeps existing animation flags).
    func launchForUITest() {
        let reviewFlag = "-UITestDisableReviewPrompt"
        if !launchArguments.contains(reviewFlag) {
            launchArguments.append(reviewFlag)
        }
        if !launchArguments.contains("-UITesting") {
            launchArguments.append("-UITesting")
        }
        if !launchArguments.contains("-DisableAnimations") {
            launchArguments.append("-DisableAnimations")
        }
        launch()
    }
}
