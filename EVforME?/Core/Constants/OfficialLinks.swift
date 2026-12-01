//
//  OfficialLinks.swift
//  EVforME?
//
//  URL pubblici hardcoded usati in UI. Aggiornare qui (e nei test hygiene).
//

import Foundation

enum OfficialLinks {
    /// Portale MASE / PNRR Bonus Veicoli Elettrici (ISEE + rottamazione). Verificato ott 2026.
    static let italianVehicleIncentives = URL(string: "https://www.bonusveicolielettrici.mase.gov.it/index.html")!

    /// Comunicato MASE: plafond PNRR esaurito (misura chiusa). Verificato 30/11/2026.
    static let maseBonusVeicoliElettriciExhausted = URL(
        string: "https://www.mase.gov.it/portale/-/pnrr-bonus-veicoli-elettrici-esaurito-plafond-per-incentivo-richiesti-oltre-55.600-voucher"
    )!

    /// Ecobonus MIMIT / Invitalia (tabelle contributi storiche).
    static let mimitEcobonusContributi = URL(string: "https://ecobonus.mimit.gov.it/index.php/contributi")!

    /// Bonus colonnine domestiche MIMIT (contributo acquisto/posa). Verificato 30/11/2026.
    static let mimitBonusColonnineDomestiche = URL(string: "https://www.mimit.gov.it/it/incentivi/bonus-colonnine-domestiche")!

    /// Dataset EEA CO₂ cars (fonte catalogo WLTP / fill da co2cars).
    static let eeaCO2CarsDataset = URL(string: "https://www.eea.europa.eu/data-and-maps/data/co2-cars-emission-22")!

    /// EPA Fuel Economy (fonte consumi USA in catalogo).
    static let epaFuelEconomy = URL(string: "https://www.fueleconomy.gov/")!

    /// Regione Molise — Tasse automobilistiche (tariffario in vigore dal 2016 + FAQ).
    static let moliseRoadTax = URL(string: "https://www.regione.molise.it/flex/cm/pages/ServeBLOB.php/L/IT/IDPagina/359")!

    /// Adiconsum/TariffEV — Osservatorio prezzi tariffe di ricarica (tabelle settembre 2026).
    static let adiconsumPublicChargingSeptember2026 = URL(
        string: "https://adiconsum.it/mobilita-elettrica-tabelle-di-settembre-2026-dellosservatorio-prezzi-delle-tariffe-di-ricarica/"
    )!

    /// ICCT — gap CO₂ reale vs omologato (OBFCM 2021–2023), giugno 2026.
    static let icctRealWorldCO2June2026 = URL(
        string: "https://theicct.org/publication/real-world-co2-emission-values-vehicles-europe-jun26/"
    )!

    /// Tutti gli URL https da verificare nei test.
    static var allHTTPSLinks: [URL] {
        [
            italianVehicleIncentives,
            maseBonusVeicoliElettriciExhausted,
            mimitEcobonusContributi,
            mimitBonusColonnineDomestiche,
            eeaCO2CarsDataset,
            epaFuelEconomy,
            moliseRoadTax,
            adiconsumPublicChargingSeptember2026,
            icctRealWorldCO2June2026,
            FuelFromCO2Constants.eurLexRegulationURL,
            URL(string: Defaults.mimitFuelPricesCSVURL)!,
            URL(string: Defaults.eurostatElectricityURL)!,
            URL(string: "https://www.automobiledimension.com/car-comparison.php")!,
        ]
    }
}
