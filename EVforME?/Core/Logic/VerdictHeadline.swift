//
//  VerdictHeadline.swift
//  EVforME?
//

import Foundation

struct VerdictHeadline: Equatable {
    let title: String
    let description: String
    let underHeadline: String

    static func make(
        verdict: EVVerdict,
        comparisonIntent: ComparisonIntent,
        ownershipYears: Int,
        yearlyDelta: Double,
        totalOpexSavings: Double,
        netPurchasePremiumEUR: Double,
        paybackYears: Double?
    ) -> VerdictHeadline {
        let years = max(1, ownershipYears)
        switch comparisonIntent {
        case .alreadyOwned:
            return ownedHeadline(verdict: verdict)
        case .consideringPurchase:
            return purchaseHeadline(
                verdict: verdict,
                years: years,
                totalOpexSavings: totalOpexSavings,
                netPurchasePremiumEUR: netPurchasePremiumEUR,
                paybackYears: paybackYears
            )
        }
    }

    private static func ownedHeadline(verdict: EVVerdict) -> VerdictHeadline {
        let under = L10n.verdictUnderHeadlineOwned
        switch verdict {
        case .yes:
            return VerdictHeadline(
                title: L10n.verdictOwnedYesTitle,
                description: L10n.verdictOwnedYesDescription,
                underHeadline: under
            )
        case .maybe:
            return VerdictHeadline(
                title: L10n.verdictOwnedMaybeTitle,
                description: L10n.verdictOwnedMaybeDescription,
                underHeadline: under
            )
        case .roughlyEven:
            return VerdictHeadline(
                title: L10n.verdictOwnedRoughlyEvenTitle,
                description: L10n.verdictOwnedRoughlyEvenDescription,
                underHeadline: under
            )
        case .notYet:
            return VerdictHeadline(
                title: L10n.verdictOwnedNotYetTitle,
                description: L10n.verdictOwnedNotYetDescription,
                underHeadline: under
            )
        }
    }

    private static func purchaseHeadline(
        verdict: EVVerdict,
        years: Int,
        totalOpexSavings: Double,
        netPurchasePremiumEUR: Double,
        paybackYears: Double?
    ) -> VerdictHeadline {
        let under = L10n.verdictUnderHeadlinePurchase(years)
        let opexInt = Int(totalOpexSavings.rounded())
        let premiumInt = Int(netPurchasePremiumEUR.rounded())
        let netInt = Int((totalOpexSavings - netPurchasePremiumEUR).rounded())
        let paybackText = formatPaybackYears(paybackYears)

        switch verdict {
        case .yes:
            return VerdictHeadline(
                title: L10n.verdictPurchaseYesTitle,
                description: L10n.verdictPurchaseYesDescription(years, opexInt, premiumInt, paybackText),
                underHeadline: under
            )
        case .maybe:
            return VerdictHeadline(
                title: L10n.verdictPurchaseMaybeTitle,
                description: L10n.verdictPurchaseMaybeDescription(years, opexInt, premiumInt, paybackText),
                underHeadline: under
            )
        case .roughlyEven:
            return VerdictHeadline(
                title: L10n.verdictPurchaseRoughlyEvenTitle,
                description: L10n.verdictPurchaseRoughlyEvenDescription(years),
                underHeadline: under
            )
        case .notYet:
            let against = max(0, -netInt)
            return VerdictHeadline(
                title: L10n.verdictPurchaseNotYetTitle(years),
                description: L10n.verdictPurchaseNotYetDescription(years, opexInt, premiumInt, against),
                underHeadline: under
            )
        }
    }

    private static func formatPaybackYears(_ years: Double?) -> String {
        guard let years else { return "—" }
        let formatter = NumberFormatter()
        formatter.locale = Locale.current
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 1
        formatter.maximumFractionDigits = 1
        return formatter.string(from: NSNumber(value: years)) ?? String(format: "%.1f", years)
    }
}
