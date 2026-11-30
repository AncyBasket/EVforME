//
//  UserInput.swift
//  EVforME?
//
//  Created by Andrea Ancellotti on 29/01/26.
//

import Foundation

/// Represents the type of area where the user primarily drives
enum AreaType: String, CaseIterable, Identifiable {
    case urban
    case mixed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .urban: return L10n.areaTypeUrban
        case .mixed: return L10n.areaTypeMixed
        }
    }

    var description: String {
        switch self {
        case .urban: return L10n.areaTypeUrbanDescription
        case .mixed: return L10n.areaTypeMixedDescription
        }
    }

    var iceConsumptionMultiplier: Double {
        switch self {
        case .urban: return 1.08
        case .mixed: return 1.00
        }
    }

    /// HEV in città: spesso ≤ WLTP (recupero frenata), mai il +8% ICE.
    var hevConsumptionMultiplier: Double {
        switch self {
        case .urban: return 0.95
        case .mixed: return 1.00
        }
    }

    var evConsumptionMultiplier: Double {
        switch self {
        case .urban: return 0.94
        case .mixed: return 1.00
        }
    }

    func fuelConsumptionMultiplier(for powertrain: Powertrain) -> Double {
        switch powertrain {
        case .hev: return hevConsumptionMultiplier
        case .ice, .phev: return iceConsumptionMultiplier
        case .ev: return evConsumptionMultiplier
        }
    }

}

/// Profilo di guida tipico (oltre al selettore urbano/misto).
enum TripProfile: String, CaseIterable, Identifiable {
    case custom
    case commuter
    case weekendHighway

    var id: String { rawValue }

    var title: String {
        switch self {
        case .custom: return L10n.tripProfileCustom
        case .commuter: return L10n.tripProfileCommuter
        case .weekendHighway: return L10n.tripProfileWeekend
        }
    }

    var subtitle: String {
        switch self {
        case .custom: return L10n.tripProfileCustomSubtitle
        case .commuter: return L10n.tripProfileCommuterSubtitle
        case .weekendHighway: return L10n.tripProfileWeekendSubtitle
        }
    }

    /// Area suggerita quando si applica il profilo.
    var suggestedAreaType: AreaType {
        switch self {
        case .custom: return .mixed
        case .commuter: return .urban
        case .weekendHighway: return .mixed
        }
    }

    /// Km/anno suggeriti (quick start).
    var suggestedYearlyKm: Int {
        switch self {
        case .custom: return 12_000
        case .commuter: return 18_000
        case .weekendHighway: return 14_000
        }
    }

    var iceExtraMultiplier: Double {
        switch self {
        case .custom: return 1.0
        case .commuter: return 1.03
        case .weekendHighway: return 1.06
        }
    }

    var evExtraMultiplier: Double {
        switch self {
        case .custom: return 1.0
        case .commuter: return 0.98
        case .weekendHighway: return 1.08
        }
    }
}

/// Modalità di confronto: «Già mie» = solo gestione; «Sto comprando» = gestione + premium d’acquisto netto.
enum ComparisonIntent: String, CaseIterable, Identifiable {
    /// Conta anche la differenza di prezzo d’acquisto (meno incentivi) sul periodo.
    case consideringPurchase
    /// Solo costi di gestione (energia, bollo, manutenzione, assicurazione).
    case alreadyOwned

    var id: String { rawValue }

    var title: String {
        switch self {
        case .consideringPurchase: return L10n.comparisonIntentPurchaseTitle
        case .alreadyOwned: return L10n.comparisonIntentOwnedTitle
        }
    }

    var subtitle: String {
        switch self {
        case .consideringPurchase: return L10n.comparisonIntentPurchaseSubtitle
        case .alreadyOwned: return L10n.comparisonIntentOwnedSubtitle
        }
    }

    /// Default prodotto: confronto sulla gestione (età/manutenzione), non sul listino.
    static func suggested(sourceYear: Int, targetYear: Int, referenceYear: Int = Calendar.current.component(.year, from: Date())) -> ComparisonIntent {
        _ = sourceYear
        _ = targetYear
        _ = referenceYear
        return .alreadyOwned
    }
}

/// User input data for EV simulation
struct UserInput {
    /// Kilometers per year (field name is historical).
    var dailyKm: Int
    var hasHomeCharging: Bool
    var areaType: AreaType
    var fuelPrice: Double
    var ownershipYears: Int
    var electricityPricePerKWh: Double
    var sourceVehicleId: String
    var targetVehicleId: String
    var scenario: Scenario

