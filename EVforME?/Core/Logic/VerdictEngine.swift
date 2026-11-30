//
//  VerdictEngine.swift
//  EVforME?
//
//  Created by Andrea Ancellotti on 29/01/26.
//

import Foundation

/// Soglie del verdetto — scelte dell’app, non da una fonte esterna.
enum VerdictThresholds {
    /// Scelta dell’app, non da una fonte esterna.
    static let roughlyEvenYearlyEUR: Double = 120

    /// Scelta dell’app, non da una fonte esterna. (optimistic / realistic / pessimistic)
    static func savingsThreshold(for scenario: Scenario) -> Double {
        switch scenario {
        case .optimistic: return 1_500
        case .realistic: return 2_000
        case .pessimistic: return 2_500
        }
    }

    /// Scelta dell’app, non da una fonte esterna. (optimistic / realistic / pessimistic)
    static func yearlyDeltaThreshold(for scenario: Scenario) -> Double {
        switch scenario {
        case .optimistic: return 250
        case .realistic: return 350
        case .pessimistic: return 450
        }
    }
}

struct VerdictEngine {

    /// Verdetto in base alla modalità:
    /// - «Già mie»: solo costi di gestione (opex).
    /// - «Sto comprando»: opex sul periodo meno il premium d’acquisto netto.
    static func evaluate(
        result: EVSimulationResult,
        scenario: Scenario,
        netPurchasePremiumEUR: Double = 0,
        ownershipYears: Int = 5,
        comparisonIntent: ComparisonIntent = .alreadyOwned
    ) -> EVVerdict {
        let years = max(1, ownershipYears)
        let yearlyDelta = result.yearlyIceCost - result.yearlyEvCost
        // EVSimulator: totalSavings = yearlyDelta × years (stesso orizzonte).
        let savings = result.totalSavings
        let savingsThreshold = VerdictThresholds.savingsThreshold(for: scenario)
        let deltaThreshold = VerdictThresholds.yearlyDeltaThreshold(for: scenario)
        let evenBand = VerdictThresholds.roughlyEvenYearlyEUR

        switch comparisonIntent {
        case .alreadyOwned:
            if abs(yearlyDelta) < evenBand {
                return .roughlyEven
            }
            if yearlyDelta > deltaThreshold && savings > savingsThreshold {
                return .yes
            }
            if yearlyDelta > 0, savings > 0 {
                return .maybe
            }
            return .notYet

        case .consideringPurchase:
            let netOverPeriod = savings - netPurchasePremiumEUR
            if abs(netOverPeriod) < evenBand * Double(years) {
                return .roughlyEven
            }
            let payback = paybackYears(
                netPurchasePremiumEUR: netPurchasePremiumEUR,
                yearlyDelta: yearlyDelta
            )
            if netOverPeriod > savingsThreshold,
               let payback,
               payback <= Double(years) {
                return .yes
            }
            if netOverPeriod > 0 {
                return .maybe
            }
            return .notYet
        }
    }

    /// Anni per recuperare il premium con il delta annuo di gestione.
    static func paybackYears(netPurchasePremiumEUR: Double, yearlyDelta: Double) -> Double? {
        if yearlyDelta <= 0 { return nil }
        if netPurchasePremiumEUR <= 0 { return 0 }
        return netPurchasePremiumEUR / yearlyDelta
    }
}
