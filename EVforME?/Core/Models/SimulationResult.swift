//
//  SimulationResult.swift
//  EVforME?
//
//  Created by Andrea Ancellotti on 29/01/26.
//

import Foundation

/// Verdict on EV suitability for the user
enum EVVerdict: String {
    case yes = "yes"
    case maybe = "maybe"
    case roughlyEven = "roughlyEven"
    case notYet = "notYet"

    var emoji: String {
        switch self {
        case .yes: return "✅"
        case .maybe: return "🤔"
        case .roughlyEven: return "≈"
        case .notYet: return "⏳"
        }
    }
}

/// Result of EV simulation containing verdict, costs, and recommendations
struct SimulationResult {
    /// Overall verdict on EV suitability
    let verdict: EVVerdict

    /// Estimated charges per week from declared range. `nil` if EV/PHEV has no catalog range.
    let weeklyCharges: Int?

    /// Estimated yearly savings range compared to gas car (in local currency)
    let yearlySavingsRange: ClosedRange<Int>

    /// Mesi stimati per recuperare il premium di listino netto con il risparmio operativo. `nil` se non conviene.
    let breakEvenMonths: Int?

    /// Key reasons explaining the verdict
    let keyReasons: [String]

    /// Personalized fear vs reality items addressing common concerns
    let fearReality: [FearRealityItem]

    /// Year-by-year cumulative opex comparison across ownership horizon
    let yearlyComparison: [YearlyComparison]

    /// Spezzatino opex annuo veicolo attuale (allineato al motore).
    let sourceYearlyBreakdown: OperatingCostBreakdown

    /// Spezzatino opex annuo veicolo elettrificato (allineato al motore).
    let targetYearlyBreakdown: OperatingCostBreakdown

    let comparisonIntent: ComparisonIntent
    let ownershipYears: Int
    let netPurchasePremiumEUR: Double
    /// Anni di payback sul premium (solo «Sto comprando»). `nil` se non recuperabile.
    let paybackYears: Double?

    /// Titolo / descrizione / riga sotto il titolo in base a modalità e numeri.
    var headline: VerdictHeadline {
        let yearlyDelta = sourceYearlyBreakdown.total - targetYearlyBreakdown.total
        let years = max(1, ownershipYears)
        let totalOpex = yearlyDelta * Double(years)
        return VerdictHeadline.make(
            verdict: verdict,
            comparisonIntent: comparisonIntent,
            ownershipYears: years,
            yearlyDelta: yearlyDelta,
            totalOpexSavings: totalOpex,
            netPurchasePremiumEUR: netPurchasePremiumEUR,
            paybackYears: paybackYears
        )
    }

    /// Almeno un bollo EV post-5y non stimabile (manca P.2) → totale parziale.
    var hasPartialBolloTotal: Bool {
        !sourceYearlyBreakdown.taxesKnown || !targetYearlyBreakdown.taxesKnown
    }
}
