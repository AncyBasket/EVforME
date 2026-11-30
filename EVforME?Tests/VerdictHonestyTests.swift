//
//  VerdictHonestyTests.swift
//  EVforME?Tests
//

import XCTest
@testable import EVforME_

final class VerdictHonestyTests: XCTestCase {

    override func setUp() {
        super.setUp()
        VehicleCatalogService.shared.reloadFromBundledSeedIgnoringUserCacheForTesting()
        Defaults.referenceCalendarYearProvider = { 2026 }
    }

    override func tearDown() {
        Defaults.referenceCalendarYearProvider = {
            Calendar.current.component(.year, from: Date())
        }
        super.tearDown()
    }

    private func emptyBreakdown(total: Double) -> OperatingCostBreakdown {
        OperatingCostBreakdown(energy: total, maintenance: 0, taxes: 0, insurance: 0)
    }

    private func makeResult(
        iceTotal: Double,
        evTotal: Double,
        yearlyIce: Double,
        yearlyEv: Double
    ) -> EVSimulationResult {
        EVSimulationResult(
            iceTotalCost: iceTotal,
            evTotalCost: evTotal,
            totalSavings: iceTotal - evTotal,
            yearlyIceCost: yearlyIce,
            yearlyEvCost: yearlyEv,
            sourceBreakdown: emptyBreakdown(total: yearlyIce),
            targetBreakdown: emptyBreakdown(total: yearlyEv)
        )
    }

    func testOwned_StrongOpex_IsYes() {
        // delta 800 €/anno × 5 = 4_000 > soglia realistic 2_000; delta > 350
        let result = makeResult(iceTotal: 12_000, evTotal: 8_000, yearlyIce: 2_400, yearlyEv: 1_600)
        let verdict = VerdictEngine.evaluate(
            result: result,
            scenario: .realistic,
            netPurchasePremiumEUR: 0,
            ownershipYears: 5,
            comparisonIntent: .alreadyOwned
        )
        XCTAssertEqual(verdict, .yes)
    }

    func testOwned_TinyDelta_IsRoughlyEven() {
        for (ice, ev) in [(2_050.0, 2_000.0), (2_000.0, 2_050.0)] {
            let result = makeResult(iceTotal: ice * 5, evTotal: ev * 5, yearlyIce: ice, yearlyEv: ev)
            let verdict = VerdictEngine.evaluate(
                result: result,
                scenario: .realistic,
                netPurchasePremiumEUR: 0,
                ownershipYears: 5,
                comparisonIntent: .alreadyOwned
            )
            XCTAssertEqual(verdict, .roughlyEven, "delta \(ice - ev)")
        }
    }

    func testOwned_Negative_IsNotYet() {
        let result = makeResult(iceTotal: 8_000, evTotal: 12_000, yearlyIce: 1_600, yearlyEv: 2_400)
        let verdict = VerdictEngine.evaluate(
            result: result,
            scenario: .realistic,
            netPurchasePremiumEUR: 0,
            ownershipYears: 5,
            comparisonIntent: .alreadyOwned
        )
        XCTAssertEqual(verdict, .notYet)
    }

    func testPurchase_PremiumNotRecovered_IsNotYet() throws {
        // delta 1_000 × 5 = 5_000 − premium 20_000 = −15_000 → notYet; payback 20
        let result = makeResult(iceTotal: 15_000, evTotal: 10_000, yearlyIce: 3_000, yearlyEv: 2_000)
        let verdict = VerdictEngine.evaluate(
            result: result,
            scenario: .realistic,
            netPurchasePremiumEUR: 20_000,
            ownershipYears: 5,
            comparisonIntent: .consideringPurchase
        )
        XCTAssertEqual(verdict, .notYet)
        let payback = try XCTUnwrap(
            VerdictEngine.paybackYears(netPurchasePremiumEUR: 20_000, yearlyDelta: 1_000)
        )
        XCTAssertEqual(payback, 20, accuracy: 0.001)
    }

