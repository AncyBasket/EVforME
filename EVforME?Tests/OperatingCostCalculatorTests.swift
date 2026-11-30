//
//  OperatingCostCalculatorTests.swift
//  EVforME?Tests
//

import XCTest
@testable import EVforME_

final class OperatingCostCalculatorTests: XCTestCase {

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

    func testPickerEuroPerKm_MatchesSimulator_ThreeItalianPairs() throws {
        struct Pair {
            let name: String
            let sourceId: String
            let targetId: String
            let fuelPrice: Double
            let sourcePrice: Double
            let targetPrice: Double
        }
        let pairs: [Pair] = [
            .init(name: "Ateca diesel → Model 3", sourceId: "seat-ateca-2016", targetId: "tesla-model-3-2024", fuelPrice: 1.75, sourcePrice: 14_000, targetPrice: 42_000),
            // Explicit EEA version group (parent aliases to the sole child — picker must use same id as simulate).
            .init(name: "Panda GPL → Grande Panda EV", sourceId: "fiat-panda-gpl-2022", targetId: "fiat-grande-panda-ev-2024-v83kw-rwd", fuelPrice: 0.85, sourcePrice: 8_000, targetPrice: 28_000),
            .init(name: "Yaris HEV → MG4", sourceId: "toyota-yaris-2022", targetId: "mg-mg4-2024", fuelPrice: 1.80, sourcePrice: 14_000, targetPrice: 32_000),
        ]

        for pair in pairs {
            guard let source = VehicleCatalogService.shared.vehicle(by: pair.sourceId),
                  let target = VehicleCatalogService.shared.vehicle(by: pair.targetId) else {
                XCTFail("Missing catalog ids for \(pair.name)")
                continue
            }
            let input = UserInput(
                dailyKm: 15_000,
                hasHomeCharging: true,
                areaType: .mixed,
                fuelPrice: pair.fuelPrice,
                ownershipYears: 5,
                electricityPricePerKWh: 0.28,
                sourceVehicleId: pair.sourceId,
                targetVehicleId: pair.targetId,
                scenario: .realistic,
                sourcePurchasePrice: pair.sourcePrice,
                targetPurchasePrice: pair.targetPrice,
                comparisonIntent: .alreadyOwned
            )
            guard let result = EVSimulator.simulate(input: input) else {
                XCTFail("Simulate failed for \(pair.name)")
                continue
            }
            let km = Double(input.dailyKm)
            let pickerSource = try XCTUnwrap(OperatingCostCalculator.operatingCostPerKm(vehicle: source, input: input, asSource: true))
            let pickerTarget = try XCTUnwrap(OperatingCostCalculator.operatingCostPerKm(vehicle: target, input: input, asSource: false))
            let simSource = result.sourceYearlyBreakdown.total / km
            let simTarget = result.targetYearlyBreakdown.total / km
            XCTAssertEqual(pickerSource, simSource, accuracy: 0.0001, "\(pair.name) source €/km")
            XCTAssertEqual(pickerTarget, simTarget, accuracy: 0.0001, "\(pair.name) target €/km")
        }
    }

