//
//  ItalianIncentivesTests.swift
//  EVforME?Tests
//

import XCTest
@testable import EVforME_

final class ItalianIncentivesTests: XCTestCase {
    @MainActor
    func testBundledScheduleIsClosed_NotAutoApplied() async {
        UserDefaults.standard.removeObject(forKey: "evforme.italianIncentives.cached.v1")
        UserDefaults.standard.removeObject(forKey: "evforme.italianIncentives.lastFetchAt")
        let schedule = await ItalianIncentivesService.shared.refresh()
        XCTAssertEqual(schedule.country, "IT")
        XCTAssertEqual(schedule.validUntil, "2026-06-30")
        XCTAssertEqual(schedule.maxListPriceEUR, 35_000, accuracy: 0.01)
        // Oggi > validUntil → incentivo 0 e copy senza "entro".
        let bonus = schedule.estimatedPurchaseBonusEUR(
            evListPrice: 32_000,
            replacingVehiclePrice: 12_000,
            hasHomeCharging: true
        )
        XCTAssertEqual(bonus, 0, accuracy: 0.01)
        XCTAssertEqual(ItalianIncentives.typicalPurchaseBonusEUR, 0, accuracy: 0.01)
        let badge = ItalianIncentives.windowBadgeText
        // «contratti entro il 30/06/2026» nel banner chiuso è ok; vietato solo «Se compro entro…» / «buy by».
        XCTAssertFalse(badge.localizedCaseInsensitiveContains("se compro entro"))
        XCTAssertFalse(badge.localizedCaseInsensitiveContains("buy by"))
        XCTAssertTrue(badge.localizedCaseInsensitiveContains("chiuso") || badge.localizedCaseInsensitiveContains("closed"))
        let input = UserInput(
            dailyKm: 12_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            sourcePurchasePrice: 12_000,
            targetPurchasePrice: 32_000,
            includeIncentives: true,
            comparisonIntent: .consideringPurchase
        )
        XCTAssertEqual(input.estimatedPurchaseIncentiveEUR, 0)
    }

    func testOverMaxListPriceReturnsZero() {
        let schedule = ItalianIncentiveSchedule(
            country: "IT",
            currency: "EUR",
            updatedAt: nil,
            validFrom: "2025-01-01",
            validUntil: "2099-12-31",
            maxListPriceEUR: 35_000,
            maxListPriceIsExVAT: true,
            maxBonusEUR: 11_000,
            scrappageExtraEUR: 0,
            scrappageMaxReplacingPriceEUR: 0,
            brackets: [
                ItalianIncentiveBracket(maxISEEEUR: 30_000, bonusEUR: 11_000),
                ItalianIncentiveBracket(maxISEEEUR: 40_000, bonusEUR: 9_000),
            ],
            sourceNote: nil
        )
        let bonus = schedule.estimatedPurchaseBonusEUR(
            evListPrice: 50_000,
            replacingVehiclePrice: 10_000,
            hasHomeCharging: true,
            iseeEUR: 25_000
        )
        XCTAssertEqual(bonus, 0, accuracy: 0.01)
    }

    func testActiveWindowStillYieldsBracketBonus() {
        let schedule = ItalianIncentiveSchedule(
            country: "IT",
            currency: "EUR",
            updatedAt: nil,
            validFrom: "2025-01-01",
            validUntil: "2099-12-31",
            maxListPriceEUR: 35_000,
            maxListPriceIsExVAT: true,
            maxBonusEUR: 11_000,
            scrappageExtraEUR: 0,
            scrappageMaxReplacingPriceEUR: 0,
            brackets: [
                ItalianIncentiveBracket(maxISEEEUR: 30_000, bonusEUR: 11_000),
                ItalianIncentiveBracket(maxISEEEUR: 40_000, bonusEUR: 9_000),
            ],
            sourceNote: nil
        )
        let bonus = schedule.estimatedPurchaseBonusEUR(
            evListPrice: 32_000,
            replacingVehiclePrice: 12_000,
            hasHomeCharging: true,
            iseeEUR: 25_000
        )
        XCTAssertEqual(bonus, 11_000, accuracy: 0.01)
    }

    @MainActor
    func testExpiredSchedule_BannerSaysClosed_NoStaleDetail() async {
        UserDefaults.standard.removeObject(forKey: "evforme.italianIncentives.cached.v1")
        UserDefaults.standard.removeObject(forKey: "evforme.italianIncentives.lastFetchAt")
        let schedule = await ItalianIncentivesService.shared.refresh()
        guard case .expired = schedule.windowStatus() else {
            XCTFail("Bundled schedule must be expired today")
            return
        }
        let badge = ItalianIncentives.windowBadgeText
        XCTAssertTrue(
            badge.localizedCaseInsensitiveContains("chiuso")
                || badge.localizedCaseInsensitiveContains("closed")
        )
        XCTAssertFalse(ItalianIncentives.shouldShowPossiblyStaleDetail(for: .expired(on: Date())))
        XCTAssertFalse(schedule.isSchedulePossiblyStale)
    }

    func testExpiredSchedule_HidesIncentiveToggle() {
        XCTAssertFalse(ItalianIncentives.showsIncludeIncentivesToggle(for: .expired(on: Date())))
        XCTAssertFalse(ItalianIncentives.showsIncludeIncentivesToggle(for: .unknown))
        XCTAssertTrue(ItalianIncentives.showsIncludeIncentivesToggle(for: .active(until: nil)))
        XCTAssertTrue(
            ItalianIncentives.showsIncludeIncentivesToggle(
                for: .active(until: Date().addingTimeInterval(86_400))
            )
        )
        XCTAssertFalse(
            ItalianIncentives.showsIncludeIncentivesToggle(
                for: .notYetStarted(from: Date().addingTimeInterval(86_400))
            )
        )
    }

    func testOfficialLinks_IncludeNewMASELink() {
        XCTAssertTrue(
            OfficialLinks.allHTTPSLinks.contains(OfficialLinks.maseBonusVeicoliElettriciExhausted)
        )
        let url = OfficialLinks.maseBonusVeicoliElettriciExhausted
        XCTAssertEqual(url.scheme?.lowercased(), "https")
        XCTAssertEqual(url.host, "www.mase.gov.it")
    }

    func testIncentiveCopy_NoActiveBonusClaims() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let keys = [
            "subsection_incentives_body",
            "incentives_link_title",
            "wallbox_bonus_link_title",
        ]
        for lang in ["it", "en"] {
            let stringsURL = root.appendingPathComponent("EVforME?/\(lang).lproj/Localizable.strings")
            XCTAssertTrue(FileManager.default.fileExists(atPath: stringsURL.path), stringsURL.path)
            let dict = try XCTUnwrap(NSDictionary(contentsOf: stringsURL) as? [String: String])
            for key in keys {
                let value = try XCTUnwrap(dict[key], "Missing \(key) in \(lang)")
                let lower = value.lowercased()
                XCTAssertFalse(lower.contains("aggiornati"), "\(lang).\(key): \(value)")
                XCTAssertFalse(lower.contains("updated"), "\(lang).\(key): \(value)")
                // «ecobonus» solo se nome proprio di pagina; qui non deve comparire.
                XCTAssertFalse(lower.contains("ecobonus"), "\(lang).\(key): \(value)")
                XCTAssertFalse(value.contains("1.500"), "\(lang).\(key): \(value)")
                XCTAssertFalse(value.contains("80%"), "\(lang).\(key): \(value)")
            }
        }
    }
}