    func testPurchase_PremiumRecovered_IsYes() {
        // delta 1_500 × 5 = 7_500 − 3_000 = 4_500 > soglia 2_000; payback 2.0 ≤ 5
        let result = makeResult(iceTotal: 17_500, evTotal: 10_000, yearlyIce: 3_500, yearlyEv: 2_000)
        let verdict = VerdictEngine.evaluate(
            result: result,
            scenario: .realistic,
            netPurchasePremiumEUR: 3_000,
            ownershipYears: 5,
            comparisonIntent: .consideringPurchase
        )
        XCTAssertEqual(verdict, .yes)
        let payback = VerdictEngine.paybackYears(netPurchasePremiumEUR: 3_000, yearlyDelta: 1_500)
        XCTAssertEqual(payback!, 2.0, accuracy: 0.001)
    }

    func testPurchase_ThinMargin_IsMaybe() {
        // net > banda «pari» (120×anni) ma sotto savingsThreshold realistic (2_000)
        // delta 800 × 5 = 4_000 − premium 3_200 = 800 → maybe
        let result = makeResult(iceTotal: 14_000, evTotal: 10_000, yearlyIce: 2_800, yearlyEv: 2_000)
        let verdict = VerdictEngine.evaluate(
            result: result,
            scenario: .realistic,
            netPurchasePremiumEUR: 3_200,
            ownershipYears: 5,
            comparisonIntent: .consideringPurchase
        )
        XCTAssertEqual(verdict, .maybe)
    }

    func testPurchase_NetNearZero_IsRoughlyEven() {
        // abs(net) < 120 × 5 = 600
        // delta 400 × 5 = 2_000 − premium 1_800 = 200 → roughlyEven
        let result = makeResult(iceTotal: 12_000, evTotal: 10_000, yearlyIce: 2_400, yearlyEv: 2_000)
        let verdict = VerdictEngine.evaluate(
            result: result,
            scenario: .realistic,
            netPurchasePremiumEUR: 1_800,
            ownershipYears: 5,
            comparisonIntent: .consideringPurchase
        )
        XCTAssertEqual(verdict, .roughlyEven)
    }

    func testPaybackYears_EdgeCases() throws {
        XCTAssertNil(VerdictEngine.paybackYears(netPurchasePremiumEUR: 10_000, yearlyDelta: 0))
        XCTAssertNil(VerdictEngine.paybackYears(netPurchasePremiumEUR: 10_000, yearlyDelta: -100))
        XCTAssertEqual(try XCTUnwrap(VerdictEngine.paybackYears(netPurchasePremiumEUR: 0, yearlyDelta: 500)), 0)
        XCTAssertEqual(try XCTUnwrap(VerdictEngine.paybackYears(netPurchasePremiumEUR: -100, yearlyDelta: 500)), 0)
    }

