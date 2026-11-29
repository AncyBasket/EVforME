//
//  ReviewPromptService.swift
//  EVforME?
//

import Foundation
import StoreKit
import SwiftUI

enum ReviewPromptService {
    /// Launch argument passed by UI tests so StoreKit review never interrupts automation.
    static let uiTestDisableReviewPromptArgument = "-UITestDisableReviewPrompt"

    private static let verdictCountKey = "evforme.review.verdictCount"
    private static let lastPromptAtKey = "evforme.review.lastPromptAt"
    private static let minVerdicts = 2
    private static let minDaysBetweenPrompts = 90.0

    static func recordVerdictShown() {
        let defaults = UserDefaults.standard
        defaults.set(defaults.integer(forKey: verdictCountKey) + 1, forKey: verdictCountKey)
    }

    /// Pure gate used by unit tests and by `maybeRequestReview`.
    static func shouldRequestReview(
        verdictCount: Int,
        lastPromptAt: TimeInterval?,
        now: Date = Date(),
        disableForUITest: Bool
    ) -> Bool {
        if disableForUITest { return false }
        guard verdictCount >= minVerdicts else { return false }

        if let last = lastPromptAt {
            let days = (now.timeIntervalSince1970 - last) / 86_400
            guard days >= minDaysBetweenPrompts else { return false }
        }
        return true
    }

    static func isDisabledByLaunchArguments(_ arguments: [String]) -> Bool {
        arguments.contains(uiTestDisableReviewPromptArgument)
    }

    /// UI-test hosts pass `-UITestDisableReviewPrompt`; preset-vehicle UITest env remains a belt-and-suspenders skip.
    static var isReviewPromptDisabledForUITests: Bool {
        isDisabledByLaunchArguments(ProcessInfo.processInfo.arguments)
            || ProcessInfo.processInfo.environment["UITEST_PRESET_VEHICLES"] == "1"
    }

    @MainActor
    static func maybeRequestReview(_ requestReview: RequestReviewAction) {
        let defaults = UserDefaults.standard
        let count = defaults.integer(forKey: verdictCountKey)
        let last = defaults.object(forKey: lastPromptAtKey) as? TimeInterval
        guard shouldRequestReview(
            verdictCount: count,
            lastPromptAt: last,
            disableForUITest: isReviewPromptDisabledForUITests
        ) else { return }

        requestReview()
        defaults.set(Date().timeIntervalSince1970, forKey: lastPromptAtKey)
    }
}