    /// Prezzo di acquisto stimato veicolo attuale (ICE), €.
    var sourcePurchasePrice: Double
    /// Prezzo di acquisto stimato EV target, €.
    var targetPurchasePrice: Double
    /// Include stima incentivi IT (bonus acquisto + esenzione bollo già nei seed EV).
    var includeIncentives: Bool
    /// Compra nuovo (gestione + premium) vs già possedute (solo gestione).
    var comparisonIntent: ComparisonIntent
    /// Profilo tragitti tipici.
    var tripProfile: TripProfile
    /// Override consumi ICE/PHEV CS da OCR o input manuale (L/100 km). `nil` = usa catalogo.
    var sourceConsumptionOverrideLPer100Km: Double?
    /// Override energia EV/PHEV CD da OCR o input manuale (kWh/100 km). `nil` = usa catalogo.
    var targetEnergyOverrideKWhPer100Km: Double?
    /// Override energia PHEV CD quando la PHEV è l’auto attuale (kWh/100).
    var sourceEnergyOverrideKWhPer100Km: Double?
    /// Override benzina CS quando la PHEV è il target (L/100).
    var targetFuelConsumptionOverrideLPer100Km: Double?
    /// Override autonomia elettrica PHEV (km) quando è l’auto attuale. `nil` = usa catalogo.
    var sourceElectricRangeOverrideKm: Double?
    /// Override autonomia elettrica PHEV (km) quando è il target. `nil` = usa catalogo.
    var targetElectricRangeOverrideKm: Double?
    /// Configurazione ricarica personalizzata
    var chargingConfiguration: ChargingConfiguration
    /// Paese per tariffe manutenzione / contesto costi (ISO → AppMarket).
    var market: AppMarket
    /// Override RC annuale (€). `nil` / ≤0 = media IVASS 422 € per entrambe le auto.
    var annualInsuranceOverrideEUR: Double?
    /// Include kasko/furto-incendio. OFF di default; richiede `annualKaskoEUR`.
    var includeKaskoTheft: Bool
    /// Premio kasko/furto annuo (€). Obbligatorio se `includeKaskoTheft` (nessuna stima).
    var annualKaskoEUR: Double?
    /// ISEE (€) per fascia incentivo MASE; senza valore non si applica bonus.
    var iseeEUR: Double?
    /// kW P.2 a libretto (potenza continua 30 min) — solo auto attuale se EV.
    var sourceBookletPowerKwP2: Double?
    /// kW P.2 a libretto — solo EV target.
    var targetBookletPowerKwP2: Double?
    /// Regione IT per tariffa bollo EV (ACI 2026). Opzionale.
    var italianRegion: ItalianRegion

    init(
        dailyKm: Int,
        hasHomeCharging: Bool,
        areaType: AreaType,
        fuelPrice: Double,
        ownershipYears: Int,
        electricityPricePerKWh: Double = 0.31,
        sourceVehicleId: String = "",
        targetVehicleId: String = "",
        scenario: Scenario = .realistic,
        sourcePurchasePrice: Double = 12_000,
        targetPurchasePrice: Double = 32_000,
        includeIncentives: Bool = false,
        comparisonIntent: ComparisonIntent = .alreadyOwned,
        tripProfile: TripProfile = .custom,
        sourceConsumptionOverrideLPer100Km: Double? = nil,
        targetEnergyOverrideKWhPer100Km: Double? = nil,
        sourceEnergyOverrideKWhPer100Km: Double? = nil,
        targetFuelConsumptionOverrideLPer100Km: Double? = nil,
        sourceElectricRangeOverrideKm: Double? = nil,
        targetElectricRangeOverrideKm: Double? = nil,
        chargingConfiguration: ChargingConfiguration = ChargingConfiguration(),
        market: AppMarket = AppMarket.fromDeviceLocale(),
        annualInsuranceOverrideEUR: Double? = nil,
        includeKaskoTheft: Bool = false,
        annualKaskoEUR: Double? = nil,
        iseeEUR: Double? = nil,
        sourceBookletPowerKwP2: Double? = nil,
        targetBookletPowerKwP2: Double? = nil,
        italianRegion: ItalianRegion = .unspecified
    ) {
        self.dailyKm = dailyKm
        self.hasHomeCharging = hasHomeCharging
        self.areaType = areaType
        self.fuelPrice = fuelPrice
        self.ownershipYears = ownershipYears
        self.electricityPricePerKWh = electricityPricePerKWh
        self.sourceVehicleId = sourceVehicleId
        self.targetVehicleId = targetVehicleId
        self.scenario = scenario
        self.sourcePurchasePrice = sourcePurchasePrice
        self.targetPurchasePrice = targetPurchasePrice
        self.includeIncentives = includeIncentives
        self.comparisonIntent = comparisonIntent
        self.tripProfile = tripProfile
        self.sourceConsumptionOverrideLPer100Km = sourceConsumptionOverrideLPer100Km
        self.targetEnergyOverrideKWhPer100Km = targetEnergyOverrideKWhPer100Km
        self.sourceEnergyOverrideKWhPer100Km = sourceEnergyOverrideKWhPer100Km
        self.targetFuelConsumptionOverrideLPer100Km = targetFuelConsumptionOverrideLPer100Km
        self.sourceElectricRangeOverrideKm = sourceElectricRangeOverrideKm
        self.targetElectricRangeOverrideKm = targetElectricRangeOverrideKm
        self.chargingConfiguration = chargingConfiguration
        self.market = market
        self.annualInsuranceOverrideEUR = annualInsuranceOverrideEUR
        self.includeKaskoTheft = includeKaskoTheft
        self.annualKaskoEUR = annualKaskoEUR
        self.iseeEUR = iseeEUR
        self.sourceBookletPowerKwP2 = sourceBookletPowerKwP2
        self.targetBookletPowerKwP2 = targetBookletPowerKwP2
        self.italianRegion = italianRegion
    }

