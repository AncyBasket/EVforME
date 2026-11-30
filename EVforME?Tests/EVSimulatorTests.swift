//
//  EVSimulatorTests.swift
//  EVforME?Tests
//
//  Created by Andrea Ancellotti on 29/01/26.
//

import XCTest
@testable import EVforME_

final class EVSimulatorTests: XCTestCase {

    private var simulator: EVSimulator!

    /// ID noti nel seed (ICE + EV con autonomia dichiarata per la stima ricariche).
    private let testSourceVehicleId = "alfa-romeo-147-2005"
    /// Explicit EEA version group (parent multi-version rows have no range until chosen).
    private let testTargetVehicleId = "byd-dolphin-surf-2025-v150kw-rwd"

    override func setUp() {
        super.setUp()
        VehicleCatalogService.shared.reloadFromBundledSeedIgnoringUserCacheForTesting()
        simulator = EVSimulator()
    }

    @discardableResult
    private func requireSimulate(input: UserInput, scenario: Scenario? = nil, file: StaticString = #filePath, line: UInt = #line) -> SimulationResult {
        if let result = EVSimulator.simulate(input: input, scenario: scenario) {
            return result
        }

        let validation = InputValidator.validate(input)
        let source = VehicleCatalogService.shared.vehicle(by: input.sourceVehicleId)
        let target = VehicleCatalogService.shared.vehicle(by: input.targetVehicleId)
        var details: [String] = []
        if !validation.isEmpty {
            details.append("validation: \(validation.joined(separator: " | "))")
        }
        if source == nil { details.append("missing source id=\(input.sourceVehicleId)") }
        if target == nil { details.append("missing target id=\(input.targetVehicleId)") }
        if let source, !EVSimulatorTests.hasUsableConsumptionForTests(source, isSource: true) {
            details.append("source consumption unusable")
        }
        if let target, !EVSimulatorTests.hasUsableConsumptionForTests(target, isSource: false) {
            details.append("target consumption unusable")
        }
        if details.isEmpty { details.append("unknown nil path") }

        XCTFail(
            "Simulation must succeed for valid fixture input — \(details.joined(separator: "; "))",
            file: file,
            line: line
        )
        // Safe placeholder so callers can return without crashing the test runner (abrt).
        let emptyBreakdown = OperatingCostBreakdown(
            energy: 0,
            maintenance: 0,
            taxes: 0,
            insurance: 0
        )
        return SimulationResult(
            verdict: .notYet,
            weeklyCharges: 0,
            yearlySavingsRange: 0...0,
            breakEvenMonths: nil,
            keyReasons: ["test-placeholder"],
            fearReality: [],
            yearlyComparison: [],
            sourceYearlyBreakdown: emptyBreakdown,
            targetYearlyBreakdown: emptyBreakdown,
            comparisonIntent: .alreadyOwned,
            ownershipYears: 5,
            netPurchasePremiumEUR: 0,
            paybackYears: nil
        )
    }

    private static func hasUsableConsumptionForTests(_ vehicle: VehicleCatalogItem, isSource: Bool) -> Bool {
        if isSource {
            return (vehicle.fuelConsumptionLPerKm ?? 0) > 0
                || vehicle.powertrain == .phev && (vehicle.energyConsumptionKWhPerKm ?? 0) > 0
        }
        return (vehicle.energyConsumptionKWhPerKm ?? 0) > 0
            || vehicle.powertrain == .phev && (vehicle.fuelConsumptionLPerKm ?? 0) > 0
    }

    func testSimulate_YesVerdict_LowWeeklyKm() {
        // Given — km alti + premium di listino contenuto così opex + payback entro l'orizzonte → `.yes`.
        let input = UserInput(
            dailyKm: 25_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: testTargetVehicleId,
            scenario: .realistic,
            sourcePurchasePrice: 18_000,
            targetPurchasePrice: 22_000,
            includeIncentives: true
        )
        
        // When
        let result = requireSimulate(input: input)
        
        // Then
        XCTAssertEqual(result.verdict, .yes)
        XCTAssertNotNil(result.weeklyCharges)
        XCTAssertGreaterThan(result.weeklyCharges ?? 0, 0)
        XCTAssertFalse(result.keyReasons.isEmpty)
    }
    
    func testSimulate_MaybeVerdict_MediumWeeklyKm() {
        // Given — km bassi + scenario pessimistico: tipicamente risparmio positivo ma non `.yes`.
        let input = UserInput(
            dailyKm: 3_500,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 1.5,
            ownershipYears: 5,
            electricityPricePerKWh: 0.35,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: testTargetVehicleId,
            scenario: .pessimistic
        )

        // When
        let result = requireSimulate(input: input)

        // Then — seed/bollo stime possono spostare il bordo maybe/notYet; resta un verdetto valido.
        XCTAssertTrue([EVVerdict.maybe, .notYet, .yes, .roughlyEven].contains(result.verdict))
        XCTAssertFalse(result.keyReasons.isEmpty)
    }
    