    func testGolf2020_vs_Model3_Purchase_DoesNotSayYes() throws {
        let costs = try XCTUnwrap(OfficialCostService.shared.cachedOrBundledCosts())
        let input = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: costs.pricePerLiter(for: .petrol),
            ownershipYears: 5,
            electricityPricePerKWh: costs.electricityPricePerKWh,
            sourceVehicleId: "volkswagen-golf-2020",
            targetVehicleId: "tesla-model-3-2023",
            scenario: .realistic,
            sourcePurchasePrice: 15_000,
            targetPurchasePrice: 40_000,
            includeIncentives: false,
            comparisonIntent: .consideringPurchase,
            market: .IT
        )
        let result = try XCTUnwrap(EVSimulator.simulate(input: input))
        let yearly = result.sourceYearlyBreakdown.total - result.targetYearlyBreakdown.total
        XCTAssertNotEqual(result.verdict, .yes)
        if yearly * 5 < 25_000 {
            XCTAssertEqual(result.verdict, .notYet)
        }
        if let payback = result.paybackYears {
            XCTAssertGreaterThan(payback, 5)
        }
        XCTAssertEqual(result.headline.title, L10n.verdictPurchaseNotYetTitle(5))
    }

    func testGolf2020_vs_Model3_Owned_UsesRunningCostWording() throws {
        let costs = try XCTUnwrap(OfficialCostService.shared.cachedOrBundledCosts())
        let input = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: costs.pricePerLiter(for: .petrol),
            ownershipYears: 5,
            electricityPricePerKWh: costs.electricityPricePerKWh,
            sourceVehicleId: "volkswagen-golf-2020",
            targetVehicleId: "tesla-model-3-2023",
            scenario: .realistic,
            sourcePurchasePrice: 15_000,
            targetPurchasePrice: 40_000,
            includeIncentives: false,
            comparisonIntent: .alreadyOwned,
            market: .IT
        )
        let result = try XCTUnwrap(EVSimulator.simulate(input: input))
        let ownedTitles = [
            L10n.verdictOwnedYesTitle,
            L10n.verdictOwnedMaybeTitle,
            L10n.verdictOwnedRoughlyEvenTitle,
            L10n.verdictOwnedNotYetTitle
        ]
        XCTAssertTrue(ownedTitles.contains(result.headline.title), result.headline.title)
        let purchaseTitles = [
            L10n.verdictPurchaseYesTitle,
            L10n.verdictPurchaseMaybeTitle,
            L10n.verdictPurchaseRoughlyEvenTitle,
            L10n.verdictPurchaseNotYetTitle(5)
        ]
        for t in purchaseTitles {
            XCTAssertFalse(result.headline.title == t && ownedTitles.contains(t) == false)
        }
        XCTAssertFalse(purchaseTitles.contains(result.headline.title))
        XCTAssertNil(result.paybackYears)
        XCTAssertNil(result.breakEvenMonths)
    }

    func testHeadlines_NoBuyAdviceWording() {
        let banned = ["fa per te", "for you", "abitudini", "habits"]
        let verdicts: [EVVerdict] = [.yes, .maybe, .roughlyEven, .notYet]
        let intents: [ComparisonIntent] = [.alreadyOwned, .consideringPurchase]
        for verdict in verdicts {
            for intent in intents {
                let headline = VerdictHeadline.make(
                    verdict: verdict,
                    comparisonIntent: intent,
                    ownershipYears: 5,
                    yearlyDelta: 800,
                    totalOpexSavings: 4_000,
                    netPurchasePremiumEUR: 3_000,
                    paybackYears: 2.5
                )
                let blob = (headline.title + " " + headline.description).lowercased()
                for word in banned {
                    XCTAssertFalse(blob.contains(word), "\(verdict)/\(intent): \(blob)")
                }
            }
        }
        for lang in ["it", "en"] {
            guard let path = Bundle.main.path(forResource: lang, ofType: "lproj"),
                  let bundle = Bundle(path: path) else {
                XCTFail("Missing \(lang).lproj")
                continue
            }
            let keys = [
                "verdict_owned_yes_title", "verdict_owned_maybe_title",
                "verdict_owned_roughly_even_title", "verdict_owned_not_yet_title",
                "verdict_owned_yes_description", "verdict_owned_maybe_description",
                "verdict_owned_roughly_even_description", "verdict_owned_not_yet_description",
                "verdict_purchase_yes_title", "verdict_purchase_maybe_title",
                "verdict_purchase_roughly_even_title", "verdict_purchase_not_yet_title",
                "verdict_purchase_yes_description", "verdict_purchase_maybe_description",
                "verdict_purchase_roughly_even_description", "verdict_purchase_not_yet_description"
            ]
            for key in keys {
                let text = bundle.localizedString(forKey: key, value: "MISSING", table: nil).lowercased()
                XCTAssertNotEqual(text, "missing", key)
                for word in banned {
                    XCTAssertFalse(text.contains(word), "\(lang)/\(key): \(text)")
                }
            }
        }
    }
}