    func testPHEV_UsesPetrolNotSourceDieselPrice() throws {
        // Prefer a complete PHEV (CS+CD+range). Kuga CD cleared (continuous undated OEM PDF).
        guard let phev = VehicleCatalogService.shared.vehicle(by: "cupra-terramar-e-hybrid-2025")
                ?? VehicleCatalogService.shared.targetEVVehicles().first(where: {
                    $0.powertrain == .phev
                        && !$0.hasIncompleteCatalogData
                        && $0.usableChargeDepletingEnergyKWhPerKm != nil
                        && $0.catalogPHEVElectricRangeKm != nil
                }) else {
            XCTFail("No usable PHEV in catalog")
            return
        }
        var dieselInput = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 1.75,
            ownershipYears: 5,
            electricityPricePerKWh: 0.28,
            sourceVehicleId: "seat-ateca-2016",
            targetVehicleId: phev.id,
            scenario: .realistic,
            sourcePurchasePrice: 14_000,
            targetPurchasePrice: 36_000
        )
        let withDieselListed = try XCTUnwrap(OperatingCostCalculator.operatingCostPerYear(
            vehicle: phev,
            input: dieselInput,
            asSource: false
        ))
        dieselInput.fuelPrice = 3.0 // absurd diesel — must NOT change PHEV fuel leg
        let withAbsurdDiesel = try XCTUnwrap(OperatingCostCalculator.operatingCostPerYear(
            vehicle: phev,
            input: dieselInput,
            asSource: false
        ))
        XCTAssertEqual(withDieselListed, withAbsurdDiesel, accuracy: 0.01,
                       "PHEV fuel leg must use petrol, not source diesel price")
    }

    func testEdge_ZeroKm_PerKmIsNil_YearlyStillFinite() throws {
        guard let source = VehicleCatalogService.shared.vehicle(by: "fiat-panda-2018"),
              let target = VehicleCatalogService.shared.vehicle(by: "fiat-500e-2023") else {
            XCTFail("Missing fixtures")
            return
        }
        let input = UserInput(
            dailyKm: 0,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: source.id,
            targetVehicleId: target.id,
            sourcePurchasePrice: 6_000,
            targetPurchasePrice: 28_000
        )
        let sourceYear = try XCTUnwrap(OperatingCostCalculator.operatingCostPerYear(vehicle: source, input: input, asSource: true))
        let targetYear = try XCTUnwrap(OperatingCostCalculator.operatingCostPerYear(vehicle: target, input: input, asSource: false))
        let sourcePerKm = OperatingCostCalculator.operatingCostPerKm(vehicle: source, input: input, asSource: true)
        XCTAssertTrue(sourceYear.isFinite && sourceYear >= 0)
        XCTAssertTrue(targetYear.isFinite && targetYear >= 0)
        XCTAssertNil(sourcePerKm, "€/km must be nil at 0 km (show —), not fixed costs / 1")
        XCTAssertGreaterThan(sourceYear, 0)
    }

    func testPHEV_UsesCustomPetrolWhenSourceIsPetrol() {
        guard let phev = VehicleCatalogService.shared.vehicle(by: "volkswagen-golf-gte-phev-2024")
                ?? VehicleCatalogService.shared.targetEVVehicles().first(where: {
                    $0.powertrain == .phev && !$0.hasIncompleteCatalogData
                }),
              let petrolSource = VehicleCatalogService.shared.vehicle(by: "fiat-panda-2018") else {
            XCTFail("Missing fixtures")
            return
        }
        XCTAssertEqual(petrolSource.resolvedFuelKind, .petrol)
        StorageService.shared.markFuelPriceCustomized()
        defer {
            UserDefaults.standard.set(false, forKey: "evforme.autocosts.userCustomizedFuelPrice")
        }
        var input = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 2.22,
            ownershipYears: 5,
            electricityPricePerKWh: 0.28,
            sourceVehicleId: petrolSource.id,
            targetVehicleId: phev.id,
            sourcePurchasePrice: 6_000,
            targetPurchasePrice: 36_000
        )
        XCTAssertEqual(
            OperatingCostCalculator.resolvePetrolPricePerLiter(for: input),
            2.22,
            accuracy: 0.001
        )
        // Diesel source + custom fuel must NOT use diesel price for PHEV petrol leg.
        input.sourceVehicleId = "seat-ateca-2016"
        input.fuelPrice = 1.55
        let dieselResolved = OperatingCostCalculator.resolvePetrolPricePerLiter(for: input)
        let mimit = OfficialCostService.shared.cachedOrBundledCosts()?.pricePerLiter(for: .petrol) ?? 1.85
        XCTAssertEqual(dieselResolved, mimit, accuracy: 0.001)
    }

    func testCatalogWait_ColdStartContinuesWhenLoadPosts() async {
        // Simulate empty → notification path without 30s timeout.
        let expectation = expectation(description: "catalog wait")
        Task {
            // Already loaded in setUp — must return immediately.
            let ready = await VehicleCatalogService.shared.waitUntilLoaded()
            XCTAssertTrue(ready)
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: 2.0)
    }

    func testCatalogWait_EmptyCatalogThenLoad_ReturnsResult() async {
        VehicleCatalogService.shared.clearVehiclesForTesting()
        XCTAssertTrue(VehicleCatalogService.shared.vehicles.isEmpty)

        let waitTask = Task {
            await VehicleCatalogService.shared.waitUntilLoaded(timeoutSeconds: 5)
        }
        // Publish a real load shortly after the waiter attaches.
        try? await Task.sleep(nanoseconds: 150_000_000)
        VehicleCatalogService.shared.reloadFromBundledSeedIgnoringUserCacheForTesting()

        let ready = await waitTask.value
        XCTAssertTrue(ready)
        XCTAssertFalse(VehicleCatalogService.shared.vehicles.isEmpty)

        let input = UserInput(
            dailyKm: 12_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            sourceVehicleId: "seat-ateca-2016",
            targetVehicleId: "tesla-model-3-2023"
        )
        XCTAssertNotNil(EVSimulator.simulate(input: input))
    }

    func testCatalogWait_Timeout_ReturnsFalseWithoutHanging() async {
        VehicleCatalogService.shared.clearVehiclesForTesting()
        XCTAssertTrue(VehicleCatalogService.shared.vehicles.isEmpty)
        let ready = await VehicleCatalogService.shared.waitUntilLoaded(timeoutSeconds: 0.3)
        XCTAssertFalse(ready)
        // Restore catalog for sibling tests.
        VehicleCatalogService.shared.reloadFromBundledSeedIgnoringUserCacheForTesting()
    }

    func testEdge_HugeKm_IsFinite() throws {
        guard let source = VehicleCatalogService.shared.vehicle(by: "seat-ateca-2016"),
              let target = VehicleCatalogService.shared.vehicle(by: "tesla-model-3-2024") else {
            XCTFail("Missing fixtures")
            return
        }
        let input = UserInput(
            dailyKm: 200_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 1.8,
            ownershipYears: 5,
            electricityPricePerKWh: 0.30,
            sourceVehicleId: source.id,
            targetVehicleId: target.id,
            sourcePurchasePrice: 14_000,
            targetPurchasePrice: 40_000
        )
        let year = try XCTUnwrap(OperatingCostCalculator.operatingCostPerYear(vehicle: source, input: input, asSource: true))
        XCTAssertTrue(year.isFinite)
        XCTAssertGreaterThan(year, 1_000)
    }

    func testEdge_ZeroFuelPrice_IsFinite() throws {
        guard let source = VehicleCatalogService.shared.vehicle(by: "fiat-panda-2018") else {
            XCTFail("Missing Panda")
            return
        }
        let input = UserInput(
            dailyKm: 12_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 0,
            ownershipYears: 5,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: source.id,
            targetVehicleId: "fiat-500e-2023",
            sourcePurchasePrice: 6_000,
            targetPurchasePrice: 28_000
        )
        let energyOnly = EVSimulator().energyCostPerYear(
            vehicle: source,
            input: OperatingCostCalculator.makeSimulationInput(from: input),
            scenario: .realistic,
            fuelOverrideLPerKm: nil,
            energyOverrideKWhPerKm: nil,
            asSource: true
        )
        XCTAssertEqual(energyOnly, 0, accuracy: 0.01)
        let total = try XCTUnwrap(OperatingCostCalculator.operatingCostPerYear(vehicle: source, input: input, asSource: true))
        XCTAssertTrue(total.isFinite && total > 0)
    }

    func testResolvedCharging_PreservesUserPublicType() {
        var input = UserInput(
            dailyKm: 18_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 1.7,
            ownershipYears: 5,
            electricityPricePerKWh: 0.22,
            sourceVehicleId: "fiat-panda-2018",
            targetVehicleId: "fiat-500e-2023",
            chargingConfiguration: ChargingConfiguration(
                hasHomeCharging: true,
                homeChargingType: .home,
                publicChargingType: .publicUltraFast,
                homeChargingShare: 0.55,
                customHomePricePerKWh: nil,
                customPublicPricePerKWh: 0.99
            )
        )
        let resolved = input.resolvedChargingConfiguration()
        XCTAssertEqual(resolved.publicChargingType, .publicUltraFast)
        XCTAssertEqual(resolved.homeChargingShare, 0.55, accuracy: 0.001)
        XCTAssertEqual(resolved.customPublicPricePerKWh, 0.99)
        XCTAssertEqual(resolved.customHomePricePerKWh, 0.22)
    }

    func testCatalogWait_WhenAlreadyLoaded_ReturnsImmediately() async {
        XCTAssertFalse(VehicleCatalogService.shared.vehicles.isEmpty)
        let start = CFAbsoluteTimeGetCurrent()
        await VehicleCatalogService.shared.waitUntilLoaded()
        let elapsed = CFAbsoluteTimeGetCurrent() - start
        XCTAssertLessThan(elapsed, 1.0)
    }

    func testReferenceCalendarYear_IsInjectable() {
        Defaults.referenceCalendarYearProvider = { 2030 }
        XCTAssertEqual(Defaults.referenceCalendarYear, 2030)
        let agePrice = Defaults.suggestedPurchasePrice(
            for: VehicleCatalogItem(
                id: "test-ice-2020",
                brand: "Test",
                model: "Car",
                year: 2020,
                powertrain: .ice,
                lengthM: 4.0,
                widthM: 1.8,
                heightM: 1.5,
                fuelConsumptionLPerKm: 0.06,
                energyConsumptionKWhPerKm: nil,
                maintenancePerYear: 400,
                taxesPerYear: 200,
                imageURL: nil,
                fuelKind: .petrol
            )
        )
        XCTAssertGreaterThan(agePrice, 0)
    }

    func testPHEVShare_ClampedAndDependsOnHomeCharging() throws {
        let phev = VehicleCatalogItem(
            id: "test-phev",
            brand: "Test",
            model: "PHEV",
            year: 2024,
            powertrain: .phev,
            lengthM: 4.3,
            widthM: 1.8,
            heightM: 1.5,
            fuelConsumptionLPerKm: 0.05,
            energyConsumptionKWhPerKm: 0.18,
            maintenancePerYear: 300,
            taxesPerYear: 150,
            imageURL: nil,
            wltpRangeKm: 60,
            wltpConsumptionKWh100km: 18,
            fuelKind: .petrol
        )
        let home = try XCTUnwrap(phev.phevElectricKmShare(hasHomeCharging: true, yearlyKm: 15_000))
        let publicOnly = try XCTUnwrap(phev.phevElectricKmShare(hasHomeCharging: false, yearlyKm: 15_000))
        XCTAssertGreaterThan(home, publicOnly)
        XCTAssertGreaterThan(home, 0)
        XCTAssertLessThanOrEqual(home, 0.6)
        XCTAssertGreaterThan(publicOnly, 0)
        XCTAssertLessThanOrEqual(publicOnly, 0.6)
        // Autonomia alta + ricarica casa non deve superare il tetto ICCT 0,6.
        let longRange = VehicleCatalogItem(
            id: "test-phev-long",
            brand: "Test",
            model: "PHEV Long",
            year: 2024,
            powertrain: .phev,
            lengthM: 4.5,
            widthM: 1.8,
            heightM: 1.5,
            fuelConsumptionLPerKm: 0.04,
            energyConsumptionKWhPerKm: 0.16,
            maintenancePerYear: 300,
            taxesPerYear: 150,
            imageURL: nil,
            wltpRangeKm: 100,
            wltpConsumptionKWh100km: 16,
            fuelKind: .petrol
        )
        XCTAssertEqual(
            try XCTUnwrap(longRange.phevElectricKmShare(hasHomeCharging: true, yearlyKm: 10_000)),
            0.6,
            accuracy: 0.001
        )
        // Senza autonomia catalogo: nessuna quota artificiale.
        let noRange = VehicleCatalogItem(
            id: "test-phev-norange",
            brand: "Test",
            model: "PHEV",
            year: 2024,
            powertrain: .phev,
            lengthM: 4.3,
            widthM: 1.8,
            heightM: 1.5,
            fuelConsumptionLPerKm: 0.05,
            energyConsumptionKWhPerKm: 0.18,
            maintenancePerYear: 300,
            taxesPerYear: 150,
            imageURL: nil,
            batteryKWh: 14,
            wltpRangeKm: nil,
            fuelKind: .petrol
        )
        XCTAssertNil(noRange.phevElectricKmShare(hasHomeCharging: true, yearlyKm: 15_000))
        XCTAssertNil(noRange.phevElectricKmShare(hasHomeCharging: true, yearlyKm: 15_000, electricRangeKm: nil))
        XCTAssertEqual(
            try XCTUnwrap(noRange.phevElectricKmShare(hasHomeCharging: true, yearlyKm: 15_000, electricRangeKm: 60)),
            try XCTUnwrap(phev.phevElectricKmShare(hasHomeCharging: true, yearlyKm: 15_000)),
            accuracy: 0.001
        )
    }

    /// 15k km, IT, misto, casa 85%, Model 3 2026 — assert sui totali (bundle MIMIT/Eurostat).
    func testTruthfulScenarios_FourRomaComparisons_AssertTotals() {
        // Simulatore “pulito”: niente cache prezzi/incentivi residua.
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "evforme.officialCosts.cached.v1")
        defaults.removeObject(forKey: "evforme.officialCosts.cached.v2")
        defaults.removeObject(forKey: "evforme.officialCosts.lastFetchAt")
        defaults.removeObject(forKey: "evforme.italianIncentives.cached.v1")
        VehicleCatalogService.shared.reloadFromBundledSeedIgnoringUserCacheForTesting()

        struct Expect {
            let sourceId: String
            let sourceTotal: Double
            let evTotal: Double
            let verdict: EVVerdict
        }
        // Valori da bundle ufficiale (benzina 2,029 / gasolio 2,257 / GPL 0,775 / elec 0,314)
        // e RC flat 422; ricarica casa 85%. Tolleranza ≤ 2 €.
        // seedVersion 58: target = Model 3 Trazione posteriore 2026 (Tesla IT 12,2 kWh/100 km).
        let expects: [Expect] = [
            .init(sourceId: "seat-ateca-2016", sourceTotal: 2785, evTotal: 1196, verdict: .yes),
            .init(sourceId: "toyota-yaris-2021", sourceTotal: 2048, evTotal: 1196, verdict: .yes),
            .init(sourceId: "dacia-sandero-eco-g-2022", sourceTotal: 1623, evTotal: 1196, verdict: .yes),
            .init(sourceId: "toyota-prius-2018", sourceTotal: 2413, evTotal: 1196, verdict: .yes),
        ]
        let costs = try! XCTUnwrap(OfficialCostService.shared.cachedOrBundledCosts())
        XCTAssertEqual(costs.electricityPricePerKWh, 0.314, accuracy: 0.001)
        let target = try! XCTUnwrap(VehicleCatalogService.shared.vehicle(by: Defaults.starterTargetVehicleId))

        for exp in expects {
            let source = try! XCTUnwrap(VehicleCatalogService.shared.vehicle(by: exp.sourceId))
            let fuel = costs.pricePerLiter(for: source.resolvedFuelKind)
            var config = ChargingCostCalculator.suggestedConfiguration(
                yearlyKm: 15_000,
                hasHomeCharging: true
            )
            XCTAssertEqual(config.homeChargingShare, 0.85, accuracy: 0.001, exp.sourceId)
            config.customHomePricePerKWh = costs.electricityPricePerKWh
            let input = UserInput(
                dailyKm: 15_000,
                hasHomeCharging: true,
                areaType: .mixed,
                fuelPrice: fuel,
                ownershipYears: 5,
                electricityPricePerKWh: costs.electricityPricePerKWh,
                sourceVehicleId: source.id,
                targetVehicleId: target.id,
                scenario: .realistic,
                sourcePurchasePrice: Defaults.suggestedPurchasePrice(for: source),
                targetPurchasePrice: Defaults.suggestedPurchasePrice(for: target),
                comparisonIntent: .alreadyOwned,
                chargingConfiguration: config
            )
            let result = try! XCTUnwrap(EVSimulator.simulate(input: input))
            XCTAssertEqual(
                result.sourceYearlyBreakdown.total,
                exp.sourceTotal,
                accuracy: 2,
                "\(exp.sourceId) source tot=\(result.sourceYearlyBreakdown.total)"
            )
            XCTAssertEqual(
                result.targetYearlyBreakdown.total,
                exp.evTotal,
                accuracy: 2,
                "\(exp.sourceId) ev tot=\(result.targetYearlyBreakdown.total)"
            )
            XCTAssertEqual(result.verdict, exp.verdict, exp.sourceId)
            XCTAssertEqual(result.sourceYearlyBreakdown.insurance, 422, accuracy: 0.5)
            XCTAssertEqual(result.targetYearlyBreakdown.insurance, 422, accuracy: 0.5)
        }
    }

    func testHEVUrbanMultiplier_AtMostOne() {
        XCTAssertLessThanOrEqual(AreaType.urban.hevConsumptionMultiplier, 1.0)
        XCTAssertEqual(AreaType.urban.hevConsumptionMultiplier, 0.95, accuracy: 0.001)
        XCTAssertGreaterThan(AreaType.urban.iceConsumptionMultiplier, 1.0)
        XCTAssertEqual(AreaType.urban.fuelConsumptionMultiplier(for: .hev), 0.95, accuracy: 0.001)
        XCTAssertEqual(AreaType.urban.fuelConsumptionMultiplier(for: .ice), 1.08, accuracy: 0.001)
    }

    func testBollo_NoHEVOrPHEVDiscount_EVQuarterAfterFiveYears() {
        let hev = OwnershipCostEstimates.bolloPerYearEstimate(
            catalogTaxesPerYear: 200,
            powertrain: .hev,
            vehicleYear: 2018,
            referenceYear: 2026
        )
        XCTAssertEqual(hev, 200, accuracy: 0.01)

        let phevYoung = OwnershipCostEstimates.bolloPerYearEstimate(
            catalogTaxesPerYear: 200,
            powertrain: .phev,
            vehicleYear: 2024,
            referenceYear: 2026
        )
        XCTAssertEqual(phevYoung, 200, accuracy: 0.01)

        // Con P.2 a libretto: 1/4 × 2,58 €/kW × kW (es. 100 → 64,50).
        let evKw = OwnershipCostEstimates.bolloPerYearEstimate(
            catalogTaxesPerYear: 0,
            powertrain: .ev,
            vehicleYear: 2018,
            referenceYear: 2026,
            bookletPowerKwP2: 100
        )
        XCTAssertEqual(evKw, 64.50, accuracy: 0.01)

        // Senza P.2: importo 0 ma non stimato (niente catalogo/EEA/55 inventati).
        let evUnknown = OwnershipCostEstimates.bolloPerYearDetail(
            catalogTaxesPerYear: 220,
            powertrain: .ev,
            vehicleYear: 2018,
            referenceYear: 2026
        )
        XCTAssertEqual(evUnknown.amount, 0, accuracy: 0.01)
        XCTAssertFalse(evUnknown.isKnown)
    }

    func testInsurance_NoKaskoProxyWithoutAmount() {
        let withToggleNoAmount = OwnershipCostEstimates.insurancePerYear(
            purchasePrice: 40_000,
            yearlyKm: 15_000,
            electrified: true,
            includeKaskoTheft: true,
            annualKaskoEUR: nil
        )
        XCTAssertEqual(withToggleNoAmount, OwnershipCostEstimates.ivassAverageRCEURPerYear, accuracy: 0.01)

        let withAmount = OwnershipCostEstimates.insurancePerYear(
            purchasePrice: 40_000,
            yearlyKm: 15_000,
            electrified: true,
            includeKaskoTheft: true,
            annualKaskoEUR: 300
        )
        XCTAssertEqual(withAmount, 422 + 300, accuracy: 0.01)
    }

    func testMaintenance_UsesLifetimeMilesNotCalendarYearsAlone() {
        // Stessa età (10 anni): 5.000 km/anno resta in fascia “young” (~31k mi);
        // 20.000 km/anno entra in fascia mid/old (~124k mi) → manutenzione più alta.
        let lowKm = OperatingCostCalculator.maintenancePerYear(
            vehicleAge: 10,
            powertrain: .ice,
            yearlyKm: 5_000,
            market: .IT
        )
        let highKm = OperatingCostCalculator.maintenancePerYear(
            vehicleAge: 10,
            powertrain: .ice,
            yearlyKm: 20_000,
            market: .IT
        )
        // Normalizzando al solo fattore km (×4), se usassimo solo età calendaria
        // i moltiplicatori età sarebbero uguali; con miglia il highKm deve crescere di più.
        let lowAt20kEquivalent = lowKm * (20_000.0 / 5_000.0)
        XCTAssertGreaterThan(highKm, lowAt20kEquivalent * 1.05,
                             "High lifetime miles should apply older CR band (low=\(lowKm) high=\(highKm))")
    }

    func testOperatingCostPerYear_UsesBolloHorizonAverageNotFirstYearOnly() throws {
        // Lazio EV 2022 + 5 anni: anno corrente spesso €0 (esenzione), media orizzonte > 0.
        let target = try XCTUnwrap(VehicleCatalogService.shared.vehicle(by: "tesla-model-3-2022"))
        let input = UserInput(
            dailyKm: 12_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 1.80,
            ownershipYears: 5,
            electricityPricePerKWh: 0.28,
            sourceVehicleId: "volkswagen-golf-2020",
            targetVehicleId: target.id,
            targetPurchasePrice: 40_000,
            targetBookletPowerKwP2: 100,
            italianRegion: .lazio
        )
        let years = max(1, input.ownershipYears)
        let horizon = OwnershipCostEstimates.bolloTotalOverHorizon(
            catalogTaxesPerYear: target.taxesPerYear,
            powertrain: target.powertrain,
            vehicleYear: target.year,
            referenceYear: Defaults.referenceCalendarYear,
            ownershipYears: years,
            bookletPowerKwP2: input.targetBookletPowerKwP2,
            italianRegion: .lazio,
            fuelKind: target.resolvedFuelKind,
            catalogPowerKw: nil
        )
        let firstYear = OwnershipCostEstimates.bolloPerYearDetail(
            catalogTaxesPerYear: target.taxesPerYear,
            powertrain: target.powertrain,
            vehicleYear: target.year,
            referenceYear: Defaults.referenceCalendarYear,
            bookletPowerKwP2: input.targetBookletPowerKwP2,
            italianRegion: .lazio,
            fuelKind: target.resolvedFuelKind,
            catalogPowerKw: nil
        )
        let age = max(0, Defaults.referenceCalendarYear - target.year)
        let exempt = ItalianRegion.lazio.evExemptionYears(forVehicleYear: target.year)
        XCTAssertLessThan(age, exempt, "Pinned ref year must still be inside Lazio EV exemption")
        XCTAssertEqual(firstYear.amount, 0, accuracy: 0.01, "Still in EV exemption at ref age \(age)")
        XCTAssertGreaterThan(horizon.amount / Double(years), 0)

        let yearCost = try XCTUnwrap(OperatingCostCalculator.operatingCostPerYear(
            vehicle: target,
            input: input,
            asSource: false
        ))
        let energy = EVSimulator().energyCostPerYear(
            vehicle: target,
            input: OperatingCostCalculator.makeSimulationInput(from: input),
            scenario: input.scenario,
            fuelOverrideLPerKm: nil,
            energyOverrideKWhPerKm: nil,
            asSource: false
        )
        let maintenance = OperatingCostCalculator.maintenancePerYear(
            vehicleAge: max(0, Defaults.referenceCalendarYear - target.year),
            powertrain: target.powertrain,
            yearlyKm: Double(input.dailyKm),
            market: input.market
        ) * input.scenario.evCostMultiplier
        let insurance = OwnershipCostEstimates.insurancePerYear(
            purchasePrice: OwnershipCostEstimates.operatingValueBasis(
                purchaseOrListPrice: input.targetPurchasePrice,
                vehicleYear: target.year,
                electrified: true,
                referenceYear: Defaults.referenceCalendarYear
            ),
            yearlyKm: Double(input.dailyKm),
            electrified: true,
            annualInsuranceOverrideEUR: input.annualInsuranceOverrideEUR,
            includeKaskoTheft: input.includeKaskoTheft,
            annualKaskoEUR: input.annualKaskoEUR
        )
        let expected = energy + maintenance + (horizon.amount / Double(years)) + insurance
        XCTAssertEqual(yearCost, expected, accuracy: 0.05)
        // Must not use first-year bollo (€0) as the only tax line.
        let wrongFirstYearOnly = energy + maintenance + firstYear.amount + insurance
        XCTAssertNotEqual(yearCost, wrongFirstYearOnly, accuracy: 0.05)
    }
}
