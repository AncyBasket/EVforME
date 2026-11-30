//
//  ItalianRegion.swift
//  EVforME?
//
//  Tariffari ACI / regionali bollo 2026 (opzionale).
//

import Foundation

/// Regione / provincia autonoma per stima bollo EV e, dove citato, bollo termico.
enum ItalianRegion: String, CaseIterable, Identifiable, Codable {
    case unspecified
    case lombardia
    case piemonte
    case lazio
    case emiliaRomagna
    case toscana
    case abruzzo
    case campania
    case molise
    case bolzano
    case basilicata
    case puglia
    case sicilia
    case umbria
    case valleDAosta
    case veneto
    case liguria
    case friuliVeneziaGiulia
    case marche
    case calabria
    case sardegna
    case trento
    /// Altre regioni: stima nazionale EV (rawValue stabile per PersistedScenarioInput).
    case otherUnknown

    var id: String { rawValue }

    var title: String {
        switch self {
        case .unspecified: return L10n.italianRegionUnspecified
        case .lombardia: return "Lombardia"
        case .piemonte: return "Piemonte"
        case .lazio: return "Lazio"
        case .emiliaRomagna: return "Emilia-Romagna"
        case .toscana: return "Toscana"
        case .abruzzo: return "Abruzzo"
        case .campania: return "Campania"
        case .molise: return "Molise"
        case .bolzano: return "Bolzano"
        case .basilicata: return "Basilicata"
        case .puglia: return "Puglia"
        case .sicilia: return "Sicilia"
        case .umbria: return "Umbria"
        case .valleDAosta: return "Valle d'Aosta"
        case .veneto: return "Veneto"
        case .liguria: return "Liguria"
        case .friuliVeneziaGiulia: return "Friuli-Venezia Giulia"
        case .marche: return "Marche"
        case .calabria: return "Calabria"
        case .sardegna: return "Sardegna"
        case .trento: return "Trento"
        case .otherUnknown: return L10n.italianRegionOtherUnknown
        }
    }

    /// Anni di esenzione bollo EV dall’immatricolazione (oltre a Lombardia/Piemonte = permanente).
    /// Valle d’Aosta: 8 anni per EV immatricolate dal 2019 (tariffario ACI 2026).
    /// Altrove: regola nazionale tipica 5 anni.
    var evExemptionYears: Int {
        switch self {
        case .lombardia, .piemonte:
            return Int.max
        case .valleDAosta:
            return 8
        default:
            return 5
        }
    }

    /// `true` se l’esenzione VdA a 8 anni non applica (immatricolazione pre-2019) → usa 5 anni.
    func evExemptionYears(forVehicleYear vehicleYear: Int) -> Int {
        if self == .valleDAosta {
            return vehicleYear >= 2019 ? 8 : 5
        }
        return evExemptionYears
    }

    /// €/kW dopo esenzione. `nil` = non stimato. Lombardia/Piemonte: 0 permanente.
    ///
    /// Bolzano / Trento 1,96 €/kW: tariffa Euro 6 (Euro 0–5: 1,99 / 2,58 — non modellato senza classe Euro).
    /// Molise 2,76 €/kW: Regione Molise — Tasse automobilistiche (tariffario in vigore dal 2016) + FAQ regionale.
    /// EV esenti 5 anni, poi 1/4 della tariffa Euro 4/5/6 ≤100 kW (2,76), lineare anche oltre 100 kW.
    /// Sicilia: clausola ACI «a prescindere» sull’importo benzina a 2,58 €/kW; in-app 2,58 × 1/4 post-esenzione.
    var evBolloEURPerKw: Double? {
        let national = OwnershipCostEstimates.nationalEVBolloEURPerKw
        switch self {
        case .unspecified:
            // Stima nazionale di ripiego quando l’utente non sceglie regione.
            return national
        case .lombardia, .piemonte:
            return 0
        case .lazio, .emiliaRomagna, .veneto, .liguria:
            // Veneto: Regione Veneto «Quanto pagare» Euro 4 = 2,84 €/kW; FAQ portale EV 5 anni poi 1/4.
            // Liguria: ACI Liguria EV 5 anni poi 1/4; L’Automobile ACI 2026 raggruppa Liguria con Lazio a 2,84.
            return 2.84
        case .toscana:
            return 2.71
        case .abruzzo, .campania:
            return 3.12
        case .molise:
            // Regione Molise Tasse automobilistiche (dal 2016): Euro 4/5/6 ≤100 kW = 2,76 €/kW.
            return 2.76
        case .bolzano, .trento:
            // Euro 6: 1,96 €/kW (Tariffario ACI Bolzano / Trento 2026). Euro 0–5 non modellati senza classe.
            return 1.96
        case .basilicata, .puglia, .umbria, .friuliVeneziaGiulia, .sardegna, .marche, .calabria:
            // FVG / Sardegna: ACI.gov.it — 5 anni poi 1/4; tariffa benzina Euro 4–6 = nazionale 2,58.
            // Marche: FAQ Regione 5 anni + riduzione 75%; €/kW Euro 4–6 non citato chiaramente → nazionale.
            // Calabria: regola nazionale (DPR 39/1953 / L. 449/1997); tariffario regionale 2026 non verificato oggi → nazionale.
            return national
        case .sicilia:
            // Clausola «a prescindere»: 1/4 dell’importo calcolato a tariffa nazionale (scala benzina).
            return national
        case .valleDAosta:
            // Dopo gli 8 anni di esenzione (EV ≥2019): stima nazionale.
            return national
        case .otherUnknown:
            // Stima nazionale: nessuna regione resta “non stimata” solo perché manca dal menu.
            return national
        }
    }

