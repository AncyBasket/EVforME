//
//  ItalianIncentives.swift
//  EVforME?
//
//  Stime semplificate stile ecobonus IT — non è consulenza fiscale/legale.
//  I bracket vivono in `italian_incentives.json` (+ cache/remoto via ItalianIncentivesService).
//

import Foundation

nonisolated enum ItalianIncentives {
    /// Nota trasparenza fonti / ipotesi.
    static var transparencyNote: String { L10n.incentivesTransparencyNote }

    /// Schedule attivo (dopo refresh a launch/foreground).
    static var schedule: ItalianIncentiveSchedule {
        ItalianIncentivesService.shared.currentSchedule
    }

    static var windowStatus: IncentiveWindowStatus {
        schedule.windowStatus()
    }

    /// Toggle «includi incentivi»: solo con finestra `.active`.
    static func showsIncludeIncentivesToggle(
        for status: IncentiveWindowStatus = windowStatus
    ) -> Bool {
        if case .active = status { return true }
        return false
    }

    /// Dettaglio “schedule stale”: non per `.expired` (c’è già il banner di chiusura).
    static func shouldShowPossiblyStaleDetail(
        for status: IncentiveWindowStatus = windowStatus
    ) -> Bool {
        if case .unknown = status { return true }
        return false
    }

    /// Copy UI per la finestra incentivo. Stato chiuso: niente "Se compro entro…".
    static var windowBadgeText: String {
        switch windowStatus {
        case .unknown:
            return L10n.incentiveWindowVerifyOfficial
        case .active(let until):
            if let until {
                return L10n.incentiveWindowBuyBy(Self.displayDate(until))
            }
            return L10n.incentiveWindowOpenNoEnd
        case .expired:
            return L10n.incentiveWindowClosedMASE2025
        case .notYetStarted(let from):
            return L10n.incentiveWindowStarts(Self.displayDate(from))
        }
    }

    private static func displayDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    /// Bonus acquisto stimato (€) in base a listino EV e auto sostituita.
    static func estimatedPurchaseBonusEUR(
        evListPrice: Double,
        replacingVehiclePrice: Double,
        hasHomeCharging: Bool,
        iseeEUR: Double? = nil
    ) -> Double {
        schedule.estimatedPurchaseBonusEUR(
            evListPrice: evListPrice,
            replacingVehiclePrice: replacingVehiclePrice,
            hasHomeCharging: hasHomeCharging,
            iseeEUR: iseeEUR
        )
    }

    /// Alias usato storicamente nei calcoli “tipici”.
    static var typicalPurchaseBonusEUR: Double {
        estimatedPurchaseBonusEUR(
            evListPrice: 32_000,
            replacingVehiclePrice: 12_000,
            hasHomeCharging: true,
            iseeEUR: 25_000
        )
    }
}
