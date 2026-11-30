//
//  ItalianRegionBolloTests.swift
//  EVforME?Tests
//

import XCTest
@testable import EVforME_

final class ItalianRegionBolloTests: XCTestCase {

    override func tearDown() {
        Defaults.referenceCalendarYearProvider = {
            Calendar.current.component(.year, from: Date())
        }
        super.tearDown()
    }

    func testAllRegions_HaveEVBolloEstimate() {
        for region in ItalianRegion.allCases {
            XCTAssertNotNil(
                region.evBolloEURPerKw,
                "\(region.rawValue) must expose an EV bollo €/kW (0 for Lombardia/Piemonte)"
            )
        }
        XCTAssertEqual(ItalianRegion.lombardia.evBolloEURPerKw ?? -1, 0, accuracy: 1e-9)
        XCTAssertEqual(ItalianRegion.piemonte.evBolloEURPerKw ?? -1, 0, accuracy: 1e-9)
    }

    func testOtherUnknown_UsesNationalRule() {
        let vehicleYear = 2020
        let referenceYear = vehicleYear + 6
        let detail = OwnershipCostEstimates.bolloPerYearDetail(
            catalogTaxesPerYear: 0,
            powertrain: .ev,
            vehicleYear: vehicleYear,
            referenceYear: referenceYear,
            bookletPowerKwP2: 100,
            italianRegion: .otherUnknown
        )
        XCTAssertTrue(detail.isKnown)
        let expected = (OwnershipCostEstimates.nationalEVBolloEURPerKw * 100 * 0.25 * 100).rounded() / 100
        XCTAssertEqual(detail.amount, expected, accuracy: 0.01)
    }

    func testVeneto_Uses284AfterExemption() {
        assertPostExemption(
            region: .veneto,
            rate: 2.84,
            vehicleYear: 2018,
            referenceYear: 2026,
            kw: 100
        )
    }

    func testLiguria_Uses284AfterExemption() {
        assertPostExemption(
            region: .liguria,
            rate: 2.84,
            vehicleYear: 2018,
            referenceYear: 2026,
            kw: 100
        )
    }

    func testFriuliVeneziaGiulia_UsesNationalAfterExemption() {
        assertPostExemption(
            region: .friuliVeneziaGiulia,
            rate: OwnershipCostEstimates.nationalEVBolloEURPerKw,
            vehicleYear: 2018,
            referenceYear: 2026,
            kw: 100
        )
    }

    func testMarche_UsesNationalAfterExemption() {
        assertPostExemption(
            region: .marche,
            rate: OwnershipCostEstimates.nationalEVBolloEURPerKw,
            vehicleYear: 2018,
            referenceYear: 2026,
            kw: 100
        )
    }

    func testCalabria_UsesNationalAfterExemption() {
        assertPostExemption(
            region: .calabria,
            rate: OwnershipCostEstimates.nationalEVBolloEURPerKw,
            vehicleYear: 2018,
            referenceYear: 2026,
            kw: 100
        )
    }

    func testSardegna_UsesNationalAfterExemption() {
        assertPostExemption(
            region: .sardegna,
            rate: OwnershipCostEstimates.nationalEVBolloEURPerKw,
            vehicleYear: 2018,
            referenceYear: 2026,
            kw: 100
        )
    }

    func testTrento_Uses196Euro6AfterExemption() {
        assertPostExemption(
            region: .trento,
            rate: 1.96,
            vehicleYear: 2018,
            referenceYear: 2026,
            kw: 100
        )
    }

    func testBolloHorizon_IsYearIndependent() throws {
        let vehicleYear = 2022
        let kw = 100.0
        let ownershipYears = 5
        let rate = try XCTUnwrap(ItalianRegion.lazio.evBolloEURPerKw)
        let yearly = (rate * kw * 0.25 * 100).rounded() / 100
        let exempt = ItalianRegion.lazio.evExemptionYears(forVehicleYear: vehicleYear)

        for ref in [2026, 2027, 2031] {
            Defaults.referenceCalendarYearProvider = { ref }
            let first = OwnershipCostEstimates.bolloPerYearDetail(
                catalogTaxesPerYear: 0,
                powertrain: .ev,
                vehicleYear: vehicleYear,
                referenceYear: ref,
                bookletPowerKwP2: kw,
                italianRegion: .lazio
            )
            let age = max(0, ref - vehicleYear)
            if age < exempt {
                XCTAssertEqual(first.amount, 0, accuracy: 0.01, "ref \(ref) still exempt")
            } else {
                XCTAssertEqual(first.amount, yearly, accuracy: 0.01, "ref \(ref) pays")
            }

            let horizon = OwnershipCostEstimates.bolloTotalOverHorizon(
                catalogTaxesPerYear: 0,
                powertrain: .ev,
                vehicleYear: vehicleYear,
                referenceYear: ref,
                ownershipYears: ownershipYears,
                bookletPowerKwP2: kw,
                italianRegion: .lazio
            )
            var expectedSum = 0.0
            for offset in 0..<ownershipYears {
                let yearAge = max(0, (ref + offset) - vehicleYear)
                if yearAge >= exempt { expectedSum += yearly }
            }
            XCTAssertEqual(horizon.amount, (expectedSum * 100).rounded() / 100, accuracy: 0.01, "horizon ref \(ref)")
            XCTAssertTrue(horizon.isKnown)
        }

        // Explicit anchors from the paste brief.
        Defaults.referenceCalendarYearProvider = { 2026 }
        XCTAssertEqual(
            OwnershipCostEstimates.bolloPerYearDetail(
                catalogTaxesPerYear: 0,
                powertrain: .ev,
                vehicleYear: vehicleYear,
                referenceYear: 2026,
                bookletPowerKwP2: kw,
                italianRegion: .lazio
            ).amount,
            0,
            accuracy: 0.01
        )
        Defaults.referenceCalendarYearProvider = { 2027 }
        XCTAssertGreaterThan(
            OwnershipCostEstimates.bolloPerYearDetail(
                catalogTaxesPerYear: 0,
                powertrain: .ev,
                vehicleYear: vehicleYear,
                referenceYear: 2027,
                bookletPowerKwP2: kw,
                italianRegion: .lazio
            ).amount,
            0
        )
        Defaults.referenceCalendarYearProvider = { 2031 }
        for offset in 0..<ownershipYears {
            let detail = OwnershipCostEstimates.bolloPerYearDetail(
                catalogTaxesPerYear: 0,
                powertrain: .ev,
                vehicleYear: vehicleYear,
                referenceYear: 2031 + offset,
                bookletPowerKwP2: kw,
                italianRegion: .lazio
            )
            XCTAssertEqual(detail.amount, yearly, accuracy: 0.01, "2031+offset \(offset) must pay")
        }
    }

    private func assertPostExemption(
        region: ItalianRegion,
        rate: Double,
        vehicleYear: Int,
        referenceYear: Int,
        kw: Double
    ) {
        XCTAssertEqual(region.evExemptionYears(forVehicleYear: vehicleYear), 5)
        XCTAssertEqual(region.evBolloEURPerKw ?? -1, rate, accuracy: 1e-9)
        let detail = OwnershipCostEstimates.bolloPerYearDetail(
            catalogTaxesPerYear: 0,
            powertrain: .ev,
            vehicleYear: vehicleYear,
            referenceYear: referenceYear,
            bookletPowerKwP2: kw,
            italianRegion: region
        )
        XCTAssertTrue(detail.isKnown)
        let expected = (rate * kw * 0.25 * 100).rounded() / 100
        XCTAssertEqual(detail.amount, expected, accuracy: 0.01)
    }
}