    /// Esenzione permanente (anche dopo i primi anni).
    var evPermanentlyExempt: Bool {
        self == .lombardia || self == .piemonte
    }

    /// `true` se in-app c’è un tariffario termico 2026 citato (altrimenti stima nazionale catalogo).
    var hasCitedThermalBolloTariff: Bool {
        self == .molise
    }

    /// Superbollo nazionale (> soglia kW): €/kW oltre soglia, riduzioni per età (stima ACI).
    /// Soglia e tariffa: `HowWeCalculateExplainer.superbollo*` (unica fonte di verità).
    static func nationalSuperbolloEUR(
        powerKw: Double,
        vehicleYear: Int,
        referenceYear: Int
    ) -> Double {
        let threshold = HowWeCalculateExplainer.superbolloThresholdKw
        let rate = HowWeCalculateExplainer.superbolloEURPerKwAboveThreshold
        guard powerKw > threshold else { return 0 }
        var sb = rate * (powerKw - threshold)
        let age = max(0, referenceYear - vehicleYear)
        if age >= 20 { sb = 0 }
        else if age >= 15 { sb *= 0.15 }
        else if age >= 10 { sb *= 0.30 }
        else if age >= 5 { sb *= 0.60 }
        return sb
    }

    /// Bollo termico (ICE/HEV/PHEV) con tariffario regionale citato.
    ///
    /// Molise (Regione Molise — Tasse automobilistiche dal 2016 + FAQ regionale), Euro 4/5/6:
    /// - benzina/diesel: 2,76 €/kW fino a 100 kW + 4,14 €/kW oltre;
    /// - solo **metano** esclusivo: riduzione 75% (1/4 di 2,76 €/kW) secondo FAQ regionale;
    /// - solo **GPL** esclusivo: tariffa piena (nessuna riduzione FAQ);
    /// - bifuel GPL/metano–benzina: 2,76 €/kW pieno anche oltre 100 kW;
    /// - se non si sa se è bifuel → trattata come bifuel (`gasIsExclusive == false`);
    /// - superbollo nazionale oltre 185 kW.
    func thermalBolloEUR(
        powerKw: Double,
        fuelKind: FuelKind,
        vehicleYear: Int,
        referenceYear: Int = Defaults.referenceCalendarYear,
        gasIsExclusive: Bool = false
    ) -> Double? {
        guard powerKw > 0 else { return nil }
        switch self {
        case .molise:
            let base: Double
            switch fuelKind {
            case .cng:
                if gasIsExclusive {
                    // FAQ regionale: riduzione 75% solo metano esclusivo.
                    base = 2.76 * 0.25 * powerKw
                } else {
                    base = 2.76 * powerKw
                }
            case .lpg:
                // GPL esclusivo o bifuel: tariffa piena (FAQ: riduzione solo metano).
                base = 2.76 * powerKw
            case .petrol, .diesel, .unknown:
                base = 2.76 * min(powerKw, 100) + 4.14 * max(0, powerKw - 100)
            }
            let total = base + Self.nationalSuperbolloEUR(
                powerKw: powerKw,
                vehicleYear: vehicleYear,
                referenceYear: referenceYear
            )
            return (total * 100).rounded() / 100
        default:
            return nil
        }
    }

    /// Nota leggibile su stime / caveat regionali EV (Localizable IT/EN).
    var evBolloRateNote: String? {
        switch self {
        case .molise:
            return L10n.italianRegionBolloNoteMolise
        case .bolzano:
            return L10n.italianRegionBolloNoteBolzano
        case .trento:
            return L10n.italianRegionBolloNoteTrento
        case .sicilia:
            return L10n.italianRegionBolloNoteSicilia
        case .valleDAosta:
            return L10n.italianRegionBolloNoteValleDAosta
        case .otherUnknown, .marche, .calabria:
            return L10n.italianRegionBolloNoteNationalEstimate
        default:
            return nil
        }
    }

    /// Nota sotto il picker: caveat EV + avviso stima nazionale sul termico quando manca tariffario citato.
    var bolloPickerNote: String? {
        var parts: [String] = []
        if let ev = evBolloRateNote { parts.append(ev) }
        if !hasCitedThermalBolloTariff {
            parts.append(L10n.italianRegionBolloNoteNationalThermal)
        }
        return parts.isEmpty ? nil : parts.joined(separator: "\n")
    }
}