    /// Bonus acquisto stimato (solo IT). Fuori Italia → sempre 0.
    var estimatedPurchaseIncentiveEUR: Double {
        guard market == .IT,
              comparisonIntent == .consideringPurchase,
              includeIncentives else { return 0 }
        return ItalianIncentives.estimatedPurchaseBonusEUR(
            evListPrice: targetPurchasePrice,
            replacingVehiclePrice: sourcePurchasePrice,
            hasHomeCharging: hasHomeCharging,
            iseeEUR: iseeEUR
        )
    }

    /// Kit bollo/RC/incentivi IT mostrato solo per mercato Italia.
    var showsItalyCostKit: Bool { market == .IT }

    /// Prezzi energia/carburante italiani applicabili solo con market IT.
    var usesItalianOfficialEnergyDefaults: Bool { market.usesItalianOfficialEnergyDefaults }

    /// RC IVASS non usata in silenzio fuori IT: assicurazione esclusa se override vuoto.
    var insuranceExcludedAsEmptyOutsideItaly: Bool {
        market != .IT && (annualInsuranceOverrideEUR ?? 0) <= 0
    }

    /// Delta di listino netto (EV − ICE − incentivi). Zero se già possedute (sunk cost).
    var netPurchasePremiumEUR: Double {
        guard comparisonIntent == .consideringPurchase else { return 0 }
        return max(0, targetPurchasePrice - sourcePurchasePrice - estimatedPurchaseIncentiveEUR)
    }

    /// Config ricarica allineata ai controlli UI (casa + €/kWh slider).
    /// Preserva tipi/quote salvati dall’utente; non riscrive con i soli default suggeriti.
    func resolvedChargingConfiguration() -> ChargingConfiguration {
        var config = chargingConfiguration
        config.hasHomeCharging = hasHomeCharging
        if !hasHomeCharging {
            config.homeChargingShare = 0
        } else if config.homeChargingShare <= 0 {
            config.homeChargingShare = ChargingCostCalculator.suggestedConfiguration(
                yearlyKm: Double(dailyKm),
                hasHomeCharging: true
            ).homeChargingShare
        }
        // Fuori IT: non propagare 0 come “prezzo casa” se l’utente non ha ancora inserito nulla.
        if electricityPricePerKWh > 0 {
            config.customHomePricePerKWh = electricityPricePerKWh
        } else if !usesItalianOfficialEnergyDefaults {
            config.customHomePricePerKWh = nil
        } else {
            config.customHomePricePerKWh = electricityPricePerKWh
        }
        return config
    }

    /// Svuota default italiani (MIMIT/Eurostat/Adiconsum/IVASS) quando si esce da IT.
    mutating func clearItalianOfficialEnergyDefaults() {
        fuelPrice = 0
        electricityPricePerKWh = 0
        chargingConfiguration.customHomePricePerKWh = nil
        chargingConfiguration.customPublicPricePerKWh = nil
        // RC: niente media IVASS — resta esclusa finché l’utente non inserisce un importo.
        annualInsuranceOverrideEUR = nil
    }

    /// Applica default IT tipici (poi sovrascritti da MIMIT/Eurostat se disponibili).
    mutating func applyItalianOfficialEnergyPlaceholders() {
        if fuelPrice <= 0 {
            fuelPrice = OfficialEnergyCosts.Fallback.petrolPerLiter
        }
        if electricityPricePerKWh <= 0 {
            electricityPricePerKWh = PublicChargingPriceDefaults.homePerKWh
        }
    }

    mutating func applyTripProfileDefaults() {
        guard tripProfile != .custom else { return }
        areaType = tripProfile.suggestedAreaType
        dailyKm = tripProfile.suggestedYearlyKm
    }
}
