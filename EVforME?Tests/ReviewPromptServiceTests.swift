//
//  ReviewPromptServiceTests.swift
//  EVforME?Tests
//

import XCTest
@testable import EVforME_

final class ReviewPromptServiceTests: XCTestCase {

    func testLaunchArgumentDisablesReviewPrompt() {
        XCTAssertTrue(
            ReviewPromptService.isDisabledByLaunchArguments([
                "-UITesting",
                ReviewPromptService.uiTestDisableReviewPromptArgument
            ])
        )
        XCTAssertFalse(
            ReviewPromptService.isDisabledByLaunchArguments(["-UITesting", "-DisableAnimations"])
        )
    }

    func testShouldRequestReviewFalseWhenUITestFlagSet() {
        let allowed = ReviewPromptService.shouldRequestReview(
            verdictCount: 5,
            lastPromptAt: nil,
            disableForUITest: true
        )
        XCTAssertFalse(allowed, "UITest flag must suppress StoreKit review")
    }

    func testShouldRequestReviewTrueWhenEnoughVerdictsAndNoFlag() {
        let allowed = ReviewPromptService.shouldRequestReview(
            verdictCount: 2,
            lastPromptAt: nil,
            disableForUITest: false
        )
        XCTAssertTrue(allowed, "Without UITest flag, existing threshold logic must still allow a prompt")
    }

    func testShouldRequestReviewFalseWhenBelowThresholdWithoutFlag() {
        let allowed = ReviewPromptService.shouldRequestReview(
            verdictCount: 1,
            lastPromptAt: nil,
            disableForUITest: false
        )
        XCTAssertFalse(allowed)
    }

    func testShouldRequestReviewRespectsCooldownCooldownWithoutFlag() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let recent = now.timeIntervalSince1970 - (10 * 86_400)
        let blocked = ReviewPromptService.shouldRequestReview(
            verdictCount: 5,
            lastPromptAt: recent,
            now: now,
            disableForUITest: false
        )
        XCTAssertFalse(blocked)

        let old = now.timeIntervalSince1970 - (100 * 86_400)
        let allowed = ReviewPromptService.shouldRequestReview(
            verdictCount: 5,
            lastPromptAt: old,
            now: now,
            disableForUITest: false
        )
        XCTAssertTrue(allowed)
    }
}