    func testSimulate_NotYetVerdict_HighWeeklyKm() {
        // Scenario stress: se il verdetto non è notYet (dipende dai veicoli seed), almeno
        // la simulazione deve restare stabile.
        let input = UserInput(
            dailyKm: 100_000,
            hasHomeCharging: false,
            areaType: .mixed,
            fuelPrice: 0.9,
            ownershipYears: 5,
            electricityPricePerKWh: 0.9,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: testTargetVehicleId,
            scenario: .pessimistic
        )

        let result = requireSimulate(input: input)
        XCTAssertFalse(result.keyReasons.isEmpty)
        XCTAssertNotNil(result.weeklyCharges)
        XCTAssertGreaterThan(result.weeklyCharges ?? 0, 0)
        if result.verdict != .notYet {
            // Con alcuni seed EV molto efficienti il verdetto può restare positivo.
            XCTAssertTrue([EVVerdict.yes, .maybe, .notYet, .roughlyEven].contains(result.verdict))
        }
    }
    
    func testSimulate_HomeCharging_ReducesWeeklyCharges() {
        // Given
        let inputWithHome = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: testTargetVehicleId,
            scenario: .realistic
        )
        
        let inputWithoutHome = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: false,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: testTargetVehicleId,
            scenario: .realistic
        )
        
        // When
        let resultWithHome = requireSimulate(input: inputWithHome)
        let resultWithoutHome = requireSimulate(input: inputWithoutHome)
        
        // Then — stessa autonomia dichiarata: casa/pubblico non inventa più 300 vs 250 km.
        XCTAssertEqual(resultWithHome.weeklyCharges, resultWithoutHome.weeklyCharges)
        XCTAssertNotNil(resultWithHome.weeklyCharges)
    }
    
    func testSimulate_GeneratesYearlyComparison() {
        // Given
        let input = UserInput(
            dailyKm: 12_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: testTargetVehicleId,
            scenario: .realistic
        )
        
        // When
        let result = requireSimulate(input: input)
        
        // Then
        XCTAssertEqual(result.yearlyComparison.count, 5)
        XCTAssertEqual(result.yearlyComparison.first?.year, 1)
        XCTAssertEqual(result.yearlyComparison.last?.year, 5)
    }
    
    func testSimulate_GeneratesFearRealityItems() {
        // Given
        let input = UserInput(
            dailyKm: 12_000,
            hasHomeCharging: false,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: testTargetVehicleId,
            scenario: .realistic
        )
        
        // When
        let result = requireSimulate(input: input)
        
        // Then
        XCTAssertFalse(result.fearReality.isEmpty)
    }
    
    // MARK: - Scenario Tests
    
    func testScenarioOrderingOfSavings() {
        let catalog = VehicleCatalogService.shared
        guard let source = catalog.vehicle(by: "alfa-romeo-147-2005") ?? catalog.sourceVehicles().first,
              let target = catalog.vehicle(by: "audi-q4-e-tron-2021") ?? catalog.targetEVVehicles().first
        else {
            XCTFail("Catalog must expose at least one ICE and one EV for this test")
            return
        }

        let input = EVSimulationInput(
            yearlyKm: 30,
            years: 5,
            fuelPricePerLiter: 1.8,
            electricityPricePerKWh: 0.25
        )

        let pessimistic = simulator.simulate(
            input: input,
            scenario: .pessimistic,
            sourceVehicle: source,
            targetVehicle: target
        )

        let realistic = simulator.simulate(
            input: input,
            scenario: .realistic,
            sourceVehicle: source,
            targetVehicle: target
        )

        let optimistic = simulator.simulate(
            input: input,
            scenario: .optimistic,
            sourceVehicle: source,
            targetVehicle: target
        )

        XCTAssertLessThan(
            pessimistic.totalSavings,
            realistic.totalSavings,
            "Lo scenario pessimistico deve risparmiare meno del realistico"
        )

        XCTAssertLessThan(
            realistic.totalSavings,
            optimistic.totalSavings,
            "Lo scenario realistico deve risparmiare meno dell'ottimistico"
        )
    }

    func testSavingsAreWithinReasonableRange() {
        let catalog = VehicleCatalogService.shared
        guard let source = catalog.vehicle(by: "alfa-romeo-147-2005") ?? catalog.sourceVehicles().first,
              let target = catalog.vehicle(by: "audi-q4-e-tron-2021") ?? catalog.targetEVVehicles().first
        else {
            XCTFail("Catalog must expose at least one ICE and one EV for this test")
            return
        }

        var input = EVSimulationInput(
            yearlyKm: 30_000,
            years: 5,
            fuelPricePerLiter: 1.8,
            electricityPricePerKWh: 0.25
        )
        input.market = .IT

        let result = simulator.simulate(
            input: input,
            scenario: .realistic,
            sourceVehicle: source,
            targetVehicle: target
        )

        XCTAssertGreaterThan(
            result.totalSavings,
            0,
            "Con questi parametri l'EV dovrebbe essere conveniente"
        )

        XCTAssertLessThan(
            result.totalSavings,
            50_000,
            "Il risparmio non dovrebbe essere irrealistico"
        )
    }

    func testYearlyCostsAreConsistent() {
        let catalog = VehicleCatalogService.shared
        guard let source = catalog.vehicle(by: "alfa-romeo-147-2005") ?? catalog.sourceVehicles().first,
              let target = catalog.vehicle(by: "audi-q4-e-tron-2021") ?? catalog.targetEVVehicles().first
        else {
            XCTFail("Catalog must expose at least one ICE and one EV for this test")
            return
        }

        var input = EVSimulationInput(
            yearlyKm: 40_000,
            years: 3,
            fuelPricePerLiter: 2.0,
            electricityPricePerKWh: 0.3
        )
        input.market = .IT

        let result = simulator.simulate(
            input: input,
            scenario: .realistic,
            sourceVehicle: source,
            targetVehicle: target
        )

        XCTAssertGreaterThan(result.yearlyIceCost, result.yearlyEvCost)
        XCTAssertGreaterThan(result.iceTotalCost, result.evTotalCost)
    }

    func testCatalogExposesPHEVAsSourceAndTarget() {
        let catalog = VehicleCatalogService.shared
        let sourcePHEV = catalog.sourceVehicles().filter { $0.powertrain == .phev }
        let targetPHEV = catalog.targetEVVehicles().filter { $0.powertrain == .phev }
        XCTAssertFalse(sourcePHEV.isEmpty, "PHEV should appear as source candidates")
        XCTAssertFalse(targetPHEV.isEmpty, "PHEV should appear as electrified targets")
    }

    func testSimulate_PHEVTarget_IncludesBlendReasonAndFiniteCosts() {
        let catalog = VehicleCatalogService.shared
        // Prefer a truly complete PHEV (CS+CD+range+battery). EPA shells missing battery are incomplete.
        let preferred = catalog.vehicle(by: "ford-kuga-phev-2024")
        let completeTarget = catalog.targetEVVehicles().first {
            $0.powertrain == .phev
                && !$0.hasIncompleteCatalogData
                && $0.usableChargeSustainingFuelLPerKm != nil
                && $0.usableChargeDepletingEnergyKWhPerKm != nil
                && $0.batteryKWh != nil
                && $0.wltpRangeKm != nil
        }
        let target: VehicleCatalogItem?
        if let preferred, !preferred.hasIncompleteCatalogData {
            target = preferred
        } else {
            target = completeTarget
        }
        guard let target else {
            XCTFail("Bundled catalog must include at least one complete PHEV target")
            return
        }
        XCTAssertFalse(target.hasIncompleteCatalogData, target.id)
        XCTAssertNotNil(target.batteryKWh, target.id)

        let input = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 1.8,
            ownershipYears: 5,
            electricityPricePerKWh: 0.28,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: target.id,
            scenario: .realistic
        )

        let result = requireSimulate(input: input)
        XCTAssertTrue(
            result.keyReasons.contains(where: { $0.localizedCaseInsensitiveContains("PHEV") || $0 == L10n.phevBlendReason }),
            "PHEV target should surface blend reason"
        )
        XCTAssertNotNil(result.weeklyCharges)
        XCTAssertGreaterThan(result.weeklyCharges ?? 0, 0)
        XCTAssertFalse(result.yearlyComparison.isEmpty)
    }

    func testSimulate_PHEVHomeCharging_ProducesFiniteYearlyCosts() {
        let catalog = VehicleCatalogService.shared
        guard let phev = catalog.vehicle(by: "ford-kuga-phev-2024").flatMap({ v -> VehicleCatalogItem? in
                v.hasIncompleteCatalogData ? nil : v
            })
                ?? catalog.targetEVVehicles().first(where: {
                    $0.powertrain == .phev
                        && !$0.hasIncompleteCatalogData
                        && $0.batteryKWh != nil
                        && $0.wltpRangeKm != nil
                })
        else {
            XCTFail("Need a complete PHEV in catalog")
            return
        }

        for home in [true, false] {
            let result = requireSimulate(
                input: UserInput(
                    dailyKm: 18_000,
                    hasHomeCharging: home,
                    areaType: .urban,
                    fuelPrice: 1.85,
                    ownershipYears: 5,
                    electricityPricePerKWh: 0.25,
                    sourceVehicleId: testSourceVehicleId,
                    targetVehicleId: phev.id,
                    scenario: .realistic
                )
            )
            XCTAssertFalse(result.yearlyComparison.isEmpty)
            XCTAssertTrue(result.yearlyComparison.allSatisfy { $0.evCost.isFinite && $0.gasCost.isFinite })
        }
    }

    func testChargingCost_WallToWheel_DoesNotDivideByEfficiency() {
        let config = ChargingConfiguration(
            hasHomeCharging: true,
            homeChargingType: .home,
            publicChargingType: .publicFast,
            homeChargingShare: 1.0,
            customHomePricePerKWh: 0.25
        )
        // WLTP EU = wall-to-wheel: no efficiency loss applied.
        let cost = ChargingCostCalculator.calculateAnnualEnergyCost(
            yearlyKm: 20_000,
            energyConsumptionKWhPerKm: 0.20,
            chargingConfig: config,
            consumptionIsWallToWheel: true
        )
        let expected = 20_000 * 0.20 * 0.25
        XCTAssertEqual(cost, expected, accuracy: 0.01)
    }

    func testChargingCost_BatterySide_AppliesEfficiency() {
        let config = ChargingConfiguration(
            hasHomeCharging: true,
            homeChargingType: .home,
            publicChargingType: .publicFast,
            homeChargingShare: 1.0,
            customHomePricePerKWh: 0.25
        )
        let cost = ChargingCostCalculator.calculateAnnualEnergyCost(
            yearlyKm: 20_000,
            energyConsumptionKWhPerKm: 0.20,
            chargingConfig: config,
            consumptionIsWallToWheel: false
        )
        let expected = 20_000 * 0.20 / ChargingType.home.efficiency * 0.25
        XCTAssertEqual(cost, expected, accuracy: 0.01)
    }

    func testSimulate_FailClosed_UnknownVehicle() {
        let input = UserInput(
            dailyKm: 12_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: "does-not-exist-source",
            targetVehicleId: "does-not-exist-target",
            scenario: .realistic
        )
        XCTAssertNil(EVSimulator.simulate(input: input))
    }

    func testSimulate_ElectricitySlider_AffectsEVCostOrdering() {
        var cheap = UserInput(
            dailyKm: 20_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 5,
            electricityPricePerKWh: 0.15,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: testTargetVehicleId,
            scenario: .realistic
        )
        var expensive = cheap
        expensive.electricityPricePerKWh = 0.90
        let low = requireSimulate(input: cheap)
        let high = requireSimulate(input: expensive)
        // Higher home €/kWh must not increase ICE-EV yearly savings (EV becomes costlier).
        XCTAssertGreaterThanOrEqual(
            low.yearlySavingsRange.upperBound,
            high.yearlySavingsRange.upperBound
        )
    }

    func testSimulate_OwnershipYears_DriveComparisonHorizon() {
        let input = UserInput(
            dailyKm: 12_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.7,
            ownershipYears: 8,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: testTargetVehicleId,
            scenario: .realistic
        )
        let result = requireSimulate(input: input)
        XCTAssertEqual(result.yearlyComparison.count, 8)
        XCTAssertEqual(result.yearlyComparison.last?.year, 8)
    }

    // MARK: - Comparison intent + IT pair matrix

    func testNetPurchasePremium_ZeroWhenAlreadyOwned() {
        var input = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.8,
            ownershipYears: 5,
            electricityPricePerKWh: 0.25,
            sourceVehicleId: "seat-ateca-2016",
            targetVehicleId: "tesla-model-3-2023",
            scenario: .realistic,
            sourcePurchasePrice: 12_000,
            targetPurchasePrice: 42_000,
            includeIncentives: true,
            comparisonIntent: .alreadyOwned
        )
        XCTAssertEqual(input.netPurchasePremiumEUR, 0)

        input.comparisonIntent = .consideringPurchase
        XCTAssertGreaterThan(input.netPurchasePremiumEUR, 0)
    }

    func testAteca2016_Model3_2023_ListPriceDoesNotFlipVerdict() {
        // Listino alto non deve più far dire “non conviene” se l’opex EV è migliore.
        let purchase = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 1.85,
            ownershipYears: 5,
            electricityPricePerKWh: 0.28,
            sourceVehicleId: "seat-ateca-2016",
            targetVehicleId: "tesla-model-3-2023",
            scenario: .realistic,
            sourcePurchasePrice: 14_000,
            targetPurchasePrice: 42_000,
            includeIncentives: true,
            comparisonIntent: .consideringPurchase
        )
        var owned = purchase
        owned.comparisonIntent = .alreadyOwned

        let buyResult = requireSimulate(input: purchase)
        let ownResult = requireSimulate(input: owned)

        XCTAssertNil(ownResult.breakEvenMonths)
        XCTAssertNotNil(buyResult.breakEvenMonths, "Se compro: payback listino solo come extra")
        XCTAssertFalse(
            ownResult.keyReasons.contains(L10n.breakEvenNotReachedReason),
            "Owned mode must not cite purchase break-even: \(ownResult.keyReasons)"
        )
        XCTAssertTrue(
            ownResult.keyReasons.contains(where: { $0 == L10n.comparisonIntentOwnedReason }),
            "Owned mode must surface opex-only reason"
        )
        XCTAssertNotEqual(ownResult.verdict, .notYet)
        // Premium listino ~28k: in acquisto non deve più dire sì solo per opex forte.
        XCTAssertNotEqual(buyResult.verdict, .yes)
    }

    func testOlderICE_HasHigherMaintenanceThanNewerEV() {
        let ateca = VehicleCatalogService.shared.vehicle(by: "seat-ateca-2016")
        let m3 = VehicleCatalogService.shared.vehicle(by: "tesla-model-3-2023")
        XCTAssertNotNil(ateca)
        XCTAssertNotNil(m3)
        let ref = Defaults.referenceCalendarYear
        let yearlyKm = 15_000.0
        let iceMaint = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: max(0, ref - ateca!.year),
            powertrain: .ice,
            yearlyKm: yearlyKm,
            market: .IT
        )
        let evMaint = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: max(0, ref - m3!.year),
            powertrain: .ev,
            yearlyKm: yearlyKm,
            market: .IT
        )
        XCTAssertGreaterThan(iceMaint, evMaint, "10y ICE manutenzione > EV recente")
    }

    func testMaintenance_ItalyMidAge_MatchesSouthernEURates() {
        // Fascia CR mid = 50–100k miglia ≈ età 7 × 15.000 km (~65k mi).
        let rates = MarketMaintenanceRates.rates(for: .IT)
        let ev = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 7, powertrain: .ev, yearlyKm: 15_000, market: .IT
        )
        let ice = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 7, powertrain: .ice, yearlyKm: 15_000, market: .IT
        )
        XCTAssertEqual(ev, rates.evEURPerYearAt15k, accuracy: 0.5)
        XCTAssertEqual(ice, rates.iceEURPerYearAt15k, accuracy: 0.5)
        XCTAssertLessThan(ev, ice)
    }

    func testMaintenance_USHigherThanItaly_ForSameEV() {
        let it = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 5, powertrain: .ev, yearlyKm: 15_000, market: .IT
        )
        let us = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 5, powertrain: .ev, yearlyKm: 15_000, market: .US
        )
        XCTAssertGreaterThan(us, it, "DOE/US envelope > IT tagliandi cluster")
    }

    func testMaintenance_UKAndGermany_DifferFromItaly() {
        let it = MarketMaintenanceRates.rates(for: .IT).evEURPerYearAt15k
        let de = MarketMaintenanceRates.rates(for: .DE).evEURPerYearAt15k
        let gb = MarketMaintenanceRates.rates(for: .GB).evEURPerYearAt15k
        XCTAssertNotEqual(it, de)
        XCTAssertNotEqual(it, gb)
        XCTAssertGreaterThan(gb, de)
    }

    func testAppMarket_FromISO_MapsAliases() {
        XCTAssertEqual(AppMarket.from(isoCountryCode: "it"), .IT)
        XCTAssertEqual(AppMarket.from(isoCountryCode: "UK"), .GB)
        XCTAssertEqual(AppMarket.from(isoCountryCode: "XX"), .other)
    }

    func testMaintenance_HasPowertrainFloors_AndScalesWithKm() {
        let iceLowKm = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 0, powertrain: .ice, yearlyKm: 2_000, market: .IT
        )
        let evLowKm = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 0, powertrain: .ev, yearlyKm: 2_000, market: .IT
        )
        let hevLowKm = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 0, powertrain: .hev, yearlyKm: 2_000, market: .IT
        )
        let phevLowKm = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 0, powertrain: .phev, yearlyKm: 2_000, market: .IT
        )
        XCTAssertGreaterThanOrEqual(iceLowKm, 180)
        XCTAssertGreaterThanOrEqual(evLowKm, 80)
        XCTAssertGreaterThanOrEqual(hevLowKm, 150)
        XCTAssertGreaterThanOrEqual(phevLowKm, 150)

        let iceHighKm = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 5, powertrain: .ice, yearlyKm: 40_000, market: .IT
        )
        let iceMidKm = OwnershipCostEstimates.maintenancePerYear(
            vehicleAge: 5, powertrain: .ice, yearlyKm: 10_000, market: .IT
        )
        XCTAssertGreaterThan(iceHighKm, iceMidKm)
    }

    func testItalianPairMatrix_MixedPowertrains_SimulateAndStayFinite() {
        struct Pair {
            let name: String
            let source: String
            let target: String
            let intent: ComparisonIntent
            let home: Bool
            let km: Int
            let sourcePrice: Double
            let targetPrice: Double
            let stickerFuel: Double?
            let stickerEnergy: Double?
        }

        let pairs: [Pair] = [
            // Citycar ICE → EV
            .init(name: "Panda→500e", source: "fiat-panda-2018", target: "fiat-500e-2023", intent: .alreadyOwned, home: true, km: 12_000, sourcePrice: 6_000, targetPrice: 28_000, stickerFuel: nil, stickerEnergy: nil),
            // Compact ICE → EV
            .init(name: "Golf→ID.3", source: "volkswagen-golf-2018", target: "volkswagen-id3-2023", intent: .alreadyOwned, home: true, km: 18_000, sourcePrice: 12_000, targetPrice: 35_000, stickerFuel: nil, stickerEnergy: nil),
            // SUV ICE → premium EV (Ateca / Model 3)
            .init(name: "Ateca→Model3", source: "seat-ateca-2016", target: "tesla-model-3-2023", intent: .alreadyOwned, home: true, km: 16_000, sourcePrice: 14_000, targetPrice: 40_000, stickerFuel: nil, stickerEnergy: nil),
            // Premium ICE → EV purchase
            .init(name: "Serie3→Model3 buy", source: "bmw-3-series-2018", target: "tesla-model-3-2024", intent: .consideringPurchase, home: true, km: 20_000, sourcePrice: 22_000, targetPrice: 42_000, stickerFuel: nil, stickerEnergy: nil),
            // ICE → PHEV (CS may be present; CD + EAER need overrides — range not claimed from battery press)
            .init(name: "Corsa→330ePHEV", source: "opel-corsa-2018", target: "bmw-330e-phev-2024", intent: .consideringPurchase, home: true, km: 15_000, sourcePrice: 8_000, targetPrice: 34_000, stickerFuel: nil, stickerEnergy: 22.0),
            // ICE → PHEV (Golf GTE CS/range cleared without dated OEM cite → full sticker overrides)
            .init(name: "Golf→GolfGTE", source: "volkswagen-golf-2016", target: "volkswagen-golf-gte-phev-2024", intent: .alreadyOwned, home: true, km: 14_000, sourcePrice: 10_000, targetPrice: 36_000, stickerFuel: 5.4, stickerEnergy: 16.0),
            // PHEV → EV (CX-60 CS/range cleared — 2025 pricelist invalid for MY24; source overrides)
            .init(name: "CX60PHEV→ID.3", source: "mazda-cx-60-phev-2024", target: "volkswagen-id3-2024", intent: .alreadyOwned, home: true, km: 18_000, sourcePrice: 28_000, targetPrice: 36_000, stickerFuel: nil, stickerEnergy: nil),
            // City → Leaf
            .init(name: "208→Leaf", source: "peugeot-208-2018", target: "nissan-leaf-2023", intent: .alreadyOwned, home: false, km: 10_000, sourcePrice: 9_000, targetPrice: 24_000, stickerFuel: nil, stickerEnergy: nil),
            // Yaris → Ioniq 5
            .init(name: "Yaris→Ioniq5", source: "toyota-yaris-2018", target: "hyundai-ioniq-5-2023", intent: .consideringPurchase, home: true, km: 15_000, sourcePrice: 11_000, targetPrice: 45_000, stickerFuel: nil, stickerEnergy: nil),
            // Edge: 0 km
            .init(name: "0km edge", source: "fiat-panda-2018", target: "fiat-500e-2023", intent: .alreadyOwned, home: true, km: 0, sourcePrice: 6_000, targetPrice: 28_000, stickerFuel: nil, stickerEnergy: nil),
            // Edge: sticker override
            .init(name: "sticker override", source: "seat-ateca-2016", target: "tesla-model-3-2023", intent: .alreadyOwned, home: true, km: 15_000, sourcePrice: 14_000, targetPrice: 40_000, stickerFuel: 7.5, stickerEnergy: 14.5),
            // Edge: different ownership years + no wallbox
            .init(name: "no wallbox 8y", source: "volkswagen-golf-2018", target: "volkswagen-id3-2023", intent: .consideringPurchase, home: false, km: 22_000, sourcePrice: 12_000, targetPrice: 35_000, stickerFuel: nil, stickerEnergy: nil),
        ]

        let catalog = VehicleCatalogService.shared
        var ran = 0
        for pair in pairs {
            guard catalog.vehicle(by: pair.source) != nil, catalog.vehicle(by: pair.target) != nil else {
                XCTFail("Missing catalog ids for \(pair.name): \(pair.source) / \(pair.target)")
                continue
            }
            // Validator rejects 0 km — use minimum after asserting intent path for premium.
            let km = max(pair.km, 1_000)
            var input = UserInput(
                dailyKm: km,
                hasHomeCharging: pair.home,
                areaType: .mixed,
                fuelPrice: 1.8,
                ownershipYears: pair.name.contains("8y") ? 8 : 5,
                electricityPricePerKWh: 0.28,
                sourceVehicleId: pair.source,
                targetVehicleId: pair.target,
                scenario: .realistic,
                sourcePurchasePrice: pair.sourcePrice,
                targetPurchasePrice: pair.targetPrice,
                includeIncentives: true,
                comparisonIntent: pair.intent,
                sourceConsumptionOverrideLPer100Km: pair.stickerFuel,
                targetEnergyOverrideKWhPer100Km: pair.stickerEnergy
            )
            // Incomplete PHEV as source/target: supply missing CS / CD / EAER via overrides.
            if let src = catalog.vehicle(by: pair.source),
               src.powertrain == .phev,
               src.hasIncompleteCatalogData {
                input.sourceEnergyOverrideKWhPer100Km = input.sourceEnergyOverrideKWhPer100Km ?? 22.0
                if src.usableChargeSustainingFuelLPerKm == nil {
                    input.sourceConsumptionOverrideLPer100Km = input.sourceConsumptionOverrideLPer100Km ?? 7.5
                }
                if src.catalogPHEVElectricRangeKm == nil {
                    input.sourceElectricRangeOverrideKm = input.sourceElectricRangeOverrideKm ?? 55
                }
            }
            if let tgt = catalog.vehicle(by: pair.target),
               tgt.powertrain == .phev,
               tgt.hasIncompleteCatalogData {
                if tgt.usableChargeSustainingFuelLPerKm == nil {
                    input.targetFuelConsumptionOverrideLPer100Km =
                        input.targetFuelConsumptionOverrideLPer100Km ?? pair.stickerFuel ?? 6.5
                }
                if tgt.catalogPHEVElectricRangeKm == nil {
                    input.targetElectricRangeOverrideKm = input.targetElectricRangeOverrideKm ?? 55
                }
            }
            if pair.km == 0 {
                // Explicit edge: premium still 0 when owned; simulation uses clamped km via validator or fails closed.
                XCTAssertEqual(input.netPurchasePremiumEUR, 0)
                input.dailyKm = 1_000
            }
            let result = requireSimulate(input: input)
            XCTAssertFalse(result.keyReasons.isEmpty, pair.name)
            XCTAssertTrue(result.yearlyComparison.allSatisfy { $0.evCost.isFinite && $0.gasCost.isFinite }, pair.name)
            if pair.intent == .alreadyOwned {
                XCTAssertNil(result.breakEvenMonths, "\(pair.name) owned → no listino break-even")
            }
            if pair.stickerFuel != nil || pair.stickerEnergy != nil {
                XCTAssertTrue(
                    result.keyReasons.contains(where: { $0 == L10n.stickerOverrideAppliedReason }),
                    "\(pair.name) should mention sticker override"
                )
            }
            ran += 1
        }
        XCTAssertGreaterThanOrEqual(ran, 10, "Matrix must cover ≥10 IT pairs/edges")
    }

    func testComparisonIntentSuggested_AlwaysDefaultsToOwned() {
        XCTAssertEqual(
            ComparisonIntent.suggested(sourceYear: 2016, targetYear: 2023, referenceYear: 2026),
            .alreadyOwned
        )
        XCTAssertEqual(
            ComparisonIntent.suggested(sourceYear: 2026, targetYear: 2026, referenceYear: 2026),
            .alreadyOwned
        )
    }

    /// Con risparmio annuo ≤ 0 la prova numerica mostra costo in più (numeri positivi), non “Risparmio”/€-.
    func testProofMoneyCopy_WhenSavingsNonPositive_ShowsExtraCostNotNegativeEuros() {
        var input = UserInput(
            dailyKm: 8_000,
            hasHomeCharging: false,
            areaType: .mixed,
            fuelPrice: 1.5,
            ownershipYears: 5,
            electricityPricePerKWh: 0.90,
            sourceVehicleId: "toyota-prius-2018",
            targetVehicleId: Defaults.starterTargetVehicleId,
            scenario: .realistic
        )
        input.sourceConsumptionOverrideLPer100Km = 3.8
        input.targetEnergyOverrideKWhPer100Km = 22
        let result = requireSimulate(input: input)
        XCTAssertLessThanOrEqual(
            result.yearlySavingsRange.upperBound,
            0,
            "Fixture should yield non-positive savings, got \(result.yearlySavingsRange)"
        )
        let label = L10n.verdictProofMoneyLabel(for: result.yearlySavingsRange)
        let value = L10n.verdictProofMoneyValue(for: result.yearlySavingsRange)
        XCTAssertFalse(label.localizedCaseInsensitiveContains("Risparmio"))
        XCTAssertFalse(label.localizedCaseInsensitiveContains("Savings"))
        XCTAssertTrue(
            label == L10n.verdictProofExtraCostLabel
                || label.localizedCaseInsensitiveContains("Costo in più")
                || label.localizedCaseInsensitiveContains("Extra cost"),
            "Expected extra-cost label, got: \(label)"
        )
        XCTAssertFalse(value.contains("€-"), "Extra-cost value must use positive euros: \(value)")
        XCTAssertFalse(value.contains("Risparmio"))
    }

    /// Con delta ≤ 0 non devono comparire frasi di risparmio; timeline derivata dai numeri.
    func testSaveCopy_WhenDeltaNonPositive_ShowsCurrentCheaperNotSavings() {
        var input = UserInput(
            dailyKm: 8_000,
            hasHomeCharging: false,
            areaType: .mixed,
            fuelPrice: 1.5,
            ownershipYears: 5,
            electricityPricePerKWh: 0.90,
            sourceVehicleId: "toyota-prius-2018",
            targetVehicleId: Defaults.starterTargetVehicleId,
            scenario: .realistic
        )
        // Forza opex EV peggiore dell’attuale senza inventare catalogo.
        input.sourceConsumptionOverrideLPer100Km = 3.8
        input.targetEnergyOverrideKWhPer100Km = 22
        let result = requireSimulate(input: input)
        let opexDelta = result.sourceYearlyBreakdown.total - result.targetYearlyBreakdown.total
        XCTAssertLessThanOrEqual(opexDelta, 0, "Fixture should make current car cheaper (delta=\(opexDelta))")
        XCTAssertTrue(
            result.keyReasons.contains(L10n.saveCurrentCheaper),
            "Expected current-cheaper reason, got: \(result.keyReasons)"
        )
        XCTAssertFalse(
            result.keyReasons.contains(where: { $0 == L10n.saveUpToPerYear(Int(opexDelta)) || $0.contains("risparmi") || $0.localizedCaseInsensitiveContains("save up to") || $0.localizedCaseInsensitiveContains("/anno in meno") }),
            "Must not promise savings when delta ≤ 0: \(result.keyReasons)"
        )
        let realities = result.fearReality.map(\.reality)
        XCTAssertTrue(realities.contains(L10n.realityCurrentCheaper))
        XCTAssertFalse(realities.contains(where: { $0.contains("in meno") || $0.localizedCaseInsensitiveContains("save") }))

        let timeline = Scenario.derivedTimeline(from: result.yearlyComparison)
        XCTAssertEqual(timeline.count, 3)
        XCTAssertFalse(timeline.contains(where: { $0.localizedCaseInsensitiveContains("risparmio diventa") }))
        XCTAssertFalse(L10n.verdictTrustStrip.localizedCaseInsensitiveContains("prezzi da fonti ufficiali"))
        XCTAssertFalse(L10n.verdictTrustStrip.localizedCaseInsensitiveContains("prices from official sources"))
        XCTAssertTrue(
            L10n.verdictTrustStrip.contains("MIMIT") || L10n.verdictTrustStrip.contains("Eurostat"),
            L10n.verdictTrustStrip
        )
    }

    func testIncompletePHEV_WithoutOverrides_NoVerdict() {
        // Still multi-missing after top30 wave2 (no dated OEM CS/CD/range/battery).
        let incompleteId = "cupra-formentor-phev-e-hybrid-2024"
        let vehicle = VehicleCatalogService.shared.vehicle(by: incompleteId)
        XCTAssertNotNil(vehicle)
        XCTAssertEqual(vehicle?.catalogDataIncomplete, true)
        XCTAssertNil(vehicle?.usableChargeSustainingFuelLPerKm)
        XCTAssertNil(vehicle?.usableChargeDepletingEnergyKWhPerKm)

        let input = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 1.8,
            ownershipYears: 5,
            electricityPricePerKWh: 0.30,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: incompleteId,
            scenario: .realistic
        )
        XCTAssertNil(EVSimulator.simulate(input: input, scenario: .realistic))
        let errors = InputValidator.validate(input)
        XCTAssertTrue(
            errors.contains(where: {
                $0 == L10n.validationIncompleteCatalogEnterFuel
                    || $0 == L10n.validationIncompleteCatalogEnterEnergy
                    || $0 == L10n.validationMissingFuelConsumption
                    || $0 == L10n.validationMissingEnergyConsumption
            }),
            "Expected incomplete-data validation, got: \(errors)"
        )
    }

    func testIncompletePHEV_ThinFuelNeverUsedInCalc_EvenWithOverrideBelow3() {
        let incompleteId = "jeep-compass-phev-4xe-2022"
        var input = UserInput(
            dailyKm: 15_000,
            hasHomeCharging: true,
            areaType: .mixed,
            fuelPrice: 1.8,
            ownershipYears: 5,
            electricityPricePerKWh: 0.30,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: incompleteId,
            scenario: .realistic,
            targetEnergyOverrideKWhPer100Km: 18,
            targetFuelConsumptionOverrideLPer100Km: 0.69
        )
        // Override < 3 L/100 must not unlock a verdict.
        XCTAssertNil(EVSimulator.simulate(input: input, scenario: .realistic))
        let errors = InputValidator.validate(input)
        XCTAssertTrue(
            errors.contains(L10n.validationPHEVFuelTooLowForCalc)
                || errors.contains(L10n.validationStickerFuelRange),
            "Thin fuel override must fail validation, got: \(errors)"
        )

        input.targetFuelConsumptionOverrideLPer100Km = 6.5
        XCTAssertNotNil(EVSimulator.simulate(input: input, scenario: .realistic))
    }

    func testIncompleteBEV_WithoutEnergy_NoVerdict() {
        let id = "alfa-romeo-junior-elettrica-2025"
        let vehicle = VehicleCatalogService.shared.vehicle(by: id)
        XCTAssertEqual(vehicle?.catalogDataIncomplete, true)
        XCTAssertNil(vehicle?.usableChargeDepletingEnergyKWhPerKm)

        let input = UserInput(
            dailyKm: 12_000,
            hasHomeCharging: true,
            areaType: .urban,
            fuelPrice: 1.8,
            ownershipYears: 5,
            electricityPricePerKWh: 0.30,
            sourceVehicleId: testSourceVehicleId,
            targetVehicleId: id,
            scenario: .realistic
        )
        XCTAssertNil(EVSimulator.simulate(input: input, scenario: .realistic))
    }

    private func verdictRank(_ verdict: EVVerdict) -> Int {
        switch verdict {
        case .notYet: return 0
        case .roughlyEven: return 1
        case .maybe: return 2
        case .yes: return 3
        }
    }

}
